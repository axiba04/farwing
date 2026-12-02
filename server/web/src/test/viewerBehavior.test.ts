import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { ClipboardSync } from '../lib/clipboard';
import type { Screens } from '../lib/fpp';
import type { PeerIo } from '../lib/peerio';
import type { Envelope } from '../lib/realtime';
import { closeEnding, Viewer, type ViewerEvents, type ViewerState } from '../lib/viewer';
import { ViewerSound, viewerToolbarMode, waitForVideoFrame } from '../lib/viewerMedia';

vi.mock('../lib/base', () => ({ BASE: '', sitePath: (path: string) => path }));
vi.mock('../lib/api', () => ({
  PROTOCOL_VERSION: 2,
  call: vi.fn(),
  errorReason: vi.fn(),
  errorText: (error: Error) => error.message,
}));

interface ViewerInternals {
  pc: {
    connectionState: RTCPeerConnectionState;
    addIceCandidate?: (candidate: RTCIceCandidateInit) => Promise<void>;
    getReceivers?: () => unknown[];
  };
  rt: { connected: boolean; resume: () => Promise<void> };
  gen: number;
  attempt: string;
  remoteGeneration: number;
  pendingCandidates: RTCIceCandidateInit[];
  controlHeld: boolean;
  stream: { getVideoTracks(): unknown[] };
  capture(id: number, start: boolean, track: number): Promise<void>;
  onScreens(screens: Screens): void;
  onConnectionState(): void;
  onClosed(code: number, reason: string): Promise<void>;
  onCandidate(envelope: Envelope<{ attempt_id: string; candidate: RTCIceCandidateInit }>): Promise<void>;
  restartIce(): Promise<void>;
  negotiate(restart: boolean): Promise<void>;
  startStallWatch(): void;
}

function createViewer(events: ViewerEvents = {}) {
  const viewer = new Viewer({ admit: vi.fn() }, events);
  return { viewer, peer: viewer as unknown as ViewerInternals };
}

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval', 'performance'] });
  vi.stubGlobal('window', globalThis);
  vi.stubGlobal('MediaStream', class {});
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

