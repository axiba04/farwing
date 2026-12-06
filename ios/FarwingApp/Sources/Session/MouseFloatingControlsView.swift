import SwiftUI
import UIKit
import FarwingProtocol
import FarwingSessionCore

enum MouseDiscZone: Equatable { case none, left, right, scroll, handle, palm, close }

struct MouseDiscGeometry: Equatable {
    let width: CGFloat
    let height: CGFloat
    let stroke: CGFloat
    let bodyRect: CGRect
    let midY: CGFloat
    let scrollRect: CGRect
    let handleRect: CGRect

    init(width: CGFloat, height: CGFloat, stroke: CGFloat = 2) {
        self.width = width
        self.height = height
        self.stroke = stroke
        let top = width * 0.14
        let body = CGRect(x: stroke, y: top, width: max(0, width - stroke * 2), height: max(0, height - top - stroke))
        bodyRect = body
        let mid = body.minY + body.height * 0.54
        midY = mid
        let cx = width / 2
        let scrollTop = body.minY + body.height * 0.10
        scrollRect = CGRect(x: cx - width * 0.11, y: scrollTop, width: width * 0.22, height: body.height * 0.28)
        handleRect = CGRect(x: cx - width * 0.12, y: mid - width * 0.12, width: width * 0.24, height: width * 0.24)
    }

    static func isCloseHit(x: CGFloat, y: CGFloat, width: CGFloat) -> Bool {
        hypot(x - width * 0.84, y - width * 0.16) <= width * 0.16
    }

    func hitZone(x: CGFloat, y: CGFloat, hitPad: CGFloat = 4) -> MouseDiscZone {
        if Self.isCloseHit(x: x, y: y, width: width) { return .close }
        if x > width * 0.65 && y < width * 0.34 { return .none }
        guard bodyRect.contains(CGPoint(x: x, y: y)) else { return .none }
        if scrollRect.insetBy(dx: -hitPad, dy: -hitPad).contains(CGPoint(x: x, y: y)) { return .scroll }
        if handleRect.insetBy(dx: -hitPad, dy: -hitPad).contains(CGPoint(x: x, y: y)) { return .handle }
        if y < midY { return x < width / 2 ? .left : .right }
        return .palm
    }
}

func scrollIndicatorStrength(direction: Int, elapsedMs: Double, durationMs: Double = 220) -> CGFloat {
    guard direction != 0, durationMs > 0, elapsedMs >= 0, elapsedMs < durationMs else { return 0 }
    let remaining = 1 - elapsedMs / durationMs
    let eased = CGFloat(remaining * remaining)
    return direction > 0 ? eased : -eased
}

private func unevenRoundedRectPath(in rect: CGRect, topRadius: CGFloat, bottomRadius: CGFloat) -> Path {
    let tr = min(topRadius, rect.width / 2, rect.height / 2)
    let br = min(bottomRadius, rect.width / 2, rect.height / 2)
    var path = Path()
    path.move(to: CGPoint(x: rect.minX + tr, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX - tr, y: rect.minY))
    path.addArc(center: CGPoint(x: rect.maxX - tr, y: rect.minY + tr), radius: tr, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - br))
    path.addArc(center: CGPoint(x: rect.maxX - br, y: rect.maxY - br), radius: br, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
    path.addLine(to: CGPoint(x: rect.minX + br, y: rect.maxY))
    path.addArc(center: CGPoint(x: rect.minX + br, y: rect.maxY - br), radius: br, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + tr))
    path.addArc(center: CGPoint(x: rect.minX + tr, y: rect.minY + tr), radius: tr, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
    path.closeSubpath()
    return path
}

private func trianglePath(cx: CGFloat, tipY: CGFloat, halfW: CGFloat, dy: CGFloat) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: cx, y: tipY + dy))
    path.addLine(to: CGPoint(x: cx - halfW, y: tipY - dy * 0.3))
    path.addLine(to: CGPoint(x: cx + halfW, y: tipY - dy * 0.3))
    path.closeSubpath()
    return path
}

@MainActor struct MouseFloatingControlsView: View {
    @ObservedObject var model: SessionViewModel
    let size: CGSize
    var reservedInsets: EdgeInsets = EdgeInsets()
    @State private var expanded = false
    @State private var barOffset = CGSize.zero
    @State private var barDrag = CGSize.zero
    @State private var wheelOffset = CGSize.zero
    @State private var wheelDrag = CGSize.zero

