//! One receive-only audio output per connection, shared by all its windows.
pub(crate) mod dsp;
pub(crate) mod echo;
pub(crate) mod encoder;
pub(crate) mod mix;
pub(crate) mod neteq;
pub(crate) mod sender;
pub(crate) mod waveform;

use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};
use std::sync::{Arc, Mutex, OnceLock};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow, ensure};
use bytes::Bytes;
use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use crossbeam_queue::ArrayQueue;
use opusic_c::SampleRate;

const RATE: u32 = 48_000;
const BLOCK: usize = 480;
const MAX_SAMPLES: usize = 5_760;
const MAX_PACKET: usize = 65_535;
const OUTPUT_FAILURE_LIMIT: u32 = 3;
const OUTPUT_RECOVERY_TIME: Duration = Duration::from_secs(2);
pub(crate) const MAX_VOLUME: u8 = 200;
#[derive(Clone, Copy, Debug, serde::Serialize, serde::Deserialize)]
pub(crate) struct AudioSettings {
    pub volume: u8,
    pub muted: bool,
}

#[derive(Clone, Default)]
pub(crate) struct AudioSnapshot {
    pub device: String,
    pub error: Option<String>,
    pub notice_error: Option<String>,
    pub receiving: bool,
}

#[derive(Default)]
struct OutputStatus {
    device: String,
    error: Option<String>,
    source_error: Option<String>,
    notice_error: Option<String>,
    notice_suppressed: bool,
}

impl OutputStatus {
    fn failed(&mut self, message: String, persistent: bool) {
        if persistent && !self.notice_suppressed && self.notice_error.is_none() {
            self.notice_error = Some(message.clone());
        }
        self.error = Some(message);
    }

    fn recovered(&mut self) {
        self.error = None;
        self.notice_error = None;
        self.notice_suppressed = false;
    }

    fn retrying(&mut self) {
        self.notice_error = None;
        self.notice_suppressed = true;
    }
}

/// A callback from a retired stream can only fail its own stream.
#[derive(Default)]
struct OutputHealth {
    generation: u64,
    retired: AtomicBool,
    error: OnceLock<String>,
    first_callback: OnceLock<Instant>,
    sustained: AtomicBool,
}

impl OutputHealth {
    fn is_current(&self, shared: &Shared) -> bool {
        !self.retired.load(Ordering::Acquire)
            && self.generation == shared.generation.load(Ordering::Acquire)
    }

    fn report(&self, shared: &Shared, message: String) {
        if self.is_current(shared) && self.error.set(message).is_ok() {
            shared.notify_output();
        }
    }

    fn record_callback(&self, now: Instant) -> bool {
        if self.sustained.load(Ordering::Acquire) || self.error.get().is_some() {
            return false;
        }
        let first = self.first_callback.get_or_init(|| now);
        now.saturating_duration_since(*first) >= OUTPUT_RECOVERY_TIME
            && !self.sustained.swap(true, Ordering::AcqRel)
    }
}

#[derive(Clone)]
pub(crate) struct OutputDevice {
    pub id: cpal::DeviceId,
    pub name: String,
}

#[derive(Clone, Default)]
pub(crate) struct OutputDevices {
    pub devices: Vec<OutputDevice>,
    pub error: Option<String>,
    pub loaded: bool,
}

struct Packet {
    data: Bytes,
    timestamp: u32,
    sequence: u16,
    generation: u64,
    arrived: std::time::Instant,
}

enum Audit {
    Rejected(u16),
    Statistics(neteq::Statistics),
}

struct Shared {
    audit: ArrayQueue<(u64, Audit)>,
    packets: ArrayQueue<Packet>,
    settings: AtomicU32,
    generation: AtomicU64,
    /// While a forwarded source plays: the source before it, and its own
    /// generation.
    forwarded: Mutex<Option<(u64, u64)>>,
    started: AtomicBool,
    audible: AtomicBool,
    stopped: AtomicBool,
    retry: AtomicBool,
    refresh_devices: AtomicBool,
    selected_output: Mutex<Option<cpal::DeviceId>>,
    output_devices: Mutex<OutputDevices>,
    receiving: AtomicBool,
    output_thread: Mutex<Option<std::thread::Thread>>,
    status: Mutex<OutputStatus>,
    output_samples: AtomicU64,
    concealed: AtomicU64,
    callbacks: AtomicU64,
    peak: AtomicU32,
    waveform: Arc<waveform::Waveform>,
    input_level: StereoLevel,
    output_level: StereoLevel,
    preference_updates: tokio::sync::watch::Sender<Option<AudioSettings>>,
    /// Cinema mode: audio and video keep a playout buffer and stay in step.
    cinema: AtomicBool,
    /// The voice mix survives replacement of the device renderer.
    voices: Mutex<mix::Voices>,
    /// The call output: what it plays goes to this device's loopback
    /// captures to take out (`chat-design.md` §9.3).
    call: AtomicBool,
    /// The volume mixer muted this process's sound on the output: the
    /// published call is silent then, as the loopback is.
    session_muted: AtomicBool,
}

/// Cinema-mode playout buffers. Video waits this long after its expected
/// arrival; audio keeps a similar buffer minus the video decode and render
/// time, so both reach the viewer together.
pub(crate) const CINEMA_VIDEO_DELAY: std::time::Duration = std::time::Duration::from_millis(120);
pub(crate) const CINEMA_VIDEO_MAX_DELAY: std::time::Duration = std::time::Duration::from_millis(500);
/// A forwarded stream in cinema mode is watched like a live stream: the
/// playout buffer grows up to this, and a missing packet is lost only after
/// [`FORWARDED_PATIENCE`] (`deployment-design.md` §5.4).
pub(crate) const FORWARDED_CINEMA_MAX_DELAY: std::time::Duration =
    std::time::Duration::from_millis(1200);
