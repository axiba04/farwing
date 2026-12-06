import SwiftUI
import WebRTC
import MetalKit
import FarwingSessionCore

/// Latest-frame handoff bounds the main-queue backlog without copying pixel buffers.
private final class MetalFrameBridge: NSObject, RTCVideoRenderer, @unchecked Sendable {
    private let lock = NSLock()
    private var latest: RTCVideoFrame?
    private var scheduled = false
    private var paused = false
    private var closed = false
    private let deliver: @MainActor (RTCVideoFrame) -> Void
    init(deliver: @escaping @MainActor (RTCVideoFrame) -> Void) { self.deliver = deliver }
    func setSize(_ size: CGSize) {}
    func setPaused(_ value: Bool) {
        lock.lock(); paused = value; if value { latest = nil }; lock.unlock()
    }
    func renderFrame(_ frame: RTCVideoFrame?) {
        guard let frame else { return }
        lock.lock(); guard !closed && !paused else { lock.unlock(); return }; latest = frame
        let enqueue = !scheduled; scheduled = true; lock.unlock()
        if enqueue { DispatchQueue.main.async { [weak self] in self?.consume() } }
    }
    @MainActor private func consume() {
        lock.lock(); let frame = (closed || paused) ? nil : latest; latest = nil; scheduled = false; lock.unlock()
        if let frame { deliver(frame) }
    }
    func close() { lock.lock(); closed = true; latest = nil; lock.unlock() }
}

/// Counts distinct frames when MTKView's drawable reports presentation, not decoder delivery.
/// This is render telemetry, not an optical presentation timestamp. If the SDK changes its
/// public subview/delegate composition, report nil instead of manufacturing a render count.
@MainActor private final class MetalDrawObserver: NSObject, MTKViewDelegate {
    weak var original: (any MTKViewDelegate)?
    var submitted: Int64 = 0
    var lastDrawn: Int64 = 0
    var count: Int64 = 0
    var lastReport: TimeInterval = 0
    var report: (Int64) -> Void = { _ in }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { original?.mtkView(view, drawableSizeWillChange: size) }
    func draw(in view: MTKView) {
        guard let original else { return }
        let fresh = submitted != lastDrawn
        let drawable = fresh && view.window != nil && !view.isHidden ? view.currentDrawable : nil
        if let drawable {
            let sequence = submitted
            drawable.addPresentedHandler { [weak self] _ in
                Task { @MainActor [weak self] in self?.presented(sequence) }
            }
        }
        original.draw(in: view)
    }
    private func presented(_ sequence: Int64) {
        guard sequence > lastDrawn else { return }
        lastDrawn = sequence; count += 1
        let now = ProcessInfo.processInfo.systemUptime
        if count == 1 || now - lastReport >= 0.5 { lastReport = now; report(count) }
    }
}

@MainActor struct MetalVideoStage: UIViewRepresentable {
    let track: RTCVideoTrack?
    let screenId: Int32
    let viewport: VideoViewport?
    let fill: Bool
    var paused = false
    let rendered: (Int64?) -> Void
    let onVideoSize: (Int, Int) -> Void
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UIView {
        let root = UIView(); root.backgroundColor = .black; root.clipsToBounds = true; root.isUserInteractionEnabled = false
        let video = RTCMTLVideoView(frame: .zero); video.isUserInteractionEnabled = false; root.addSubview(video); context.coordinator.view = video
        return root
    }
    func updateUIView(_ root: UIView, context: Context) {
        let coordinator = context.coordinator; coordinator.report = rendered; coordinator.onVideoSize = onVideoSize
        coordinator.bind(track, screen: screenId)
        coordinator.setPaused(paused)
        coordinator.view?.videoContentMode = fill ? .scaleAspectFill : .scaleAspectFit
        if let box = viewport { coordinator.view?.frame = CGRect(x: box.left, y: box.top, width: box.width, height: box.height) }
        else { coordinator.view?.frame = root.bounds }
        coordinator.installObserver()
    }
    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) { coordinator.bind(nil, screen: -1) }
    @MainActor final class Coordinator {
        weak var view: RTCMTLVideoView?
        private var track: RTCVideoTrack?
        private var screen: Int32 = -1
        private var bridge: MetalFrameBridge?
        private var drawObserver: MetalDrawObserver?
        private weak var metal: MTKView?
        private var revision = 0
        private var paused = false
        private var lastSize = CGSize.zero
        private var lastTimestamp: Int64?
        var report: (Int64?) -> Void = { _ in }
        var onVideoSize: (Int, Int) -> Void = { _, _ in }
        func bind(_ value: RTCVideoTrack?, screen: Int32) {
            guard track?.trackId != value?.trackId || self.screen != screen else { return }
            revision += 1
            if let bridge { track?.remove(bridge); bridge.close() }
            if let metal, let drawObserver, metal.delegate === drawObserver { metal.delegate = drawObserver.original }
            drawObserver = nil; self.metal = nil; track = value; self.screen = screen; lastSize = .zero; lastTimestamp = nil
            let generation = revision
            DispatchQueue.main.async { [weak self] in guard let self, self.revision == generation else { return }; self.report(nil); self.onVideoSize(0, 0) }
            guard let value else { bridge = nil; return }
            let renderer = MetalFrameBridge { [weak self] frame in
                guard let self, self.revision == generation, let view = self.view else { return }
                let size = CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
                if size != self.lastSize { self.lastSize = size; view.setSize(size); self.onVideoSize(Int(frame.width), Int(frame.height)) }
                view.renderFrame(frame); self.installObserver()
                if self.lastTimestamp != frame.timeStampNs { self.lastTimestamp = frame.timeStampNs; self.drawObserver?.submitted += 1 }
            }
            bridge = renderer; renderer.setPaused(paused); value.add(renderer)
        }
        func setPaused(_ value: Bool) { paused = value; bridge?.setPaused(value) }
        func installObserver() {
            guard let view else { return }
            func find(_ view: UIView) -> MTKView? { if let view = view as? MTKView { return view }; for child in view.subviews { if let match = find(child) { return match } }; return nil }
            guard let surface = find(view), let delegate = surface.delegate else { return }
            surface.preferredFramesPerSecond = UIScreen.main.maximumFramesPerSecond
            if let drawObserver, delegate === drawObserver { return }
            let observer = MetalDrawObserver(); observer.original = delegate
            let generation = revision
            observer.report = { [weak self] count in guard let self, self.revision == generation else { return }; self.report(count) }
            metal = surface; drawObserver = observer; surface.delegate = observer
        }
    }
}

@MainActor struct ParticipantPointersView: View {
    @ObservedObject var model: SessionViewModel
    var body: some View {
        Canvas { context, _ in
            guard let box = model.viewport, let participants = model.session.peer.participants, participants.participants.count > 1 else { return }
            for pointer in model.session.peer.pointers where pointer.visible && pointer.screenId == box.screenId {
                guard let person = participants.participants.first(where: { $0.id == pointer.id }), !person.you else { continue }
                let point = box.project(x: Double(pointer.x), y: Double(pointer.y)), color = SessionStyle.color(person.color | 0xff000000)
                let rect = CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: rect), with: .color(color))
                context.draw(Text(person.nickname.isEmpty ? person.deviceName : person.nickname).font(.system(size: 10)).foregroundColor(color), at: CGPoint(x: point.x + 8, y: point.y), anchor: .leading)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
