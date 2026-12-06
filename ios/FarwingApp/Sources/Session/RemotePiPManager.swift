import SwiftUI
import UIKit
import AVKit
import AVFoundation
import CoreMedia
import CoreVideo
import WebRTC

private final class PiPSampleBufferView: UIView {
    override class var layerClass: AnyClass { AVSampleBufferDisplayLayer.self }
    var displayLayer: AVSampleBufferDisplayLayer { layer as! AVSampleBufferDisplayLayer }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        isUserInteractionEnabled = false
        displayLayer.videoGravity = .resizeAspect
        displayLayer.backgroundColor = UIColor.black.cgColor
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}

private final class PiPSampleBufferRenderer: NSObject, RTCVideoRenderer, @unchecked Sendable {
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "io.farwing.pip.samplebuffer", qos: .userInteractive)
    private weak var displayLayer: AVSampleBufferDisplayLayer?
    private let onFrameSize: @MainActor (CGSize) -> Void
    private var latest: RTCVideoFrame?
    private var scheduled = false
    private var closed = false
    private var pool: CVPixelBufferPool?
    private var poolWidth = 0
    private var poolHeight = 0
    private var lastSize = CGSize.zero
    private var lastRotation: RTCVideoRotation = ._0

    init(displayLayer: AVSampleBufferDisplayLayer, onFrameSize: @escaping @MainActor (CGSize) -> Void) {
        self.displayLayer = displayLayer
        self.onFrameSize = onFrameSize
        super.init()
    }

    func setSize(_ size: CGSize) {}

    func renderFrame(_ frame: RTCVideoFrame?) {
        guard let frame else { return }
        lock.lock()
        guard !closed else { lock.unlock(); return }
        latest = frame
        let enqueue = !scheduled
        scheduled = true
        lock.unlock()
        if enqueue {
            queue.async { [weak self] in self?.consume() }
        }
    }

    func close() {
        lock.lock()
        closed = true
        latest = nil
        lock.unlock()
        queue.async { [weak self] in
            self?.pool = nil
            self?.poolWidth = 0
            self?.poolHeight = 0
        }
    }

    private func consume() {
        lock.lock()
        let frame = closed ? nil : latest
        latest = nil
        scheduled = false
        lock.unlock()
        guard let frame, let displayLayer else { return }

        if displayLayer.status == .failed || displayLayer.requiresFlushToResumeDecoding {
            displayLayer.flush()
        }
        guard displayLayer.isReadyForMoreMediaData else { return }
        guard let pixelBuffer = extractPixelBuffer(from: frame) else { return }

        var formatDescription: CMVideoFormatDescription?
        let formatStatus = CMVideoFormatDescriptionCreateForImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescriptionOut: &formatDescription
        )
        guard formatStatus == noErr, let formatDescription else { return }

        var timing = CMSampleTimingInfo(
            duration: .invalid,
            presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()),
            decodeTimeStamp: .invalid
        )
        var sampleBuffer: CMSampleBuffer?
        let sampleStatus = CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescription: formatDescription,
            sampleTiming: &timing,
            sampleBufferOut: &sampleBuffer
        )
        guard sampleStatus == noErr, let sampleBuffer else { return }

        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: true),
           CFArrayGetCount(attachments) > 0 {
            let dict = unsafeBitCast(CFArrayGetValueAtIndex(attachments, 0), to: CFMutableDictionary.self)
            CFDictionarySetValue(
                dict,
                Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
                Unmanaged.passUnretained(kCFBooleanTrue).toOpaque()
            )
        }

        displayLayer.enqueue(sampleBuffer)

        let rotated = frame.rotation == ._90 || frame.rotation == ._270
        let size = CGSize(
            width: CGFloat(rotated ? frame.height : frame.width),
            height: CGFloat(rotated ? frame.width : frame.height)
        )
        let rotationChanged = frame.rotation != lastRotation
        let sizeChanged = size != lastSize && size.width > 0 && size.height > 0
        if rotationChanged || sizeChanged {
            lastRotation = frame.rotation
            if sizeChanged { lastSize = size }
            let rotation = frame.rotation
            let onFrameSize = onFrameSize
            Task { @MainActor [weak displayLayer] in
                if rotationChanged, let displayLayer {
                    let angle: CGFloat
                    switch rotation {
                    case ._90: angle = .pi / 2
                    case ._180: angle = .pi
                    case ._270: angle = -.pi / 2
                    default: angle = 0
                    }
                    displayLayer.setAffineTransform(angle == 0 ? .identity : CGAffineTransform(rotationAngle: angle))
                }
                if sizeChanged { onFrameSize(size) }
            }
        }
    }

    private func extractPixelBuffer(from frame: RTCVideoFrame) -> CVPixelBuffer? {
        if let cv = frame.buffer as? RTCCVPixelBuffer,
           !cv.requiresCropping(),
           CVPixelBufferGetIOSurface(cv.pixelBuffer) != nil {
            return cv.pixelBuffer
        }
        let i420 = frame.buffer.toI420()
        let width = Int(i420.width)
        let height = Int(i420.height)
        guard width > 0, height > 0 else { return nil }
        guard let output = dequeueNV12Buffer(width: width, height: height) else { return nil }
        CVPixelBufferLockBaseAddress(output, [])
        defer { CVPixelBufferUnlockBaseAddress(output, []) }
        guard let dstYBase = CVPixelBufferGetBaseAddressOfPlane(output, 0)?.assumingMemoryBound(to: UInt8.self),
              let dstUVBase = CVPixelBufferGetBaseAddressOfPlane(output, 1)?.assumingMemoryBound(to: UInt8.self) else {
            return nil
        }
        let dstStrideY = CVPixelBufferGetBytesPerRowOfPlane(output, 0)
        let dstStrideUV = CVPixelBufferGetBytesPerRowOfPlane(output, 1)
        let srcY = i420.dataY
        let srcU = i420.dataU
        let srcV = i420.dataV
        let srcStrideY = Int(i420.strideY)
        let srcStrideU = Int(i420.strideU)
        let srcStrideV = Int(i420.strideV)
        for row in 0..<height {
            memcpy(dstYBase.advanced(by: row * dstStrideY), srcY.advanced(by: row * srcStrideY), width)
        }
        let chromaWidth = Int(i420.chromaWidth)
        let chromaHeight = Int(i420.chromaHeight)
        for row in 0..<chromaHeight {
            let dstRow = dstUVBase.advanced(by: row * dstStrideUV)
            let uRow = srcU.advanced(by: row * srcStrideU)
            let vRow = srcV.advanced(by: row * srcStrideV)
            for col in 0..<chromaWidth {
                dstRow[col * 2] = uRow[col]
                dstRow[col * 2 + 1] = vRow[col]
            }
        }
        return output
    }

    private func dequeueNV12Buffer(width: Int, height: Int) -> CVPixelBuffer? {
        if pool == nil || poolWidth != width || poolHeight != height {
            pool = nil
            poolWidth = width
            poolHeight = height
            let attributes: [CFString: Any] = [
                kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
                kCVPixelBufferWidthKey: width,
                kCVPixelBufferHeightKey: height,
                kCVPixelBufferIOSurfacePropertiesKey: [:] as [CFString: Any]
            ]
            var created: CVPixelBufferPool?
            if CVPixelBufferPoolCreate(kCFAllocatorDefault, nil, attributes as CFDictionary, &created) == kCVReturnSuccess {
                pool = created
            }
        }
        guard let pool else { return nil }
        var pixelBuffer: CVPixelBuffer?
        let status = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pixelBuffer)
        return status == kCVReturnSuccess ? pixelBuffer : nil
    }
}