pub(crate) const FORWARDED_PATIENCE: std::time::Duration = std::time::Duration::from_millis(1000);
const CINEMA_AUDIO_DELAY_MS: u32 = 100;

impl Shared {
    fn notify_output(&self) {
        if let Some(thread) = lock(&self.output_thread).as_ref() {
            thread.unpark();
        }
    }

    fn clear_levels(&self) {
        self.waveform.clear();
        self.input_level.clear();
        self.output_level.clear();
    }
}

// One published sample for all windows. Reading the meter never consumes a
// peak or touches the audio queue. Release is visual only; PCM is unchanged.
struct StereoLevel {
    origin: Instant,
    sample: AtomicU64,
}

impl StereoLevel {
    fn new() -> Self {
        Self {
            origin: Instant::now(),
            sample: AtomicU64::new(0),
        }
    }

    fn levels_at(&self, now_ms: u32) -> [f32; 2] {
        let sample = self.sample.load(Ordering::Relaxed);
        // A callback can publish between the reader's clock sample and load.
        let age_ms = (now_ms.wrapping_sub((sample >> 32) as u32) as i32).max(0);
        if age_ms > 250 {
            return [0.0; 2];
        }
        let decay = 10.0_f32.powf(-3.0 * age_ms as f32 / 1_000.0);
        [((sample >> 16) as u16), sample as u16].map(|level| f32::from(level) / 65_535.0 * decay)
    }

    fn record(&self, peaks: [f32; 2]) {
        let now_ms = self.origin.elapsed().as_millis() as u32;
        let previous = self.levels_at(now_ms);
        let levels: [u16; 2] = std::array::from_fn(|channel| {
            (peaks[channel].clamp(0.0, 1.0).max(previous[channel]) * 65_535.0).round() as u16
        });
        // Two display-only 16-bit amplitudes plus one timestamp in a single
        // atomic publication; the PCM passed to the device stays unchanged.
        self.sample.store(
            (u64::from(now_ms) << 32) | (u64::from(levels[0]) << 16) | u64::from(levels[1]),
            Ordering::Relaxed,
        );
    }

    fn clear(&self) {
        self.sample.store(0, Ordering::Relaxed);
    }
}

struct Owner {
    shared: Arc<Shared>,
    worker: Mutex<Option<JoinHandle<()>>>,
}

#[derive(Clone)]
pub(crate) struct AudioPlayback(Arc<Owner>);

fn lock<T>(value: &Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    value
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
}

impl AudioPlayback {
    pub fn new() -> Self {
        Self(Arc::new(Owner {
            shared: Arc::new(Shared {
                audit: ArrayQueue::new(32),
                packets: ArrayQueue::new(200),
                settings: AtomicU32::new(100),
                generation: AtomicU64::new(0),
                forwarded: Mutex::new(None),
                started: AtomicBool::new(false),
                audible: AtomicBool::new(false),
                stopped: AtomicBool::new(false),
                retry: AtomicBool::new(false),
                refresh_devices: AtomicBool::new(false),
                selected_output: Mutex::new(None),
                output_devices: Mutex::new(OutputDevices::default()),
                receiving: AtomicBool::new(false),
                output_thread: Mutex::new(None),
                status: Mutex::new(OutputStatus::default()),
                output_samples: AtomicU64::new(0),
                concealed: AtomicU64::new(0),
                callbacks: AtomicU64::new(0),
                peak: AtomicU32::new(0),
                waveform: waveform::Waveform::new(),
                input_level: StereoLevel::new(),
                output_level: StereoLevel::new(),
                preference_updates: tokio::sync::watch::channel(None).0,
                cinema: AtomicBool::new(false),
                voices: Mutex::default(),
                call: AtomicBool::new(false),
                session_muted: AtomicBool::new(false),
            }),
            worker: Mutex::new(None),
        }))
    }

    /// This output plays a call: its sound is published for this device's
    /// loopback captures to take out.
    pub(crate) fn publish_call_sound(&self) {
        self.0.shared.call.store(true, Ordering::Release);
    }

    /// Cinema mode for this session's audio and video playout.
    pub(crate) fn set_cinema(&self, cinema: bool) {
        self.0.shared.cinema.store(cinema, Ordering::Relaxed);
    }

    pub(crate) fn cinema(&self) -> bool {
        self.0.shared.cinema.load(Ordering::Relaxed)
    }

    pub fn settings(&self) -> AudioSettings {
        let bits = self.0.shared.settings.load(Ordering::Relaxed);
        AudioSettings {
            volume: (bits & 255) as u8,
            muted: bits & 256 != 0,
        }
    }

    pub fn set_settings(&self, settings: AudioSettings) {
        let settings = AudioSettings {
            volume: settings.volume.min(MAX_VOLUME),
            ..settings
        };
        let bits = u32::from(settings.volume) | (u32::from(settings.muted) << 8);
        let previous = self.0.shared.settings.swap(bits, Ordering::Relaxed);
        if settings.muted || settings.volume == 0 {
            self.0.shared.output_level.clear();
        }
        if previous != bits {
            self.0
                .shared
                .preference_updates
                .send_replace(Some(settings));
        }
    }

    pub(crate) fn preference_updates(&self) -> tokio::sync::watch::Receiver<Option<AudioSettings>> {
        self.0.shared.preference_updates.subscribe()
    }