describe('viewing recovery', () => {
  test('terminal close codes keep their reason and do not open a new session', () => {
    expect(closeEnding(4001, 'superseded')).toMatchObject({ reason: 'replaced', recoverable: false, closeCode: 4001 });
    expect(closeEnding(4003, 'revoked')).toMatchObject({ reason: 'revoked', recoverable: false });
    expect(closeEnding(4004, 'kicked')).toMatchObject({ reason: 'kicked', recoverable: false });
    expect(closeEnding(4004, 'session ended')).toMatchObject({
      reason: 'session_ended',
      closeReason: 'session ended',
      recoverable: false,
    });
    expect(closeEnding(4004, 'host offline')).toMatchObject({ reason: 'host_offline', recoverable: true });
    expect(closeEnding(4009, 'unsupported')).toMatchObject({ reason: 'incompatible', recoverable: false });
    expect(closeEnding(1006, '')).toMatchObject({ closeCode: 1006, recoverable: true });
  });

  test('concurrent ICE failures wait for a single realtime resume and restart', async () => {
    const { viewer, peer } = createViewer();
    viewer.state = 'playing';
    peer.pc = { connectionState: 'failed' };
    peer.gen = peer.remoteGeneration = 1;
    peer.rt = {
      connected: false,
      resume: vi.fn(async () => {
        peer.rt.connected = true;
      }),
    };
    const offer = vi.spyOn(peer, 'negotiate').mockResolvedValue(undefined);
    const resume = peer.onClosed(1006, '');
    await peer.restartIce();
    await peer.restartIce();
    expect(offer).not.toHaveBeenCalled();
    expect(viewer.state).toBe('reconnecting');
    await vi.advanceTimersByTimeAsync(1000);
    await resume;
    await peer.restartIce();
    expect(peer.rt.resume).toHaveBeenCalledTimes(1);
    expect(offer).toHaveBeenCalledExactlyOnceWith(true);
  });

  test('old candidates are discarded and only the active generation is queued or applied', async () => {
    const { peer } = createViewer();
    const add = vi.fn().mockResolvedValue(undefined);
    peer.pc = { connectionState: 'connecting', addIceCandidate: add };
    peer.gen = 2;
    peer.attempt = 'attempt';
    const envelope = {
      v: 2,
      type: 'rtc.candidate',
      data: { attempt_id: 'attempt', candidate: { candidate: 'candidate' } },
    };
    await peer.onCandidate({ ...envelope, gen: 1 });
    expect(peer.pendingCandidates).toHaveLength(0);
    await peer.onCandidate({ ...envelope, gen: 2 });
    expect(peer.pendingCandidates).toEqual([envelope.data.candidate]);
    peer.remoteGeneration = 2;
    await peer.onCandidate({ ...envelope, gen: 1 });
    await peer.onCandidate({ ...envelope, gen: 2 });
    expect(add).toHaveBeenCalledExactlyOnceWith(envelope.data.candidate);
  });

  test('ICE connected still waits for a presented frame and reports a first-frame timeout', async () => {
    const pictureProblem = vi.fn();
    let showFrame: (() => void) | undefined;
    const video = {
      readyState: 2,
      videoWidth: 1920,
      requestVideoFrameCallback: vi.fn((presented: () => void) => {
        showFrame = presented;
        return 1;
      }),
      cancelVideoFrameCallback: vi.fn(),
    } as unknown as HTMLVideoElement;
    const { viewer, peer } = createViewer({
      pictureProblem,
      waitForFrame: (presented, acceptCurrent) => waitForVideoFrame(video, presented, acceptCurrent),
    });
    viewer.state = 'reconnecting';
    peer.pc = { connectionState: 'connected' };
    peer.gen = peer.remoteGeneration = 2;
    peer.stream = { getVideoTracks: () => [{}] };
    peer.onConnectionState();
    expect(viewer.state).toBe('reconnecting');
    await vi.advanceTimersByTimeAsync(12_000);
    expect(pictureProblem).toHaveBeenLastCalledWith('first_frame');
    showFrame?.();
    expect(viewer.state).toBe('playing');
    expect(pictureProblem).toHaveBeenLastCalledWith();
  });

  test('initial connection accepts a static frame rendered before ICE connected', async () => {
    const pictureProblem = vi.fn();
    const requestVideoFrameCallback = vi.fn();
    const video = { readyState: 2, videoWidth: 1920, requestVideoFrameCallback } as unknown as HTMLVideoElement;
    const { viewer, peer } = createViewer({
      pictureProblem,
      waitForFrame: (presented, acceptCurrent) => waitForVideoFrame(video, presented, acceptCurrent),
    });
    viewer.state = 'negotiating';
    peer.pc = { connectionState: 'connected' };
    peer.gen = peer.remoteGeneration = 1;
    peer.stream = { getVideoTracks: () => [{}] };
    peer.onConnectionState();
    await vi.advanceTimersByTimeAsync(12_000);
    expect(viewer.state).toBe('playing');
    expect(requestVideoFrameCallback).not.toHaveBeenCalled();
    expect(pictureProblem).not.toHaveBeenCalledWith('first_frame');
  });

  test('refresh observes the new frame before the screen switch reply', async () => {
    const pictureProblem = vi.fn();
    let present: (() => void) | undefined;
    const waitForFrame = vi.fn((presented: () => void) => {
      present = presented;
      return () => undefined;
    });
    const { viewer, peer } = createViewer({ pictureProblem, waitForFrame });
    viewer.state = 'playing';
    peer.controlHeld = true;
    peer.stream = { getVideoTracks: () => [{}] };
    let acknowledge = () => {};
    vi.spyOn(peer, 'capture').mockImplementation(async (_screen, start) => {
      if (!start) {
        expect(waitForFrame).not.toHaveBeenCalled();
        return;
      }
      expect(waitForFrame).toHaveBeenCalledExactlyOnceWith(expect.any(Function), false);
      present?.();
      await new Promise<void>((resolve) => {
        acknowledge = resolve;
      });
    });
    const refresh = viewer.refresh(1);
    await vi.advanceTimersByTimeAsync(12_000);
    expect(viewer.acceptingInput).toBe(false);
    expect(viewer.state).toBe('playing');
    acknowledge();
    await refresh;
    await vi.advanceTimersByTimeAsync(12_000);
    expect(pictureProblem).not.toHaveBeenCalledWith('first_frame');
    expect(waitForFrame).toHaveBeenCalledTimes(1);
    expect(viewer.acceptingInput).toBe(true);
  });

  test('a rejected refresh cancels its pending video frame callback and timer', async () => {
    const pictureProblem = vi.fn();
    const cancel = vi.fn();
    const { viewer, peer } = createViewer({ pictureProblem, waitForFrame: () => cancel });
    viewer.state = 'playing';
    peer.stream = { getVideoTracks: () => [{}] };
    vi.spyOn(peer, 'capture').mockResolvedValueOnce(undefined).mockRejectedValueOnce(new Error('refused'));
    await expect(viewer.refresh(1)).rejects.toThrow('refused');
    await vi.advanceTimersByTimeAsync(12_000);
    expect(cancel).toHaveBeenCalledTimes(1);
    expect(pictureProblem).not.toHaveBeenCalledWith('first_frame');
  });

  test('progress on a picture-in-picture receiver cannot hide a desktop stall', async () => {
    const pictureProblem = vi.fn();
    const { viewer, peer } = createViewer({ pictureProblem });
    viewer.state = 'playing';
    const desktop = {};
    let bytes = 0;
    const pip = vi.fn();
    peer.stream = { getVideoTracks: () => [desktop] };
    peer.pc = {
      connectionState: 'connected',
      getReceivers: () => [
        { track: {}, getStats: pip },
        {
          track: desktop,
          getStats: async () =>
            new Map([[1, { type: 'inbound-rtp', kind: 'video', framesDecoded: 1, bytesReceived: ++bytes }]]),
        },
      ],
    };
    peer.startStallWatch();
    await vi.advanceTimersByTimeAsync(3500);
    expect(pictureProblem).toHaveBeenCalledWith('stalled');
    expect(pip).not.toHaveBeenCalled();
  });

  test('only the latest screen selection is published and a failed selection restores the last visible screen', async () => {
    const screens = vi.fn();
    const { viewer, peer } = createViewer({ screens });
    viewer.state = 'playing';
    peer.controlHeld = true;
    const putScreen = (id: number) => peer.onScreens({ current: id, screens: [{ id, track: 0 }] } as Screens);
    putScreen(1);
    let finish = () => {};
    const capture = vi.spyOn(peer, 'capture').mockImplementation(async (id) => {
      if (id === 2)
        await new Promise<void>((resolve) => {
          finish = resolve;
        });
      if (id === 4) throw new Error('refused');
      putScreen(id);
    });
    const release = vi.spyOn(viewer.input, 'releaseAll');
    const first = viewer.switchScreen(2);
    await Promise.resolve();
    const skipped = viewer.switchScreen(3);
    const last = expect(viewer.switchScreen(4)).rejects.toThrow('refused');
    expect(viewer.acceptingInput).toBe(false);
    expect(release).toHaveBeenCalled();
    finish();
    await Promise.all([first, skipped, last]);
    expect(capture.mock.calls.map(([id]) => id)).toEqual([2, 4, 1]);
    expect(screens.mock.calls.map(([value]) => value.current)).toEqual([1, 1]);
    expect(viewer.acceptingInput).toBe(true);
  });
});