    private var layout: MouseControlsLayout {
        resolveMouseControlsLayout(
            mode: model.preferences.mode(),
            mouseButtons: model.preferences.mouseButtons,
            virtualMouse: model.preferences.virtualMouse,
            keyboard: model.panel == .keyboard,
            drawer: model.panel == .controls,
            files: model.panel == .files,
            annotations: model.panel == .annotations
        )
    }

    private var barSize: CGSize { CGSize(width: 54 + 6 + 22 + 6 + 54, height: 54) }
    private var barBase: CGPoint { CGPoint(x: size.width / 2, y: max(33, size.height - reservedInsets.bottom - 41)) }
    private var barCenter: CGPoint { clampedCenter(base: barBase, offset: CGSize(width: barOffset.width + barDrag.width, height: barOffset.height + barDrag.height), extent: barSize) }

    private var wheelExtent: CGSize { expanded ? CGSize(width: 118, height: 150) : CGSize(width: 44 + 6 + 30, height: 54) }
    private var wheelBase: CGPoint { CGPoint(x: max(wheelExtent.width / 2 + 6, size.width - reservedInsets.trailing - wheelExtent.width / 2 - 10), y: size.height / 2) }
    private var wheelCenter: CGPoint { clampedCenter(base: wheelBase, offset: CGSize(width: wheelOffset.width + wheelDrag.width, height: wheelOffset.height + wheelDrag.height), extent: wheelExtent) }

    var body: some View {
        ZStack {
            if layout == .pointerBarAndWheel {
                HStack(spacing: 3) {
                    VectorMouseButton(model: model, button: RemoteInputEngine.left, diameter: 54, label: "鼠标左键")
                    ButtonBarHandle(onChanged: { barDrag = $0 }, onEnded: { translation in
                        let finalCenter = clampedCenter(base: barBase, offset: CGSize(width: barOffset.width + translation.width, height: barOffset.height + translation.height), extent: barSize)
                        barOffset = CGSize(width: finalCenter.x - barBase.x, height: finalCenter.y - barBase.y)
                        barDrag = .zero
                    })
                    VectorMouseButton(model: model, button: RemoteInputEngine.right, diameter: 54, label: "鼠标右键")
                }
                .position(barCenter)
            }
            if layout != .none {
                Group {
                    if expanded {
                        ExpandedMouseDiscView(
                            model: model,
                            origin: CGPoint(x: wheelCenter.x - wheelExtent.width / 2, y: wheelCenter.y - wheelExtent.height / 2),
                            onCollapse: { expanded = false },
                            onDismiss: {
                                model.updatePreferences {
                                    if layout == .touchVirtualDisc { $0.virtualMouse = false } else { $0.mouseButtons = false }
                                }
                            },
                            onDragChanged: { wheelDrag = $0 },
                            onDragEnded: { translation in
                                let finalCenter = clampedCenter(base: wheelBase, offset: CGSize(width: wheelOffset.width + translation.width, height: wheelOffset.height + translation.height), extent: wheelExtent)
                                wheelOffset = CGSize(width: finalCenter.x - wheelBase.x, height: finalCenter.y - wheelBase.y)
                                wheelDrag = .zero
                            }
                        )
                    } else {
                        HStack(spacing: 6) {
                            VectorMouseButton(model: model, button: RemoteInputEngine.middle, diameter: 44, label: "鼠标中键")
                            CollapsedRollerView(model: model, onExpand: { expanded = true })
                        }
                    }
                }
                .position(wheelCenter)
            }
        }
        .coordinateSpace(name: "mouseOverlayStage")
        .onAppear { expanded = layout == .touchVirtualDisc }
        .onChange(of: layout) { value in
            releaseAll()
            expanded = value == .touchVirtualDisc
        }
        .onDisappear { releaseAll() }
    }

    private func clampedCenter(base: CGPoint, offset: CGSize, extent: CGSize) -> CGPoint {
        let margin: CGFloat = 6
        let minX = extent.width / 2 + margin
        let maxX = max(minX, size.width - reservedInsets.trailing - extent.width / 2 - margin)
        let minY = extent.height / 2 + margin
        let maxY = max(minY, size.height - reservedInsets.bottom - extent.height / 2 - margin)
        return CGPoint(
            x: min(max(base.x + offset.width, minX), maxX),
            y: min(max(base.y + offset.height, minY), maxY)
        )
    }