    /// Unity-gain reference at the device-channel mix, before volume/mute.
    /// This is a current display peak, not the lifetime diagnostic `peak`.
    pub(crate) fn waveform(&self) -> waveform::Reader {
        self.0.shared.waveform.subscribe()
    }

    pub fn input_levels(&self) -> [f32; 2] {
        if self.0.shared.stopped.load(Ordering::Acquire)
            || !self.0.shared.audible.load(Ordering::Acquire)
        {
            return [0.0; 2];
        }
        let meter = &self.0.shared.input_level;
        meter.levels_at(meter.origin.elapsed().as_millis() as u32)
    }

    pub fn output_levels(&self) -> [f32; 2] {
        let settings = self.settings();
        if settings.muted
            || settings.volume == 0
            || self.0.shared.stopped.load(Ordering::Acquire)
            || !self.0.shared.audible.load(Ordering::Acquire)
        {
            return [0.0; 2];
        }
        let meter = &self.0.shared.output_level;
        meter.levels_at(meter.origin.elapsed().as_millis() as u32)
    }

    pub fn snapshot(&self) -> AudioSnapshot {
        let shared = &self.0.shared;
        let status = lock(&shared.status);
        AudioSnapshot {
            device: status.device.clone(),
            error: status
                .source_error
                .as_ref()
                .or(status.error.as_ref())
                .cloned(),
            notice_error: if status.notice_suppressed {
                None
            } else {
                status
                    .source_error
                    .as_ref()
                    .or(status.notice_error.as_ref())
                    .cloned()
            },
            receiving: shared.receiving.load(Ordering::Relaxed),
        }
    }

    pub fn retry(&self) {
        lock(&self.0.shared.status).retrying();
        self.0.shared.retry.store(true, Ordering::Release);
        let _ = self.start();
        self.0.shared.notify_output();
    }

    pub fn output_devices(&self) -> OutputDevices {
        lock(&self.0.shared.output_devices).clone()
    }

    pub fn selected_output(&self) -> Option<cpal::DeviceId> {
        lock(&self.0.shared.selected_output).clone()
    }

    pub fn refresh_output_devices(&self) -> Result<()> {
        self.ensure_worker()?;
        self.0.shared.refresh_devices.store(true, Ordering::Release);
        self.0.shared.notify_output();
        Ok(())
    }

    pub fn set_output_device(&self, device: Option<cpal::DeviceId>) {
        let mut selected = lock(&self.0.shared.selected_output);
        if *selected == device {
            return;
        }
        *selected = device;
        drop(selected);
        lock(&self.0.shared.status).retrying();
        self.0.shared.retry.store(true, Ordering::Release);
        let _ = self.ensure_worker();
        self.0.shared.notify_output();
    }

    pub fn select_source(&self, codec: &str, rate: u32, channels: u16) -> Option<u64> {
        let shared = &self.0.shared;
        let generation = shared.generation.fetch_add(1, Ordering::AcqRel) + 1;
        shared.receiving.store(false, Ordering::Relaxed);
        shared.clear_levels();
        if !codec.eq_ignore_ascii_case("audio/opus") || rate != RATE || channels != 2 {
            lock(&shared.status).source_error = Some(
                (crate::i18n::t().session.audio_format_unsupported)(codec, rate, channels),
            );
            shared.notify_output();
            return None;
        }
        lock(&shared.status).source_error = None;
        shared.notify_output();
        Some(generation)
    }

    /// The forwarder's sound replaces the current source until
    /// [`Self::end_forwarded`] (`deployment-design.md` §5.4).
    pub fn select_forwarded(&self, codec: &str, rate: u32, channels: u16) -> Option<u64> {
        let previous = self.0.shared.generation.load(Ordering::Acquire);
        let generation = self.select_source(codec, rate, channels)?;
        *lock(&self.0.shared.forwarded) = Some((previous, generation));
        Some(generation)
    }

    /// The source before forwarded `generation` plays again (unless another
    /// source was selected since).
    pub fn end_forwarded(&self, generation: u64) {
        let shared = &self.0.shared;
        let mut forwarded = lock(&shared.forwarded);
        let Some((previous, current)) = *forwarded else { return };
        if current != generation {
            return;
        }
        *forwarded = None;
        if shared
            .generation
            .compare_exchange(current, previous, Ordering::AcqRel, Ordering::Acquire)
            .is_ok()
        {
            shared.receiving.store(false, Ordering::Relaxed);
            shared.clear_levels();
            shared.notify_output();
        }
    }

    pub fn receive(&self, generation: u64, data: Bytes, timestamp: u32, sequence: u16) {
        let shared = &self.0.shared;
        if shared.stopped.load(Ordering::Acquire)
            || generation != shared.generation.load(Ordering::Acquire)
        {
            return;
        }
        let Ok(samples) = opusic_c::utils::get_nb_samples(&data, SampleRate::Hz48000) else {
            return;
        };
        // Our negotiated Opus receive fmtp is minptime=10. Keep the jitter
        // processing quantum at 10 ms even when RTP packets contain 20/60 ms.
        if data.len() > MAX_PACKET || !(BLOCK..=MAX_SAMPLES).contains(&samples) {
            return;
        }
        let first_packet = !shared.receiving.swap(true, Ordering::AcqRel);
        // No pre-player backlog, and no unbounded queue while an output device is absent.
        if shared.started.load(Ordering::Acquire) {
            shared.packets.force_push(Packet {
                data,
                timestamp,
                sequence,
                generation,
                arrived: std::time::Instant::now(),
            });
        }
        if first_packet {
            shared.notify_output();
        }
    }

