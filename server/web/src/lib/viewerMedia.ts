/// Wait for the displayed picture. The initial connection may already have a frame.
export function waitForVideoFrame(video: HTMLVideoElement, presented: () => void, acceptCurrent = false): () => void {
  if (acceptCurrent && video.readyState >= 2 && video.videoWidth > 0) {
    let cancelled = false;
    queueMicrotask(() => {
      if (!cancelled) presented();
    });
    return () => {
      cancelled = true;
    };
  }
  if (typeof video.requestVideoFrameCallback === 'function') {
    const id = video.requestVideoFrameCallback(presented);
    return () => video.cancelVideoFrameCallback(id);
  }
  const initialTime = video.currentTime;
  const hadFrame = video.readyState >= 2;
  const events = ['loadeddata', 'playing', 'timeupdate'];
  const cancel = () => {
    for (const event of events) video.removeEventListener(event, check);
  };
  const check = () => {
    if (video.readyState < 2 || !video.videoWidth || (hadFrame && video.currentTime === initialTime)) return;
    cancel();
    presented();
  };
  for (const event of events) video.addEventListener(event, check);
  return cancel;
}

export function viewerToolbarMode(playing: boolean, autoHide: boolean, revealed: boolean, interacting: boolean) {
  if (!playing || !autoHide || interacting) return 'pinned';
  return revealed ? 'auto' : 'hidden';
}

export type SoundState = 'initial' | 'starting' | 'playing' | 'muted' | 'blocked';
type SoundMedia = Pick<HTMLMediaElement, 'muted' | 'play'>;
type SoundPointer = Pick<PointerEvent, 'button' | 'pointerId' | 'pointerType'>;

/// Playback intent survives stream replacement and supersedes late play() results.
export class ViewerSound {
  state: SoundState = 'initial';
  private attempt = 0;
  private picturePointer?: number;
  private changed: (state: SoundState) => void;

  constructor(changed: (state: SoundState) => void) {
    this.changed = changed;
  }

  private set(state: SoundState) {
    this.state = state;
    this.changed(state);
  }

  pictureDown(media: SoundMedia, pointer: SoundPointer, userActive: boolean) {
    if (this.state !== 'initial') return;
    if (pointer.pointerType === 'touch' || pointer.pointerType === 'pen') {
      // Some browsers grant activation on pointerup for touch and pen.
      if (!userActive) {
        this.picturePointer ??= pointer.pointerId;
        return;
      }
    } else if (pointer.button !== 0) return;
    void this.unmute(media, true);
  }

  pictureEnd(pointerId: number, media?: SoundMedia) {
    if (this.picturePointer !== pointerId) return;
    this.picturePointer = undefined;
    if (media) void this.unmute(media, true);
  }

  async unmute(media: SoundMedia, automatic: boolean) {
    if (automatic && this.state !== 'initial') return;
    this.picturePointer = undefined;
    const attempt = ++this.attempt;
    this.set('starting');
    media.muted = false;
    try {
      await media.play();
      if (attempt === this.attempt) this.set('playing');
    } catch {
      if (attempt !== this.attempt) return;
      media.muted = true;
      this.set('blocked');
    }
  }

  mute(media: Pick<HTMLMediaElement, 'muted'>) {
    this.attempt++;
    this.picturePointer = undefined;
    media.muted = true;
    this.set('muted');
  }
}