    private func releaseAll() {
        model.inputQueue.send { input in
            try await input.floatingLeft(phase: .cancel)
            try await input.mouse(owner: "floating-mouse", button: RemoteInputEngine.right, down: false)
            try await input.mouse(owner: "floating-mouse", button: RemoteInputEngine.middle, down: false)
        }
    }
}

@MainActor private struct VectorMouseButton: View {
    @ObservedObject var model: SessionViewModel
    let button: UInt32
    let diameter: CGFloat
    let label: String
    @State private var pressed = false
    @State private var lastTranslation = CGSize.zero

    var body: some View {
        Canvas { context, canvasSize in
            let unit = min(canvasSize.width, canvasSize.height) / 50
            context.translateBy(x: canvasSize.width / 2, y: canvasSize.height / 2)
            context.scaleBy(x: unit, y: unit)

            let circle = Path(ellipseIn: CGRect(x: -24, y: -24, width: 48, height: 48))
            context.fill(circle, with: .color(pressed ? SessionStyle.blue : SessionStyle.color(0x8F4C5561)))

            let bodyRect = CGRect(x: -11, y: -15, width: 22, height: 30)
            let outline = Path(roundedRect: bodyRect, cornerRadius: 8)
            context.fill(outline, with: .color(SessionStyle.color(0xFFDCE2EA)))

            let highlight = pressed ? SessionStyle.color(0xFF80B1FF) : SessionStyle.blue
            context.drawLayer { layer in
                layer.clip(to: outline)
                switch button {
                case RemoteInputEngine.left:
                    layer.fill(Path(CGRect(x: bodyRect.minX, y: bodyRect.minY, width: 11, height: 13)), with: .color(highlight))
                case RemoteInputEngine.right:
                    layer.fill(Path(CGRect(x: 0, y: bodyRect.minY, width: 11, height: 13)), with: .color(highlight))
                default:
                    layer.fill(Path(roundedRect: CGRect(x: -1.8, y: -13, width: 3.6, height: 9), cornerRadius: 1.8), with: .color(highlight))
                }
            }

            let strokeColor = SessionStyle.color(0xFF2E3845)
            context.stroke(outline, with: .color(strokeColor), lineWidth: 1.6)
            if button != RemoteInputEngine.middle {
                var lines = Path()
                lines.move(to: CGPoint(x: bodyRect.minX, y: -2))
                lines.addLine(to: CGPoint(x: bodyRect.maxX, y: -2))
                lines.move(to: CGPoint(x: 0, y: bodyRect.minY))
                lines.addLine(to: CGPoint(x: 0, y: -2))
                context.stroke(lines, with: .color(strokeColor), lineWidth: 1.6)
            }
        }
        .frame(width: diameter, height: diameter)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("mouseOverlayStage"))
                .onChanged { value in
                    let box = model.viewport
                    if !pressed {
                        pressed = true
                        lastTranslation = value.translation
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        if button == RemoteInputEngine.left {
                            model.inputQueue.send { try await $0.floatingLeft(phase: .down, viewport: box) }
                        } else {
                            let key = button
                            model.inputQueue.send { try await $0.mouse(owner: "floating-mouse", button: key, down: true, viewport: box) }
                        }
                    } else if button == RemoteInputEngine.left {
                        let dx = value.translation.width - lastTranslation.width
                        let dy = value.translation.height - lastTranslation.height
                        lastTranslation = value.translation
                        let sensitivity = model.preferences.mouseSensitivity
                        let scale = model.pointerScale
                        model.inputQueue.send { try await $0.floatingLeft(phase: .move, dx: dx, dy: dy, scale: scale, viewport: box, sensitivity: sensitivity) }
                    }
                }
                .onEnded { _ in release() }
        )
        .onDisappear { release() }
        .accessibilityLabel(label)
    }

    private func release() {
        guard pressed else { return }
        pressed = false
        lastTranslation = .zero
        if button == RemoteInputEngine.left {
            model.inputQueue.send { try await $0.floatingLeft(phase: .up) }
        } else {
            let key = button
            model.inputQueue.send { try await $0.mouse(owner: "floating-mouse", button: key, down: false) }
        }
    }
}