describe('media and text interactions', () => {
  test('a picture press only unmutes for the primary mouse button', async () => {
    const sound = new ViewerSound(vi.fn());
    const media = { muted: true, play: vi.fn().mockResolvedValue(undefined) };
    sound.pictureDown(media, { pointerType: 'mouse', button: 2, pointerId: 1 }, true);
    sound.pictureEnd(1, media);
    expect(media.play).not.toHaveBeenCalled();
    sound.pictureDown(media, { pointerType: 'mouse', button: 0, pointerId: 1 }, true);
    await Promise.resolve();
    expect(media.play).toHaveBeenCalledTimes(1);
    expect(sound.state).toBe('playing');
  });

  test.each(['touch', 'pen'])('%s presses can unmute despite cancelled default behavior', async (pointerType) => {
    const sound = new ViewerSound(vi.fn());
    const media = { muted: true, play: vi.fn().mockResolvedValue(undefined) };
    const pointer = { pointerType, button: 0, pointerId: 2, defaultPrevented: true };
    sound.pictureDown(media, pointer, true);
    await Promise.resolve();
    expect(media.play).toHaveBeenCalledTimes(1);
    expect(sound.state).toBe('playing');
  });

  test.each(['touch', 'pen'])('%s can wait for activation on the matching pointerup', async (pointerType) => {
    const sound = new ViewerSound(vi.fn());
    const media = { muted: true, play: vi.fn().mockResolvedValue(undefined) };
    const pointer = { pointerType, button: 0, pointerId: 2 };
    sound.pictureDown(media, pointer, false);
    sound.pictureEnd(3, media);
    expect(media.play).not.toHaveBeenCalled();
    sound.pictureEnd(2);
    sound.pictureEnd(2, media);
    expect(media.play).not.toHaveBeenCalled();
    sound.pictureDown(media, pointer, false);
    sound.pictureEnd(2, media);
    await Promise.resolve();
    expect(media.play).toHaveBeenCalledTimes(1);
    expect(sound.state).toBe('playing');
  });

  test('a rejected automatic unmute is attempted only once, with manual retry still available', async () => {
    const sound = new ViewerSound(vi.fn());
    const media = {
      muted: true,
      play: vi.fn().mockRejectedValueOnce(new Error('blocked')).mockResolvedValue(undefined),
    };
    await sound.unmute(media, true);
    expect(media.muted).toBe(true);
    expect(sound.state).toBe('blocked');
    await sound.unmute(media, true);
    expect(media.play).toHaveBeenCalledTimes(1);
    await sound.unmute(media, false);
    expect(sound.state).toBe('playing');
  });

  test('explicit mute wins against a pending play promise and later picture clicks', async () => {
    const sound = new ViewerSound(vi.fn());
    let finish = () => {};
    const media = {
      muted: true,
      play: vi.fn(
        () =>
          new Promise<void>((resolve) => {
            finish = resolve;
          }),
      ),
    };
    const first = sound.unmute(media, true);
    sound.mute(media);
    finish();
    await first;
    await sound.unmute(media, true);
    expect(media.play).toHaveBeenCalledTimes(1);
    expect(media.muted).toBe(true);
    expect(sound.state).toBe('muted');
  });

  test('the frame callback fallback skips unchanged playback time', () => {
    const element = Object.assign(new EventTarget(), { currentTime: 1, readyState: 2, videoWidth: 1920 });
    const presented = vi.fn();
    waitForVideoFrame(element as unknown as HTMLVideoElement, presented);
    element.dispatchEvent(new Event('playing'));
    expect(presented).not.toHaveBeenCalled();
    element.currentTime += 0.1;
    element.dispatchEvent(new Event('timeupdate'));
    element.dispatchEvent(new Event('timeupdate'));
    expect(presented).toHaveBeenCalledTimes(1);
  });

  test('failed or superseded clipboard offers cannot be used for the explicit paste step', () => {
    const push = vi.fn().mockReturnValueOnce(false).mockReturnValue(true);
    const io = { push, request: vi.fn(), reply: vi.fn(), replyError: vi.fn(), bulk: vi.fn() } satisfies PeerIo;
    const clipboard = new ClipboardSync(io, {});
    expect(clipboard.offer('text', true)).toBeUndefined();
    const first = clipboard.offer('text', true)!;
    expect(clipboard.isCurrentOffer(first)).toBe(true);
    const second = clipboard.offer('text', true)!;
    expect(clipboard.isCurrentOffer(first)).toBe(false);
    expect(clipboard.isCurrentOffer(second)).toBe(true);
    expect(clipboard.offer('a'.repeat(8 * 1024 * 1024), true)).toBeUndefined();
    expect(push).toHaveBeenCalledTimes(3);
  });
});

describe('viewer toolbar', () => {
  const waiting: ViewerState[] = ['connecting', 'negotiating', 'waiting_media', 'reconnecting', 'ended'];

  test.each(waiting)('the back button stays visible while %s, even after auto-hide elapsed', (state: ViewerState) => {
    expect(viewerToolbarMode(state === 'playing', true, false, false)).toBe('pinned');
  });

  test('only playing can start or complete auto-hide and interactions pin the toolbar', () => {
    expect(viewerToolbarMode(true, true, true, false)).toBe('auto');
    expect(viewerToolbarMode(true, true, false, false)).toBe('hidden');
    expect(viewerToolbarMode(true, true, false, true)).toBe('pinned');
    expect(viewerToolbarMode(true, false, false, false)).toBe('pinned');
  });
});