    pub fn start(&self) -> Result<()> {
        self.0.shared.audible.store(true, Ordering::Release);
        self.ensure_worker()
    }

    /// Another stream to play with the source (a host's microphone); it
    /// leaves the mix when ended.
    pub(crate) fn add_voice(&self) -> Result<Arc<mix::Voice>> {
        let voice = mix::Voice::new();
        self.start()?;
        lock(&self.0.shared.voices).add(voice.clone());
        // A playback of voices alone (a call) opens its output for them.
        if !self.0.shared.receiving.swap(true, Ordering::AcqRel) {
            self.0.shared.notify_output();
        }
        Ok(voice)
    }

    fn ensure_worker(&self) -> Result<()> {
        let mut worker = lock(&self.0.worker);
        if worker.as_ref().is_some_and(JoinHandle::is_finished)
            && worker.take().unwrap().join().is_err()
        {
            tracing::warn!("audio output worker panicked");
        }
        if worker.is_some() || self.0.shared.stopped.load(Ordering::Acquire) {
            return Ok(());
        }
        let shared = Arc::clone(&self.0.shared);
        shared.started.store(true, Ordering::Release);
        let thread = std::thread::Builder::new()
            .name("audio-output".into())
            .spawn(move || output_worker(shared))
            .context(crate::i18n::t().session.audio_output_thread_failed);
        match thread {
            Ok(thread) => *worker = Some(thread),
            Err(error) => {
                self.0.shared.started.store(false, Ordering::Release);
                lock(&self.0.shared.status).failed(format!("{error:#}"), true);
                return Err(error);
            }
        }
        Ok(())
    }

    pub async fn close(&self) {
        self.0.shared.stopped.store(true, Ordering::Release);
        self.0.shared.clear_levels();
        let worker = lock(&self.0.worker).take();
        if let Some(worker) = worker {
            worker.thread().unpark();
            let _ = tokio::task::spawn_blocking(move || worker.join()).await;
        }
    }
    pub(crate) fn suspend(&self) {
        self.0.shared.audible.store(false, Ordering::Release);
        self.0.shared.clear_levels();
    }
}

impl Drop for Owner {
    fn drop(&mut self) {
        self.shared.stopped.store(true, Ordering::Release);
        if let Some(worker) = lock(&self.worker).take() {
            worker.thread().unpark();
            let _ = worker.join();
        }
    }
}

struct Engine {
    shared: Arc<Shared>,
    receiver: neteq::Receiver,
    /// The minimum delay last applied to `receiver`.
    minimum_delay: u32,
    generation: u64,
    seen: VecDeque<(u16, u32)>,
    stats: neteq::Statistics,
    blocks: u64,
    started: bool,
}

impl Engine {
    fn new(shared: Arc<Shared>) -> Result<Self> {
        Ok(Self {
            shared,
            receiver: neteq::Receiver::new()?,
            minimum_delay: 0,
            generation: 0,
            seen: VecDeque::with_capacity(256),
            stats: neteq::Statistics::default(),
            blocks: 0,
            started: false,
        })
    }

    fn reset(&mut self, generation: u64) -> Result<()> {
        // FlushBuffers alone retains codec state. A new source gets a new
        // packet timeline, decoder, PLC history and time-stretching state.
        let receiver = neteq::Receiver::new()?;
        self.receiver = receiver;
        self.minimum_delay = 0;
        self.generation = generation;
        self.seen.clear();
        self.stats = neteq::Statistics::default();
        self.blocks = 0;
        self.started = false;
        Ok(())
    }

    fn block(&mut self, output: &mut [f32; BLOCK * 2]) -> Result<()> {
        self.source_block(output)?;
        let mut voices = lock(&self.shared.voices);
        if !voices.is_empty() {
            voices.mix_into(output)?;
            for sample in output.iter_mut() {
                *sample = mix::limit(*sample);
            }
        }
        Ok(())
    }

    fn source_block(&mut self, output: &mut [f32; BLOCK * 2]) -> Result<()> {
        let generation = self.shared.generation.load(Ordering::Acquire);
        let waveform_epoch = self.shared.waveform.epoch();
        if generation != self.generation {
            self.reset(generation)?;
        }
        let minimum_delay = if self.shared.cinema.load(Ordering::Relaxed) {
            CINEMA_AUDIO_DELAY_MS
        } else {
            0
        };
        if minimum_delay != self.minimum_delay && self.receiver.set_minimum_delay(minimum_delay) {
            self.minimum_delay = minimum_delay;
        }
        for _ in 0..200 {
            let Some(packet) = self.shared.packets.pop() else {
                break;
            };
            if packet.generation != generation
                || self.seen.contains(&(packet.sequence, packet.timestamp))
            {
                continue;
            }
            if self.seen.len() == 256 {
                self.seen.pop_front();
            }
            self.seen.push_back((packet.sequence, packet.timestamp));
            if self
                .receiver
                .insert(&packet.data, packet.timestamp, packet.sequence, packet.arrived)
            {
                self.started = true;
            } else {
                let _ = self
                    .shared
                    .audit
                    .push((generation, Audit::Rejected(packet.sequence)));
            }
        }
        if !self.started {
            output.fill(0.0);
            return Ok(());
        }
        // NetEq owns RTP packet duration, redundant frames, late-packet
        // admission, PLC, Merge and sample-domain time stretching. The device
        // still consumes exactly 10 ms; no application-level PCM truncation.
        let previous = self.stats;
        self.receiver.block(output, &mut self.stats)?;
        self.shared
            .waveform
            .record(output, self.blocks, waveform_epoch);
        let produced = self
            .stats
            .output_samples
            .saturating_sub(previous.output_samples);
        let concealed = self
            .stats
            .concealed_samples
            .saturating_sub(previous.concealed_samples);
        self.shared
            .output_samples
            .fetch_add(produced, Ordering::Relaxed);
        self.shared
            .concealed
            .fetch_add(concealed, Ordering::Relaxed);
        let peak = output
            .iter()
            .fold(0.0_f32, |peak, sample| peak.max(sample.abs()));
        self.shared
            .peak
            .fetch_max(peak.to_bits(), Ordering::Relaxed);
        self.blocks += 1;
        if self.blocks.is_multiple_of(500) {
            let _ = self
                .shared
                .audit
                .push((generation, Audit::Statistics(self.stats)));
        }

        Ok(())
    }
}