@MainActor private struct ButtonBarHandle: View {
    let onChanged: (CGSize) -> Void
    let onEnded: (CGSize) -> Void
    @State private var moving = false

    var body: some View {
        Canvas { context, size in
            context.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 8), with: .color(SessionStyle.color(0xAF35404E)))
            let dot = SessionStyle.color(0xFFDCE2EA)
            for column in 0...1 {
                for row in 0...2 {
                    let cx = size.width * (0.35 + CGFloat(column) * 0.30)
                    let cy = size.height / 2 + CGFloat(row - 1) * 7
                    context.fill(Path(ellipseIn: CGRect(x: cx - 2, y: cy - 2, width: 4, height: 4)), with: .color(dot))
                }
            }
        }
        .frame(width: 22, height: 48)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("mouseOverlayStage"))
                .onChanged { value in
                    if !moving && hypot(value.translation.width, value.translation.height) > 6 { moving = true }
                    if moving { onChanged(value.translation) }
                }
                .onEnded { value in
                    if moving { onEnded(value.translation) }
                    moving = false
                }
        )
        .accessibilityLabel("拖动鼠标按键栏")
    }
}

@MainActor private struct CollapsedRollerView: View {
    @ObservedObject var model: SessionViewModel
    let onExpand: () -> Void
    @State private var moved = false
    @State private var priorY: CGFloat = 0
    @State private var started = false
    @State private var scrollDir = 0
    @State private var scrollAt: TimeInterval = 0

    private let step: CGFloat = 12
    private var animating: Bool { scrollDir != 0 && ProcessInfo.processInfo.systemUptime - scrollAt < 0.25 }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !animating)) { _ in
            Canvas { context, size in
                let strokeW: CGFloat = 1.5
                let rect = CGRect(x: strokeW, y: strokeW, width: size.width - strokeW * 2, height: size.height - strokeW * 2)
                let bodyPath = Path(roundedRect: rect, cornerRadius: 10)
                context.fill(bodyPath, with: .color(SessionStyle.color(0xE6E3EAF2)))

                let elapsedMs = (ProcessInfo.processInfo.systemUptime - scrollAt) * 1000
                let strength = scrollIndicatorStrength(direction: scrollDir, elapsedMs: elapsedMs)
                let activeMag = abs(strength)
                if activeMag > 0 {
                    context.drawLayer { layer in
                        layer.clip(to: bodyPath)
                        let glow = SessionStyle.blue.opacity(Double(activeMag) * 0.28)
                        let half = strength > 0
                            ? CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height / 2)
                            : CGRect(x: rect.minX, y: rect.midY, width: rect.width, height: rect.height / 2)
                        layer.fill(Path(half), with: .color(glow))
                    }
                }

                context.stroke(bodyPath, with: .color(SessionStyle.color(0xFF3A4452)), lineWidth: strokeW)

                let cx = size.width / 2
                let cy = size.height / 2
                let dotR = 3 + activeMag * 0.6
                let dotY = cy - strength * 4.5
                context.fill(Path(ellipseIn: CGRect(x: cx - dotR, y: dotY - dotR, width: dotR * 2, height: dotR * 2)), with: .color(SessionStyle.blue))

                for direction in [-1, 1] {
                    let dir = CGFloat(direction)
                    let activeArrow = (direction == -1 && strength > 0) || (direction == 1 && strength < 0)
                    let nudge = activeArrow ? dir * activeMag * 2.5 : 0
                    let scale = activeArrow ? 1 + activeMag * 0.22 : 1
                    let color = activeArrow ? SessionStyle.color(0xFF1A6BFF) : (activeMag > 0 ? SessionStyle.color(0xFF7A94B8) : SessionStyle.blue)
                    var path = Path()
                    path.move(to: CGPoint(x: cx, y: cy + dir * 15 + nudge))
                    path.addLine(to: CGPoint(x: cx - 5.5 * scale, y: cy + dir * 8.5 + nudge))
                    path.addLine(to: CGPoint(x: cx + 5.5 * scale, y: cy + dir * 8.5 + nudge))
                    path.closeSubpath()
                    context.fill(path, with: .color(color))
                }
            }
        }
        .frame(width: 30, height: 54)
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("mouseOverlayStage"))
                .onChanged { value in
                    if !started {
                        started = true
                        moved = false
                        priorY = value.location.y
                    }
                    if abs(value.translation.height) > 8 || abs(value.translation.width) > 8 { moved = true }
                    let ticks = Int((priorY - value.location.y) / step)
                    if ticks != 0 {
                        UISelectionFeedbackGenerator().selectionChanged()
                        priorY -= CGFloat(ticks) * step
                        moved = true
                        scrollDir = ticks > 0 ? 1 : -1
                        scrollAt = ProcessInfo.processInfo.systemUptime
                        let clamped = Int32(min(max(ticks, -10), 10) * 120)
                        model.inputQueue.send { try await $0.wheel(dx: 0, dy: clamped) }
                    }
                }
                .onEnded { _ in
                    let shouldExpand = started && !moved
                    started = false
                    moved = false
                    if shouldExpand {
                        UISelectionFeedbackGenerator().selectionChanged()
                        onExpand()
                    }
                }
        )
        .accessibilityLabel("上下拖动滚轮，轻点展开")
    }
}

