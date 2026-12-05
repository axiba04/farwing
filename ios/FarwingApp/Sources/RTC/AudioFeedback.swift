import Foundation

struct AudioFeedback {
    private var last: TimeInterval = -.infinity
    mutating func accept(_ event: AudioRuntimeEvent, microphoneWanted: Bool, now: TimeInterval) -> String? {
        if event == .recordError && !microphoneWanted { return nil }
        guard event == .recordError || event == .playoutError, now - last >= 8 else { return nil }; last = now
        return event == .recordError ? "麦克风采集异常，已关闭远控麦克风" : "桌面音频输出异常，请检查本机播放设备"
    }
}