impl Drop for Engine {
    fn drop(&mut self) {
        if self.started {
            tracing::info!(?self.stats, "native NetEq playout ended");
        }
    }
}
struct Renderer {
    engine: Engine,
    /// Where the call's blocks go, with this callback's output gain.
    published: Option<&'static crate::platform::windows::call_sound::Writer>,
    gain: f32,
    resampler: Option<dsp::Resampler>,
    input: [f32; BLOCK * 2],
    input_offset: usize,
    output: Vec<f32>,
    output_offset: usize,
    output_len: usize,
}

impl Renderer {
    fn new(shared: Arc<Shared>, rate: u32) -> Result<Self> {
        ensure!(
            (8_000..=384_000).contains(&rate),
            "{}",
            (crate::i18n::t().session.audio_output_rate_unsupported)(rate)
        );
        let published = if shared.call.load(Ordering::Acquire) {
            crate::platform::windows::call_sound::writer()
        } else {
            None
        };
        Ok(Self {
            engine: Engine::new(shared)?,
            published,
            gain: 1.0,
            resampler: if rate == RATE {
                None
            } else {
                Some(dsp::Resampler::new(rate)?)
            },
            input: [0.0; BLOCK * 2],
            input_offset: BLOCK * 2,
            output: vec![0.0; (rate as usize / 100 + 64) * 2],
            output_offset: 0,
            output_len: 0,
        })
    }

    fn next(&mut self, health: &OutputHealth) -> Result<[f32; 2]> {
        while self.output_offset == self.output_len {
            if self.input_offset == self.input.len() {
                self.engine.block(&mut self.input)?;
                self.input_offset = 0;
                if let Some(writer) = self.published
                    && health.is_current(&self.engine.shared)
                {
                    writer.push(&self.input, self.gain);
                }
            }
            if let Some(resampler) = self.resampler.as_mut() {
                let (used, written) =
                    resampler.process(&self.input[self.input_offset..], &mut self.output)?;
                ensure!(used != 0 || written != 0, "{}", crate::i18n::t().session.audio_resample_stalled);
                self.input_offset += used;
                self.output_len = written;
            } else {
                self.output[..self.input.len()].copy_from_slice(&self.input);
                self.input_offset = self.input.len();
                self.output_len = self.input.len();
            }
            self.output_offset = 0;
        }
        let pair = [
            self.output[self.output_offset],
            self.output[self.output_offset + 1],
        ];
        self.output_offset += 2;
        Ok(pair)
    }

    /// 48 kHz frames produced but not yet handed to the device.
    fn unconsumed(&self) -> u64 {
        ((self.input.len() - self.input_offset) / 2) as u64
    }
}

/// An open output stream and its call sound publication, when enabled.
struct Playing {
    stream: Option<cpal::Stream>,
    health: Arc<OutputHealth>,
    published: Option<&'static crate::platform::windows::call_sound::Writer>,
}

impl Drop for Playing {
    fn drop(&mut self) {
        self.health.retired.store(true, Ordering::Release);
        // WASAPI joins the callback thread when the stream is dropped. Finish
        // any in-flight callback before ending the publication.
        drop(self.stream.take());
        if let Some(writer) = self.published {
            writer.end();
        }
    }
}