@MainActor private struct ExpandedMouseDiscView: View {
    @ObservedObject var model: SessionViewModel
    let origin: CGPoint
    let onCollapse: () -> Void
    let onDismiss: () -> Void
    let onDragChanged: (CGSize) -> Void
    let onDragEnded: (CGSize) -> Void

    @State private var activeZone = MouseDiscZone.none
    @State private var moved = false
    @State private var priorY: CGFloat = 0
    @State private var lastTranslation = CGSize.zero
    @State private var scrollDir = 0
    @State private var scrollAt: TimeInterval = 0
    @State private var scrollPhase: CGFloat = 0

    private let discSize = CGSize(width: 118, height: 150)
    private let wheelStep: CGFloat = 12
    private var geometry: MouseDiscGeometry { MouseDiscGeometry(width: discSize.width, height: discSize.height, stroke: 2) }
    private var animating: Bool { scrollDir != 0 && ProcessInfo.processInfo.systemUptime - scrollAt < 0.25 }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !animating)) { _ in
            Canvas { context, size in
                let geom = geometry
                let w = size.width
                let h = size.height
                let cx = w / 2
                let midY = geom.midY
                let strokeColor = SessionStyle.color(0xFF7D8896)
                let strokeStyle = StrokeStyle(lineWidth: geom.stroke, lineCap: .round, lineJoin: .round)

                let topR = min(w * 0.38, h * 0.34)
                let botR = min(w * 0.24, h * 0.22)
                let bodyPath = unevenRoundedRectPath(in: geom.bodyRect, topRadius: topR, bottomRadius: botR)
                context.fill(bodyPath, with: .color(SessionStyle.color(0xF0DCE8FA)))

                context.drawLayer { layer in
                    layer.clip(to: bodyPath)
                    if activeZone == .left {
                        layer.fill(Path(CGRect(x: 0, y: 0, width: cx, height: midY)), with: .color(SessionStyle.color(0xFFBFD7FA)))
                    } else if activeZone == .right {
                        layer.fill(Path(CGRect(x: cx, y: 0, width: w - cx, height: midY)), with: .color(SessionStyle.color(0xFFBFD7FA)))
                    } else if activeZone == .palm {
                        layer.fill(Path(CGRect(x: 0, y: midY, width: w, height: h - midY)), with: .color(SessionStyle.color(0xFFC9DDFB)))
                    }
                    var dividers = Path()
                    dividers.move(to: CGPoint(x: cx, y: geom.bodyRect.minY))
                    dividers.addLine(to: CGPoint(x: cx, y: geom.handleRect.minY))
                    dividers.move(to: CGPoint(x: geom.bodyRect.minX, y: midY))
                    dividers.addLine(to: CGPoint(x: geom.handleRect.minX, y: midY))
                    dividers.move(to: CGPoint(x: geom.handleRect.maxX, y: midY))
                    dividers.addLine(to: CGPoint(x: geom.bodyRect.maxX, y: midY))
                    layer.stroke(dividers, with: .color(strokeColor), style: strokeStyle)
                }

                context.stroke(bodyPath, with: .color(strokeColor), style: strokeStyle)

                let elapsedMs = (ProcessInfo.processInfo.systemUptime - scrollAt) * 1000
                let strength = scrollIndicatorStrength(direction: scrollDir, elapsedMs: elapsedMs)
                let activeMag = abs(strength)
                let scrollR = geom.scrollRect.width * 0.36
                let scrollPath = Path(roundedRect: geom.scrollRect, cornerRadius: scrollR)
                context.fill(scrollPath, with: .color(activeZone == .scroll || activeMag > 0 ? SessionStyle.color(0xFFDAE9FE) : SessionStyle.color(0xFFEAF2FE)))

                if activeMag > 0 {
                    context.drawLayer { layer in
                        layer.clip(to: scrollPath)
                        let bandTop = geom.scrollRect.minY + geom.scrollRect.height * 0.34
                        let bandHeight = geom.scrollRect.height * 0.32
                        let halfNotch = geom.scrollRect.width * 0.26
                        let notchColor = SessionStyle.blue.opacity(Double(activeMag) * 0.6)
                        for i in 0...2 {
                            let raw = CGFloat(i) / 3 + scrollPhase
                            let frac = raw - floor(raw)
                            let y = bandTop + frac * bandHeight
                            var ridge = Path()
                            ridge.move(to: CGPoint(x: cx - halfNotch, y: y))
                            ridge.addLine(to: CGPoint(x: cx + halfNotch, y: y))
                            layer.stroke(ridge, with: .color(notchColor), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                        }
                    }
                }
                context.stroke(scrollPath, with: .color(strokeColor), style: strokeStyle)

                let arrowHalf = geom.scrollRect.width * 0.22
                let arrowH = geom.scrollRect.height * 0.14
                let upActive = strength > 0
                let downActive = strength < 0
                let upNudge = upActive ? -activeMag * 2 : 0
                let downNudge = downActive ? activeMag * 2 : 0
                context.fill(
                    trianglePath(cx: cx, tipY: geom.scrollRect.minY + geom.scrollRect.height * 0.28 + upNudge, halfW: arrowHalf * (upActive ? 1 + activeMag * 0.18 : 1), dy: -arrowH),
                    with: .color(upActive ? SessionStyle.blue : strokeColor)
                )
                context.fill(
                    trianglePath(cx: cx, tipY: geom.scrollRect.maxY - geom.scrollRect.height * 0.28 + downNudge, halfW: arrowHalf * (downActive ? 1 + activeMag * 0.18 : 1), dy: arrowH),
                    with: .color(downActive ? SessionStyle.blue : strokeColor)
                )

                let handleR = geom.handleRect.width * 0.28
                let handlePath = Path(roundedRect: geom.handleRect, cornerRadius: handleR)
                context.fill(handlePath, with: .color(activeZone == .handle ? SessionStyle.color(0xFFCBDFFB) : SessionStyle.color(0xFFEAF2FE)))
                context.stroke(handlePath, with: .color(strokeColor), style: strokeStyle)
                let barHalf = geom.handleRect.width * 0.24
                let barGap = geom.handleRect.height * 0.14
                var bars = Path()
                bars.move(to: CGPoint(x: cx - barHalf, y: midY - barGap))
                bars.addLine(to: CGPoint(x: cx + barHalf, y: midY - barGap))
                bars.move(to: CGPoint(x: cx - barHalf, y: midY + barGap))
                bars.addLine(to: CGPoint(x: cx + barHalf, y: midY + barGap))
                context.stroke(bars, with: .color(strokeColor), style: strokeStyle)

                let closeX = w * 0.84
                let closeY = w * 0.16
                let closeR = w * 0.14
                let closePath = Path(ellipseIn: CGRect(x: closeX - closeR, y: closeY - closeR, width: closeR * 2, height: closeR * 2))
                context.fill(closePath, with: .color(activeZone == .close ? SessionStyle.color(0xFFBFD7FA) : SessionStyle.color(0xFFEAF2FE)))
                context.stroke(closePath, with: .color(strokeColor), style: strokeStyle)
                let cross = closeR * 0.32
                var crossPath = Path()
                crossPath.move(to: CGPoint(x: closeX - cross, y: closeY - cross))
                crossPath.addLine(to: CGPoint(x: closeX + cross, y: closeY + cross))
                crossPath.move(to: CGPoint(x: closeX - cross, y: closeY + cross))
                crossPath.addLine(to: CGPoint(x: closeX + cross, y: closeY - cross))
                context.stroke(crossPath, with: .color(strokeColor), style: strokeStyle)
            }
        }
        .frame(width: discSize.width, height: discSize.height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("mouseOverlayStage"))
                .onChanged { value in
                    if activeZone == .none {
                        let localStart = CGPoint(x: value.startLocation.x - origin.x, y: value.startLocation.y - origin.y)
                        let zone = geometry.hitZone(x: localStart.x, y: localStart.y)
                        activeZone = zone
                        moved = false
                        priorY = value.location.y
                        lastTranslation = value.translation
                        if zone == .left || zone == .right { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                        let box = model.viewport
                        switch zone {
                        case .left:
                            model.inputQueue.send { try await $0.floatingLeft(phase: .down, viewport: box) }
                        case .right:
                            model.inputQueue.send { try await $0.mouse(owner: "floating-mouse", button: RemoteInputEngine.right, down: true, viewport: box) }
                        default: break
                        }
                        return
                    }
                    if hypot(value.translation.width, value.translation.height) > 8 { moved = true }
                    switch activeZone {
                    case .left:
                        let dx = value.translation.width - lastTranslation.width
                        let dy = value.translation.height - lastTranslation.height
                        lastTranslation = value.translation
                        let box = model.viewport
                        let sensitivity = model.preferences.mouseSensitivity
                        let scale = model.pointerScale
                        model.inputQueue.send { try await $0.floatingLeft(phase: .move, dx: dx, dy: dy, scale: scale, viewport: box, sensitivity: sensitivity) }
                    case .scroll:
                        let ticks = Int((priorY - value.location.y) / wheelStep)
                        if ticks != 0 {
                            UISelectionFeedbackGenerator().selectionChanged()
                            priorY -= CGFloat(ticks) * wheelStep
                            moved = true
                            scrollDir = ticks > 0 ? 1 : -1
                            scrollAt = ProcessInfo.processInfo.systemUptime
                            let nextPhase = scrollPhase - CGFloat(ticks) * 0.28
                            scrollPhase = nextPhase - floor(nextPhase)
                            let clamped = Int32(min(max(ticks, -10), 10) * 120)
                            model.inputQueue.send { try await $0.wheel(dx: 0, dy: clamped) }
                        }
                    case .handle, .palm:
                        if moved { onDragChanged(value.translation) }
                    default: break
                    }
                }
                .onEnded { value in
                    let zone = activeZone
                    let wasMoved = moved
                    activeZone = .none
                    moved = false
                    lastTranslation = .zero
                    switch zone {
                    case .left:
                        model.inputQueue.send { try await $0.floatingLeft(phase: .up) }
                    case .right:
                        model.inputQueue.send { try await $0.mouse(owner: "floating-mouse", button: RemoteInputEngine.right, down: false) }
                    case .handle:
                        if wasMoved { onDragEnded(value.translation) } else { UISelectionFeedbackGenerator().selectionChanged(); onCollapse() }
                    case .palm:
                        if wasMoved { onDragEnded(value.translation) } else {
                            let box = model.viewport
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            model.inputQueue.send { input in
                                try await input.mouse(owner: "floating-mouse", button: RemoteInputEngine.middle, down: true, viewport: box)
                                try await input.mouse(owner: "floating-mouse", button: RemoteInputEngine.middle, down: false)
                            }
                        }
                    case .close:
                        let localEnd = CGPoint(x: value.location.x - origin.x, y: value.location.y - origin.y)
                        if !wasMoved && geometry.hitZone(x: localEnd.x, y: localEnd.y) == .close {
                            UISelectionFeedbackGenerator().selectionChanged()
                            onDismiss()
                        }
                    default: break
                    }
                }
        )
        .onDisappear {
            if activeZone == .left { model.inputQueue.send { try await $0.floatingLeft(phase: .cancel) } }
            if activeZone == .right { model.inputQueue.send { try await $0.mouse(owner: "floating-mouse", button: RemoteInputEngine.right, down: false) } }
            activeZone = .none
        }
        .accessibilityLabel("展开鼠标盘：左上左键、右侧右键、中上滚轮、中央收起或拖动、右上角关闭")
    }
}
