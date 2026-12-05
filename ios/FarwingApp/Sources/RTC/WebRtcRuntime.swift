import Foundation
import AVFoundation
import VideoToolbox
import WebRTC
import FarwingProtocol
import FarwingSessionCore

enum AudioRuntimeEvent: Equatable, Sendable { case playoutError, recordError, routeChanged, interrupted, resumed }
/// WebRTC owns the audio unit. Only this object changes its shared AVAudioSession configuration.
final class WebRtcRuntime: NSObject, RTCAudioSessionDelegate, @unchecked Sendable {
    let factory: RTCPeerConnectionFactory
    let decoderFactory: RTCDefaultVideoDecoderFactory
    let audioEvents = EventStream<AudioRuntimeEvent>()
    private let stateLock = NSLock()
    private var microphoneWanted = false, acquired = false
    override init() {
        RTCInitializeSSL()
        let decoder = RTCDefaultVideoDecoderFactory(); decoderFactory = decoder
        factory = RTCPeerConnectionFactory(encoderFactory: RTCDefaultVideoEncoderFactory(), decoderFactory: decoder)
        super.init()
        RTCAudioSession.sharedInstance().add(self)
    }
    deinit { RTCAudioSession.sharedInstance().remove(self) }
    func acquireAudio() throws {
        let audio = RTCAudioSession.sharedInstance()
        audio.lockForConfiguration(); defer { audio.unlockForConfiguration() }
        guard !acquired else { return }
        let config = RTCAudioSessionConfiguration.webRTC()
        config.category = AVAudioSession.Category.playAndRecord.rawValue
        config.categoryOptions = [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
        config.mode = AVAudioSession.Mode.voiceChat.rawValue
        config.outputNumberOfChannels = 2; config.ioBufferDuration = 0.01
        audio.ignoresPreferredAttributeConfigurationErrors = true
        try audio.setConfiguration(config, active: true)
        acquired = true
    }
    func releaseAudio() {
        setMicrophoneWanted(false)
        let audio = RTCAudioSession.sharedInstance(); audio.lockForConfiguration(); defer { audio.unlockForConfiguration() }
        if acquired { try? audio.setActive(false); acquired = false }
    }
    func setMicrophoneWanted(_ value: Bool) { stateLock.lock(); microphoneWanted = value; stateLock.unlock() }
    private func audioFailed() {
        stateLock.lock(); let recording = microphoneWanted; stateLock.unlock()
        audioEvents.emit(recording ? .recordError : .playoutError)
    }
    func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in AVAudioSession.sharedInstance().requestRecordPermission { continuation.resume(returning: $0) } }
    }
    func useSpeaker(_ enabled: Bool) throws {
        let audio = RTCAudioSession.sharedInstance(); audio.lockForConfiguration(); defer { audio.unlockForConfiguration() }
        try audio.overrideOutputAudioPort(enabled ? .speaker : .none)
    }
    var decoders: [SessionJSON.Decoder] {
        // Restrict the negotiation to the architecture's H.264/AV1 8-bit 4:2:0 boundary.
        let supported = Set(decoderFactory.supportedCodecs().compactMap { DecoderCapabilities.receiveCodec($0.name, parameters: $0.parameters)?.rawValue })
        return [SessionJSON.Codec.h264, .av1].compactMap { codec in
            guard supported.contains(codec.rawValue) else { return nil }
            // Stock M125 AV1 is a native software decoder; VT support alone does not change that factory.
            let hardware = codec == .h264 && VTIsHardwareDecodeSupported(kCMVideoCodecType_H264)
            return SessionJSON.Decoder(codec: codec, chroma444: false, bit10: false, width: hardware ? 3840 : 1920, height: hardware ? 2160 : 1080, hardware: hardware)
        }
    }
    func audioSession(_ audioSession: RTCAudioSession, failedToSetActive active: Bool, error: Error) { if active { audioFailed() } }
    func audioSession(_ audioSession: RTCAudioSession, audioUnitStartFailedWithError error: Error) { audioFailed() }
    func audioSessionDidBeginInterruption(_ session: RTCAudioSession) { audioEvents.emit(.interrupted) }
    func audioSessionDidEndInterruption(_ session: RTCAudioSession, shouldResumeSession: Bool) { if shouldResumeSession { audioEvents.emit(.resumed) } }
    func audioSessionDidChangeRoute(_ session: RTCAudioSession, reason: AVAudioSession.RouteChangeReason, previousRoute: AVAudioSessionRouteDescription) { audioEvents.emit(.routeChanged) }
    func audioSessionMediaServerTerminated(_ session: RTCAudioSession) { audioFailed() }
}

/// A cancellation-safe one-shot bridge; late native callbacks cannot resume a continuation twice.
private final class RTCResultGate<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<T, Error>?
    private var result: Result<T, Error>?
    func install(_ continuation: CheckedContinuation<T, Error>) {
        lock.lock(); if let result { lock.unlock(); continuation.resume(with: result) }
        else { self.continuation = continuation; lock.unlock() }
    }
    func finish(_ value: Result<T, Error>) {
        lock.lock(); guard result == nil else { lock.unlock(); return }; result = value
        let waiting = continuation; continuation = nil; lock.unlock(); waiting?.resume(with: value)
    }
}
func rtcAwait<T>(_ operation: (@escaping (Result<T, Error>) -> Void) -> Void) async throws -> T {
    let gate = RTCResultGate<T>()
    let timeout = Task { try? await sleepMilliseconds(15_000); if !Task.isCancelled { gate.finish(.failure(OperationError.timeout)) } }
    defer { timeout.cancel() }
    return try await withTaskCancellationHandler(operation: {
        try Task.checkCancellation()
        return try await withCheckedThrowingContinuation { continuation in gate.install(continuation); operation { gate.finish($0) } }
    }, onCancel: { gate.finish(.failure(CancellationError())) })
}
extension RTCPeerConnection {
    func offer(restart: Bool) async throws -> RTCSessionDescription {
        try await rtcAwait { done in offer(for: RTCMediaConstraints(mandatoryConstraints: restart ? ["IceRestart": "true"] : nil, optionalConstraints: nil)) { sdp, error in
            if let error { done(.failure(error)) } else if let sdp { done(.success(sdp)) } else { done(.failure(OperationError.unavailable)) }
        } }
    }
    func applyLocal(_ sdp: RTCSessionDescription) async throws { let _: Void = try await rtcAwait { done in setLocalDescription(sdp) { error in if let error { done(.failure(error)) } else { done(.success(())) } } } }
    func applyRemote(_ sdp: RTCSessionDescription) async throws { let _: Void = try await rtcAwait { done in setRemoteDescription(sdp) { error in if let error { done(.failure(error)) } else { done(.success(())) } } } }
    func addCandidate(_ candidate: RTCIceCandidate) async throws { let _: Void = try await rtcAwait { done in add(candidate) { error in if let error { done(.failure(error)) } else { done(.success(())) } } } }
}