@MainActor final class RemotePiPManager: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    @Published private(set) var isActive = false
    let isSupported = AVPictureInPictureController.isPictureInPictureSupported()
    var onError: ((String) -> Void)?
    var onPrepareAudio: (() -> Void)?

    private weak var sourceView: UIView?
    private var callController: AVPictureInPictureVideoCallViewController?
    private var pipController: AVPictureInPictureController?
    private var sampleView: PiPSampleBufferView?
    private var track: RTCVideoTrack?
    private var renderer: PiPSampleBufferRenderer?
    private var renderedTrackId: String?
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
        updateAspectSize(aspectSize)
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
        onPrepareAudio?()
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
        sampleView = nil
        sourceView = nil
        track = nil
    }

    private func updateAspectSize(_ size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let scaledHeight = max(90, min(360, 320 * (size.height / size.width)))
        let target = CGSize(width: 320, height: scaledHeight)
        if callController?.preferredContentSize != target {
            callController?.preferredContentSize = target
        }
    }

    private func rebuildController() {
        guard isSupported, let sourceView else { return }
        let call = AVPictureInPictureVideoCallViewController()
        call.preferredContentSize = CGSize(width: 320, height: 180)
        call.view.backgroundColor = .black

        let video = PiPSampleBufferView(frame: call.view.bounds)
        video.translatesAutoresizingMaskIntoConstraints = false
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
        sampleView = video
        pipController = controller
    }

    private func rebindRenderer() {
        guard let track, let sampleView else {
            detachRenderer()
            return
        }
        if renderedTrackId == track.trackId && renderer != nil { return }
        detachRenderer()
        renderedTrackId = track.trackId
        sampleView.displayLayer.flush()
        let bridge = PiPSampleBufferRenderer(displayLayer: sampleView.displayLayer) { [weak self] size in
            self?.updateAspectSize(size)
        }
        renderer = bridge
        track.add(bridge)
    }

    private func detachRenderer() {
        if let renderer {
            track?.remove(renderer)
            renderer.close()
        }
        renderer = nil
        renderedTrackId = nil
        sampleView?.displayLayer.flushAndRemoveImage()
    }

    nonisolated func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.onPrepareAudio?()
            self.isActive = true
            self.rebindRenderer()
        }
    }

    nonisolated func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isActive = true
            self.rebindRenderer()
        }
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