fn build_stream<T: cpal::SizedSample + cpal::FromSample<f32>>(
    device: &cpal::Device,
    config: &cpal::StreamConfig,
    shared: Arc<Shared>,
    health: Arc<OutputHealth>,
) -> Result<Playing> {
    let channels = config.channels as usize;
    ensure!(channels > 0, "{}", crate::i18n::t().session.audio_output_no_channels);
    let mut renderer = Renderer::new(Arc::clone(&shared), config.sample_rate)?;
    let published = renderer.published;
    let errors = Arc::clone(&shared);
    let playback_health = Arc::clone(&health);
    let error_health = Arc::clone(&health);
    let stream = device
        .build_output_stream(
            *config,
            move |output: &mut [T], info: &cpal::OutputCallbackInfo| {
                if !playback_health.is_current(&shared) {
                    output.fill(T::from_sample(0.0));
                    return;
                }
                shared.callbacks.fetch_add(1, Ordering::Relaxed);
                let bits = shared.settings.load(Ordering::Relaxed);
                let gain = if bits & 256 != 0
                    || shared.stopped.load(Ordering::Acquire)
                    || !shared.audible.load(Ordering::Acquire)
                {
                    0.0
                } else {
                    (bits & 255) as f32 / 100.0
                };
                if let Some(writer) = renderer.published
                    && playback_health.is_current(&shared)
                {
                    let time = info.timestamp().callback.duration_since(cpal::StreamInstant::ZERO);
                    writer.anchor((time.as_nanos() / 100) as u64, renderer.unconsumed());
                    renderer.gain = if shared.session_muted.load(Ordering::Relaxed) { 0.0 } else { gain };
                }
                let mut peaks = [0.0_f32; 2];
                let mut input_peaks = [0.0_f32; 2];
                for frame in output.chunks_mut(channels) {
                    let pair = if playback_health.error.get().is_some() {
                        [0.0; 2]
                    } else {
                        renderer.next(&playback_health).unwrap_or_else(|error| {
                            let message = crate::i18n::t().session.audio_processing_failed;
                            playback_health.report(&shared, format!("{message}: {error:#}"));
                            [0.0; 2]
                        })
                    };
                    for (channel, sample) in frame.iter_mut().enumerate() {
                        let value = if channels == 1 {
                            (pair[0] + pair[1]) * 0.5
                        } else {
                            pair.get(channel).copied().unwrap_or(0.0)
                        };
                        let input_peak = value.abs();
                        let value = (value * gain).clamp(-1.0, 1.0);
                        if channels == 1 {
                            input_peaks[0] = input_peaks[0].max(input_peak);
                            input_peaks[1] = input_peaks[0];
                            peaks[0] = peaks[0].max(value.abs());
                            peaks[1] = peaks[0];
                        } else if channel < 2 {
                            input_peaks[channel] = input_peaks[channel].max(input_peak);
                            peaks[channel] = peaks[channel].max(value.abs());
                        }
                        *sample = T::from_sample(value);
                    }
                }
                if playback_health.is_current(&shared) {
                    shared.input_level.record(input_peaks);
                    shared.output_level.record(peaks);
                    if !output.is_empty() && playback_health.record_callback(Instant::now()) {
                        shared.notify_output();
                    }
                }
            },
            move |error| {
                let message =
                    (crate::i18n::t().session.audio_output_interrupted)(&error.to_string());
                error_health.report(&errors, message);
            },
            None,
        )
        .context(crate::i18n::t().session.audio_output_open_failed)?;
    if let Some(writer) = published {
        writer.begin(device.id().map(|id| id.id().to_owned()).unwrap_or_default().as_str());
    }
    let started = stream.play();
    let playing = Playing {
        stream: Some(stream),
        health,
        published,
    };
    started.context(crate::i18n::t().session.audio_output_start_failed)?;
    Ok(playing)
}

fn open_output(
    device: &cpal::Device,
    shared: Arc<Shared>,
    health: Arc<OutputHealth>,
) -> Result<Playing> {
    let config = device
        .default_output_config()
        .context(crate::i18n::t().session.audio_output_format_unreadable)?;
    let format = config.sample_format();
    let config = config.config();
    match format {
        cpal::SampleFormat::F32 => build_stream::<f32>(device, &config, shared, health),
        cpal::SampleFormat::F64 => build_stream::<f64>(device, &config, shared, health),
        cpal::SampleFormat::I16 => build_stream::<i16>(device, &config, shared, health),
        cpal::SampleFormat::I24 => build_stream::<cpal::I24>(device, &config, shared, health),
        cpal::SampleFormat::I32 => build_stream::<i32>(device, &config, shared, health),
        cpal::SampleFormat::U16 => build_stream::<u16>(device, &config, shared, health),
        _ => Err(anyhow!("{}", (crate::i18n::t().session.audio_output_format_unsupported)(&format.to_string()))),
    }
}

fn resolve_output_device(
    host: &cpal::Host,
    selection: Option<&cpal::DeviceId>,
) -> Option<cpal::Device> {
    let id = match selection {
        Some(id) => id.clone(),
        None => host.default_output_device()?.id().ok()?,
    };
    // The worker follows default-device changes. Open the concrete WASAPI
    // endpoint so CPAL's virtual default stream does not also manage routing.
    host.device_by_id(&id).filter(DeviceTrait::supports_output)
}

struct OutputThread<'a> {
    shared: &'a Shared,
    com_initialized: bool,
}

impl Drop for OutputThread<'_> {
    fn drop(&mut self) {
        if self.com_initialized {
            unsafe { windows::Win32::System::Com::CoUninitialize() };
        }
        *lock(&self.shared.output_thread) = None;
        self.shared.started.store(false, Ordering::Release);
    }
}

/// This process's default audio session on output `id` (the one its streams
/// join): named for the volume mixer, and its volume control.
fn mixer_session(id: &str) -> Option<windows::Win32::Media::Audio::ISimpleAudioVolume> {
    use windows::Win32::Media::Audio::{IAudioSessionManager, IMMDeviceEnumerator, MMDeviceEnumerator};
    use windows::Win32::System::Com::{CLSCTX_ALL, CoCreateInstance};
    use windows::core::HSTRING;
    // SAFETY: plain COM calls on interfaces this function holds.
    unsafe {
        let enumerator: IMMDeviceEnumerator = CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL).ok()?;
        let device = enumerator.GetDevice(&HSTRING::from(id)).ok()?;
        let manager: IAudioSessionManager = device.Activate(CLSCTX_ALL, None).ok()?;
        if let Ok(control) = manager.GetAudioSessionControl(None, 0) {
            let _ = control.SetDisplayName(&HSTRING::from(crate::product::PRODUCT_NAME), std::ptr::null());
            if let Ok(exe) = std::env::current_exe() {
                let _ = control.SetIconPath(&HSTRING::from(format!("{},0", exe.display())), std::ptr::null());
            }
        }
        manager.GetSimpleAudioVolume(None, 0).ok()
    }
}

