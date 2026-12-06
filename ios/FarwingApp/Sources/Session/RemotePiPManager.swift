import SwiftUI
import UIKit
import AVKit
import WebRTC

private final class PiPFrameBridge: NSObject, RTCVideoRenderer, @unchecked Sendable {
    private let lock = NSLock()
    private var latest: RTCVideoFrame?
    private var scheduled = false
    private var closed = false
    private let deliver: @MainActor (RTCVideoFrame) -> Void

    init(deliver: @escaping @MainActor (RTCVideoFrame) -> Void) { self.deliver = deliver }
    func setSize(_ size: CGSize) {}
    func renderFrame(_ frame: RTCVideoFrame?) {
        guard let frame else { return }
        lock.lock()
        guard !closed else { lock.unlock(); return }
        latest = frame
        let enqueue = !scheduled
        scheduled = true
        lock.unlock()
        if enqueue { DispatchQueue.main.async { [weak self] in self?.consume() } }
    }
    @MainActor private func consume() {
        lock.lock()
        let frame = closed ? nil : latest
        latest = nil
        scheduled = false
        lock.unlock()
        if let frame { deliver(frame) }
    }
    func close() {
        lock.lock()
        closed = true
        latest = nil
        lock.unlock()
    }
}

@MainActor final class RemotePiPManager: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    @Published private(set) var isActive = false
    let isSupported = AVPictureInPictureController.isPictureInPictureSupported()
    var onError: ((String) -> Void)?

    private weak var sourceView: UIView?
    private var callController: AVPictureInPictureVideoCallViewController?
    private var pipController: AVPictureInPictureController?
    private var videoView: RTCMTLVideoView?
    private var track: RTCVideoTrack?
    private var bridge: PiPFrameBridge?
    private var renderedTrackId: String?
    private var lastFrameSize = CGSize.zero
    private var canAutoStart = false

    func attachSourceView(_ view: UIView) {
        guard isSupported else { return }
        if sourceView === view, pipController != nil { return }
        sourceView = view
        rebuildController()
    }

    func update(track: RTCVideoTrack?, aspectSize: CGSize, allowAutoStart: Bool) {
        let trackChanged = self.track?.trackId != track?.trackId
        self.track = track
        canAutoStart = allowAutoStart && track != nil
        pipController?.canStartPictureInPictureAutomaticallyFromInline = canAutoStart
        if aspectSize.width > 0, aspectSize.height > 0 {
            let scaledHeight = max(90, min(360, 320 * (aspectSize.height / aspectSize.width)))
            callController?.preferredContentSize = CGSize(width: 320, height: scaledHeight)
        }
        if isActive && trackChanged {
            rebindRenderer()
        } else if track == nil && isActive {
            stop()
        }
    }

    func start() {
        guard isSupported else {
            onError?("当前设备不支持画中画小窗模式")
            return
        }
        guard track != nil else {
            onError?("等待画面就绪后可开启小窗模式")
            return
        }
        if pipController == nil { rebuildController() }
        guard let controller = pipController else {
            onError?("小窗初始化失败，请稍后重试")
            return
        }
        if controller.isPictureInPictureActive { return }
        rebindRenderer()
        controller.startPictureInPicture()
    }

    func stop() {
        if let controller = pipController, controller.isPictureInPictureActive {
            controller.stopPictureInPicture()
        }
        detachRenderer()
        isActive = false
    }

    func dispose() {
        stop()
        pipController?.delegate = nil
        pipController = nil
        callController = nil
        videoView = nil
        sourceView = nil
        track = nil
    }

    private func rebuildController() {
        guard isSupported, let sourceView else { return }
        let call = AVPictureInPictureVideoCallViewController()
        call.preferredContentSize = CGSize(width: 320, height: 180)
        call.view.backgroundColor = .black

        let video = RTCMTLVideoView(frame: call.view.bounds)
        video.translatesAutoresizingMaskIntoConstraints = false
        video.videoContentMode = .scaleAspectFit
        video.isUserInteractionEnabled = false
        call.view.addSubview(video)
        NSLayoutConstraint.activate([
            video.leadingAnchor.constraint(equalTo: call.view.leadingAnchor),
            video.trailingAnchor.constraint(equalTo: call.view.trailingAnchor),
            video.topAnchor.constraint(equalTo: call.view.topAnchor),
            video.bottomAnchor.constraint(equalTo: call.view.bottomAnchor)
        ])

        let contentSource = AVPictureInPictureController.ContentSource(
            activeVideoCallSourceView: sourceView,
            contentViewController: call
        )
        let controller = AVPictureInPictureController(contentSource: contentSource)
        controller.delegate = self
        controller.canStartPictureInPictureAutomaticallyFromInline = canAutoStart

        callController = call
        videoView = video
        pipController = controller
    }

    private func rebindRenderer() {
        guard let track, let videoView else {
            detachRenderer()
            return
        }
        if renderedTrackId == track.trackId && bridge != nil { return }
        detachRenderer()
        renderedTrackId = track.trackId
        lastFrameSize = .zero
        let renderer = PiPFrameBridge { [weak self, weak videoView] frame in
            guard let self, let videoView else { return }
            let size = CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
            if size != self.lastFrameSize, size.width > 0, size.height > 0 {
                self.lastFrameSize = size
                videoView.setSize(size)
            }
            videoView.renderFrame(frame)
        }
        bridge = renderer
        track.add(renderer)
    }

    private func detachRenderer() {
        if let bridge {
            track?.remove(bridge)
            bridge.close()
        }
        bridge = nil
        renderedTrackId = nil
        lastFrameSize = .zero
    }

    nonisolated func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isActive = true
            self.rebindRenderer()
        }
    }

    nonisolated func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor [weak self] in self?.isActive = true }
    }

    nonisolated func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isActive = false
            self.detachRenderer()
            self.onError?("小窗模式开启失败，请稍后重试")
        }
    }

    nonisolated func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isActive = false
            self.detachRenderer()
        }
    }

    nonisolated func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void) {
        completionHandler(true)
    }
}

@MainActor struct PiPSourceViewAnchor: UIViewRepresentable {
    let manager: RemotePiPManager
    func makeUIView(context: Context) -> AnchorView { AnchorView(manager: manager) }
    func updateUIView(_ uiView: AnchorView, context: Context) { uiView.attachIfReady() }

    final class AnchorView: UIView {
        private let manager: RemotePiPManager
        init(manager: RemotePiPManager) {
            self.manager = manager
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            backgroundColor = .clear
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            attachIfReady()
        }
        func attachIfReady() {
            guard window != nil else { return }
            manager.attachSourceView(self)
        }
    }
}