/// Sets this process's mixer volume and mute on output `id` (`dev call-sound`).
pub(crate) fn set_mixer(id: &str, volume: f32, mute: bool) {
    use windows::Win32::Foundation::{S_FALSE, S_OK};
    use windows::Win32::System::Com::{COINIT_MULTITHREADED, CoInitializeEx, CoUninitialize};

    // SAFETY: COM for the calling thread.
    let initialized = unsafe { CoInitializeEx(None, COINIT_MULTITHREADED) };
    if let Some(session) = mixer_session(id) {
        // SAFETY: plain calls on the session's volume control.
        unsafe {
            let _ = session.SetMasterVolume(volume, std::ptr::null());
            let _ = session.SetMute(mute, std::ptr::null());
        }
    }
    if initialized == S_OK || initialized == S_FALSE {
        // SAFETY: release only our successful initialization, after the session.
        unsafe { CoUninitialize() };
    }
}

fn output_worker(shared: Arc<Shared>) {
    use windows::Win32::System::Com::{COINIT_MULTITHREADED, CoInitializeEx};

    *lock(&shared.output_thread) = Some(std::thread::current());
    let mut thread = OutputThread {
        shared: &shared,
        com_initialized: false,
    };
    if let Err(error) = unsafe { CoInitializeEx(None, COINIT_MULTITHREADED) }.ok() {
        let message = format!("{}: {error}", crate::i18n::t().session.audio_output_com_failed);
        tracing::warn!(error = %message, "audio output COM initialization failed");
        lock(&shared.status).failed(message, true);
        return;
    }
    thread.com_initialized = true;
    let host = cpal::default_host();
    let mut stream: Option<Playing> = None;
    // This process's session on the open output, as the volume mixer sets
    // it, and the slider last seen.
    let mut session: Option<windows::Win32::Media::Audio::ISimpleAudioVolume> = None;
    let mut slider: Option<f32> = None;
    let mut current_id = None;
    let mut current_selection = None;
    let mut current_generation = 0;
    let mut failures = 0_u32;
    let mut confirmed = false;
    let mut next_check = Instant::now();
    let mut next_retry = next_check;
    while !shared.stopped.load(Ordering::Acquire) {
        while let Some((generation, event)) = shared.audit.pop() {
            if generation != shared.generation.load(Ordering::Acquire) {
                continue;
            }
            match event {
                Audit::Rejected(sequence) => {
                    tracing::debug!(sequence, "NetEq rejected an audio packet")
                }
                Audit::Statistics(stats) => tracing::debug!(
                    buffer_ms = stats.buffer_ms,
                    target_ms = stats.target_ms,
                    concealed_samples = stats.concealed_samples,
                    inserted_samples = stats.inserted_samples,
                    removed_samples = stats.removed_samples,
                    discarded_packets = stats.discarded_packets,
                    "native NetEq playout"
                ),
            }
        }

        let retry = shared.retry.swap(false, Ordering::AcqRel);
        let refresh = shared.refresh_devices.swap(false, Ordering::AcqRel);
        let generation = shared.generation.load(Ordering::Acquire);
        let now = Instant::now();
        let stream_error = stream
            .as_ref()
            .and_then(|playing| playing.health.error.get())
            .cloned();
        if !retry
            && !confirmed
            && stream_error.is_none()
            && stream
                .as_ref()
                .is_some_and(|playing| {
                    playing.health.is_current(&shared)
                        && playing.health.sustained.load(Ordering::Acquire)
                })
        {
            confirmed = true;
            failures = 0;
            lock(&shared.status).recovered();
        }
        let receiving = shared.receiving.load(Ordering::Acquire);
        if next_check <= now
            || retry
            || refresh
            || stream_error.is_some()
            || generation != current_generation
            || (stream.is_none() && receiving && now >= next_retry)
        {
            let available = host.output_devices().map(|devices| {
                devices
                    .filter_map(|device| {
                        Some(OutputDevice {
                            id: device.id().ok()?,
                            name: device.description().ok()?.name().to_owned(),
                        })
                    })
                    .collect()
            });
            *lock(&shared.output_devices) = match available {
                Ok(devices) => OutputDevices {
                    devices,
                    error: None,
                    loaded: true,
                },
                Err(error) => OutputDevices {
                    error: Some((crate::i18n::t().session.audio_output_devices_unreadable)(&error.to_string())),
                    loaded: true,
                    ..Default::default()
                },
            };
            let selection = lock(&shared.selected_output).clone();
            let device = resolve_output_device(&host, selection.as_ref());
            let id = device.as_ref().and_then(|device| device.id().ok());
            let changed = id != current_id
                || selection != current_selection
                || retry
                || generation != current_generation;
            if changed || stream_error.is_some() {
                // End the old publication before opening a replacement, which
                // may begin publishing to the same shared ring.
                drop(stream.take());
                session = None;
                slider = None;
                shared.clear_levels();
            }
            if changed {
                failures = 0;
                next_retry = now;
                current_id = id;
                current_selection = selection.clone();
                current_generation = generation;
                lock(&shared.status).device.clear();
            }
            if let Some(error) = stream_error {
                if !changed {
                    failures = failures.saturating_add(1);
                }
                let persistent = failures >= OUTPUT_FAILURE_LIMIT;
                tracing::warn!(%error, endpoint = ?current_id, failures, "audio output interrupted; recovering");
                lock(&shared.status).failed(error, persistent);
                if persistent {
                    next_retry = Instant::now() + Duration::from_secs(5);
                }
            }
            if stream.is_none() && receiving && Instant::now() >= next_retry {
                // Old audio collected while no output was available must not be replayed.
                while shared.packets.pop().is_some() {}
                let health = Arc::new(OutputHealth {
                    generation,
                    ..OutputHealth::default()
                });
                match device.as_ref().map_or_else(
                    || {
                        Err(anyhow!(
                            "{}",
                            if selection.is_some() {
                                crate::i18n::t().session.audio_output_selected_unavailable
                            } else {
                                crate::i18n::t().session.audio_output_none
                            }
                        ))
                    },
                    |device| open_output(device, Arc::clone(&shared), Arc::clone(&health)),
                ) {
                    Ok(output) => {
                        stream = Some(output);
                        confirmed = false;
                        session = device
                            .as_ref()
                            .and_then(|d| d.id().ok())
                            .and_then(|id| mixer_session(id.id()));
                        let name = device
                            .as_ref()
                            .and_then(|device| device.description().ok())
                            .map(|description| description.name().to_owned())
                            .unwrap_or_default();
                        lock(&shared.status).device = name.clone();
                        tracing::info!(device = %name, "native Opus audio output started");
                    }
                    Err(error) => {
                        failures = failures.saturating_add(1);
                        let persistent = failures >= OUTPUT_FAILURE_LIMIT;
                        let message = format!("{error:#}");
                        tracing::warn!(error = %message, endpoint = ?current_id, failures,
                            callback_error = ?health.error.get(), "audio output initialization failed");
                        lock(&shared.status).failed(message, persistent);
                        next_retry = Instant::now()
                            + Duration::from_secs(if persistent { 5 } else { 1 });
                    }
                }
            }
            next_check = Instant::now() + Duration::from_secs(1);
        }
        if stream.is_none() {
            session = None;
            slider = None;
        }
        if let Some(volume) = &session {
            // SAFETY: plain queries of the session's volume.
            let (muted, level) = unsafe {
                (volume.GetMute().is_ok_and(|m| m.as_bool()), volume.GetMasterVolume().ok())
            };
            shared.session_muted.store(muted, Ordering::Relaxed);
            // The slider's curve is the mixer's own: a move is told, and
            // the loopback's canceller learns the new gain.
            if level.is_some() && slider.is_some_and(|s| level.is_some_and(|l| (l - s).abs() > 0.001)) {
                if shared.call.load(Ordering::Relaxed)
                    && let Some(writer) = crate::platform::windows::call_sound::writer()
                {
                    writer.mixer_moved();
                }
            }
            slider = level.or(slider);
        } else {
            shared.session_muted.store(false, Ordering::Relaxed);
        }
        // A call follows the mixer closely (a mute within 20 ms): its sound
        // is taken out of the loopback by what was played.
        let wait = if shared.call.load(Ordering::Relaxed) { 20 } else { 100 };
        std::thread::park_timeout(Duration::from_millis(wait));
    }
    drop(stream);
    shared.clear_levels();
    tracing::info!(
        output_samples = shared.output_samples.load(Ordering::Relaxed),
        concealed_samples = shared.concealed.load(Ordering::Relaxed),
        output_callbacks = shared.callbacks.load(Ordering::Relaxed),
        peak = f32::from_bits(shared.peak.load(Ordering::Relaxed)),
        "native audio output closed"
    );
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn setting_the_mixer_balances_only_successful_com_initializations() {
        use windows::Win32::Foundation::{RPC_E_CHANGED_MODE, S_OK};
        use windows::Win32::System::Com::{
            COINIT_APARTMENTTHREADED, COINIT_MULTITHREADED, CoInitializeEx, CoUninitialize,
        };

        // A nonexistent endpoint exercises COM ownership without changing audio.
        for mode in [COINIT_MULTITHREADED, COINIT_APARTMENTTHREADED] {
            std::thread::spawn(move || {
                set_mixer("farwing-test-missing-endpoint", 1.0, false);
                // STA can initialize only if set_mixer released its MTA reference.
                assert_eq!(unsafe { CoInitializeEx(None, COINIT_APARTMENTTHREADED) }, S_OK);
                unsafe { CoUninitialize() };

                assert_eq!(unsafe { CoInitializeEx(None, mode) }, S_OK);
                set_mixer("farwing-test-missing-endpoint", 1.0, false);
                let other = if mode == COINIT_MULTITHREADED { COINIT_APARTMENTTHREADED } else { COINIT_MULTITHREADED };
                assert_eq!(unsafe { CoInitializeEx(None, other) }, RPC_E_CHANGED_MODE,
                    "the caller's apartment must survive");
                unsafe { CoUninitialize() };
                assert_eq!(unsafe { CoInitializeEx(None, other) }, S_OK,
                    "S_FALSE must not leak a reference");
                unsafe { CoUninitialize() };
            }).join().unwrap();
        }
    }

    #[test]
    fn output_callbacks_are_invalidated_by_replacement_or_source_change() {
        let playback = AudioPlayback::new();
        let shared = &playback.0.shared;
        let health = Arc::new(OutputHealth::default());
        let playing = Playing {
            stream: None,
            health: Arc::clone(&health),
            published: None,
        };
        assert!(health.is_current(shared));

        drop(playing);
        let replacement = OutputHealth::default();
        assert!(!health.is_current(shared));
        assert!(replacement.is_current(shared));

        shared.generation.fetch_add(1, Ordering::AcqRel);
        assert!(!replacement.is_current(shared));
        replacement.report(shared, "old output callback".to_owned());
        assert!(replacement.error.get().is_none());
    }
}
