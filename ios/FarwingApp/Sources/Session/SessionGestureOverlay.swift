import SwiftUI
import UIKit
import FarwingProtocol
import FarwingSessionCore

@MainActor struct SessionGestureOverlay: UIViewRepresentable {
    @ObservedObject var model: SessionViewModel
    var reservedInsets: EdgeInsets = EdgeInsets()
    func makeUIView(context: Context) -> GestureSurface { GestureSurface(model: model) }
    func updateUIView(_ view: GestureSurface, context: Context) { view.reservedInsets = reservedInsets; view.update(model) }
    static func dismantleUIView(_ uiView: GestureSurface, coordinator: ()) { uiView.releaseAll() }
}

@MainActor final class GestureSurface: UIView, UIGestureRecognizerDelegate {
    var reservedInsets: EdgeInsets = EdgeInsets()
    private weak var model: SessionViewModel?
    private var points: [ObjectIdentifier: CGPoint] = [:]
    private var identifiers: [ObjectIdentifier: Int] = [:]
    private var nextId = 0
    private var sent = Set<ObjectIdentifier>()
    private var box: VideoViewport?
    private var mode = InputMode.directTouch
    private var dual = DualTouchIntent.pending
    private var localGesture = false
    private var threeFingers = false
    private var gestureCancelled = false
    private var threeOrigin = CGPoint.zero
    private var threeDelta = CGSize.zero
    private var first = CGPoint.zero
    private var pinchCenter = CGPoint.zero
    private var span: CGFloat = 1
    private var peak = 0
    private var longPress: Task<Void, Never>?
    private var hardwareButtons: [ObjectIdentifier: UInt32] = [:]
    private var activePencil: ObjectIdentifier?
    private var pencilViewport: VideoViewport?
    private var enabled = false
    private var capturingMouse = false
    private var heldKeys = Set<UInt32>()
    override var canBecomeFirstResponder: Bool { true }
    init(model: SessionViewModel) {
        self.model = model; super.init(frame: .zero)
        isMultipleTouchEnabled = true; backgroundColor = .clear; accessibilityLabel = "远端桌面输入区域"
        let hover = UIHoverGestureRecognizer(target: self, action: #selector(hovered(_:)))
        hover.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
        hover.delegate = self; addGestureRecognizer(hover)
        let pencilHover = UIHoverGestureRecognizer(target: self, action: #selector(pencilHovered(_:)))
        pencilHover.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
        pencilHover.delegate = self; addGestureRecognizer(pencilHover)
        let scroll = UIPanGestureRecognizer(target: self, action: #selector(scrolled(_:)))
        scroll.allowedScrollTypesMask = .all; scroll.allowedTouchTypes = []
        scroll.delegate = self; addGestureRecognizer(scroll)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    func update(_ value: SessionViewModel) {
        let changed = mode != value.preferences.mode() || (box != nil && box?.screenId != value.viewport?.screenId) || capturingMouse != value.peripherals.capturing
        if changed || enabled && !value.gesturesEnabled { releaseAll() }
        capturingMouse = value.peripherals.capturing
        model = value; enabled = value.gesturesEnabled; mode = value.preferences.mode()
        if enabled && value.panel != .keyboard && window != nil && !isFirstResponder { becomeFirstResponder() }
    }
    override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { releaseAll() } else if enabled { becomeFirstResponder() } }
    private var pointer: PointerGestures {
        PointerGestures(scale: model?.pointerScale ?? PointerScale(), touchSlop: 8, doubleTapSlop: 36, sensitivity: model?.preferences.mouseSensitivity ?? 100)
    }
    private func penSample(from contact: UITouch) -> Fpp.PenSample {
        let pressure: Float = contact.maximumPossibleForce > 0 ? Float(min(max(contact.force / contact.maximumPossibleForce, 0), 1)) : 0
        let tilt = max(0, (.pi / 2) - contact.altitudeAngle)
        let azimuth = contact.azimuthAngle(in: self)
        let deg = 180.0 / Double.pi
        let tiltX = Int32(min(max((Double(tilt) * cos(Double(azimuth)) * deg).rounded(), -90), 90))
        let tiltY = Int32(min(max((Double(tilt) * sin(Double(azimuth)) * deg).rounded(), -90), 90))
        return Fpp.PenSample(pressure: pressure, tiltX: tiltX, tiltY: tiltY)
    }
    private func showTouchRipple(at point: CGPoint) {
        let ripple = CAShapeLayer()
        let baseRadius: CGFloat = 10
        ripple.path = UIBezierPath(ovalIn: CGRect(x: -baseRadius, y: -baseRadius, width: baseRadius * 2, height: baseRadius * 2)).cgPath
        ripple.position = point
        ripple.fillColor = UIColor(red: 58/255, green: 123/255, blue: 252/255, alpha: 0.28).cgColor
        ripple.strokeColor = UIColor.white.withAlphaComponent(0.75).cgColor
        ripple.lineWidth = 1.5
        layer.addSublayer(ripple)

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.7
        scale.toValue = 2.1
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.9
        fade.toValue = 0.0
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = 0.24
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.fillMode = .forwards
        group.isRemovedOnCompletion = false
        CATransaction.begin()
        CATransaction.setCompletionBlock { ripple.removeFromSuperlayer() }
        ripple.add(group, forKey: "touchRipple")
        CATransaction.commit()
    }
    private func touch(_ key: ObjectIdentifier, phase: Fpp.TouchPhase, point: CGPoint, pressure: Float = 0) {
        guard let model, let box, let id = identifiers[key] else { return }
        let config = pointer
        model.inputQueue.send { input in try await input.touch(pointerId: id, phase: phase, viewport: box, x: point.x, y: point.y, pressure: pressure, pointer: config) }
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled, let model, let current = model.viewport else { return }
        model.interact(); if model.panel != .keyboard { becomeFirstResponder() }
        for contact in touches {
            let key = ObjectIdentifier(contact), point = contact.location(in: self)
            if contact.type == .indirectPointer {
                let button = event?.buttonMask.contains(.secondary) == true ? RemoteInputEngine.right : event?.buttonMask.contains(.primary) == false && !(event?.buttonMask.isEmpty ?? true) ? RemoteInputEngine.middle : RemoteInputEngine.left
                hardwareButtons[key] = button
                let captured = capturingMouse
                model.inputQueue.send { input in if !captured { try await input.absolute(viewport: current, x: point.x, y: point.y) }; try await input.mouse(owner: "hardware-pointer", button: button, down: true, viewport: current) }; continue
            }
            if contact.type == .pencil {
                guard current.containsPoint(x: point.x, y: point.y) else { continue }
                activePencil = key
                pencilViewport = current
                let sample = penSample(from: contact)
                let scale = model.pointerScale
                model.inputQueue.send { try await $0.pen(viewport: current, x: point.x, y: point.y, phase: .down, sample: sample, scale: scale) }
                continue
            }
            if points.isEmpty {
                guard mode != .directTouch || current.containsPoint(x: point.x, y: point.y) else { continue }
                box = current; first = point; peak = 0; dual = .pending; localGesture = false; threeFingers = false; gestureCancelled = false; threeDelta = .zero
            }
            guard points.count < 10 else { continue }
            identifiers[key] = nextId; nextId += 1; points[key] = point; peak = max(peak, points.count)
            if mode == .directTouch && points.count == 1 { showTouchRipple(at: point) }
            if points.count >= 3 { if !threeFingers { threeOrigin = threeCenter() }; cancelSent(); threeFingers = true; localGesture = true; longPress?.cancel(); continue }
            sent.insert(key); touch(key, phase: .down, point: point, pressure: Float(contact.force / max(contact.maximumPossibleForce, 1)))
            if points.count == 2 { longPress?.cancel(); let pair = twoPoints(); pinchCenter = pair.center; span = pair.span; dual = .pending }
            else if mode == .directTouch && !(model.preferences.tabletTouch && model.session.peer.features.contains(FppFeature.TOUCH)) { scheduleLongPress(key) }
        }
    }
    private func twoPoints() -> (center: CGPoint, span: CGFloat) {
        let pair = points.keys.sorted { (identifiers[$0] ?? 0) < (identifiers[$1] ?? 0) }.prefix(2).compactMap { points[$0] }
        guard pair.count == 2 else { return (pinchCenter, span) }
        return (CGPoint(x: (pair[0].x + pair[1].x)/2, y: (pair[0].y + pair[1].y)/2), max(1, hypot(pair[0].x - pair[1].x, pair[0].y - pair[1].y)))
    }
    private func threeCenter() -> CGPoint {
        let contacts = points.keys.sorted { (identifiers[$0] ?? 0) < (identifiers[$1] ?? 0) }.prefix(3).compactMap { points[$0] }
        guard !contacts.isEmpty else { return .zero }
        return CGPoint(x: contacts.reduce(0) { $0 + $1.x } / CGFloat(contacts.count), y: contacts.reduce(0) { $0 + $1.y } / CGFloat(contacts.count))
    }
    private func updateThreeDelta() {
        guard points.count >= 3 else { return }
        let center = threeCenter(); threeDelta = CGSize(width: center.x - threeOrigin.x, height: center.y - threeOrigin.y)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled, let model else { return }; let previous = points
        for contact in touches {
            let key = ObjectIdentifier(contact), point = contact.location(in: self)
            if hardwareButtons[key] != nil { if !capturingMouse, let box = model.viewport { model.inputQueue.send { try await $0.absolute(viewport: box, x: point.x, y: point.y) } }; continue }
            if contact.type == .pencil && activePencil == key {
                if let target = model.viewport ?? pencilViewport {
                    let sample = penSample(from: contact)
                    let scale = model.pointerScale
                    model.inputQueue.send { try await $0.pen(viewport: target, x: point.x, y: point.y, phase: .move, sample: sample, scale: scale) }
                }
                continue
            }
            if points[key] != nil { points[key] = point }
        }
        if let point = points.values.first, hypot(point.x - first.x, point.y - first.y) > 8 { longPress?.cancel() }
        if threeFingers { updateThreeDelta(); return }
        if points.count == 2 {
            let pair = twoPoints()
            if dual == .pending {
                dual = dualTouchIntent(spanChange: pair.span - span, movement: hypot(pair.center.x - pinchCenter.x, pair.center.y - pinchCenter.y), zoomed: zoomCapsuleVisible(model.transform.zoom), enabled: model.preferences.pinchToZoom)
                if dual == .pinch || dual == .pan { cancelSent(); localGesture = true }
            }
            switch dual {
            case .pinch: model.pinch(pair.span/span, from: pinchCenter, to: pair.center); pinchCenter = pair.center; span = pair.span; return
            case .pan: model.pan(pair.center.x - pinchCenter.x, pair.center.y - pinchCenter.y); pinchCenter = pair.center; return
            case .pending: return
            case .remote: break
            }
        }
        guard !localGesture, let box = model.viewport else { return }
        self.box = box
        if mode == .pointerMouse {
            if points.count == 1, let key = points.keys.first, let point = points[key], let before = previous[key], edgePan(key, from: before, to: point, viewport: box) { return }
            let positions = points.compactMap { key, point -> PointerContact? in identifiers[key].map { PointerContact(id: $0, x: point.x, y: point.y) } }, config = pointer
            model.inputQueue.send { try await $0.movePointerTouches(positions, pointer: config, viewport: box) }
        } else { for contact in touches { let key = ObjectIdentifier(contact); if sent.contains(key), let point = points[key] { touch(key, phase: .move, point: point, pressure: Float(contact.force/max(contact.maximumPossibleForce,1))) } } }
    }
    private func edgePan(_ key: ObjectIdentifier, from: CGPoint, to: CGPoint, viewport: VideoViewport) -> Bool {
        guard let model else { return false }
        let position = viewport.project(x: model.localPointer.x, y: model.localPointer.y), factor = Float(min(max(model.preferences.mouseSensitivity, 20), 200))/100
        let layout = resolveMouseControlsLayout(mode: model.preferences.mode(), mouseButtons: model.preferences.mouseButtons, virtualMouse: model.preferences.virtualMouse, keyboard: model.panel == .keyboard, drawer: model.panel == .controls, files: model.panel == .files, annotations: model.panel == .annotations)
        let insets = PointerFrameInsets(left: 0, top: 0, right: (layout != .none ? 90 : 0) + Float(reservedInsets.trailing), bottom: (layout == .pointerBarAndWheel ? 74 : 0) + Float(reservedInsets.bottom), keyboardHeight: Float(model.keyboardHeight), edgeMarginPx: 14)
        let step = computePointerEdgeStep(currentX: Float(position.x), currentY: Float(position.y), deltaX: Float(to.x - from.x)*factor, deltaY: Float(to.y - from.y)*factor, containerWidth: Float(bounds.width), containerHeight: Float(bounds.height), viewport: viewport, insets: insets)
        guard step.translateSurfaceX != 0 || step.translateSurfaceY != 0 else { return false }
        model.pan(CGFloat(step.translateSurfaceX), CGFloat(step.translateSurfaceY))
        guard let shifted = model.viewport, let normalized = try? shifted.normalize(x: Double(step.pointerX), y: Double(step.pointerY)) else { return false }
        let id = identifiers[key]
        model.inputQueue.send { try await $0.syncPointerEdge(pointerId: id, x: to.x, y: to.y, viewport: shifted, nx: normalized.x, ny: normalized.y) }; return true
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches, cancelled: false) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches, cancelled: true) }
    private func finish(_ touches: Set<UITouch>, cancelled: Bool) {
        longPress?.cancel()
        gestureCancelled = gestureCancelled || cancelled
        if threeFingers {
            for contact in touches where points[ObjectIdentifier(contact)] != nil { points[ObjectIdentifier(contact)] = contact.location(in: self) }
            updateThreeDelta()
        }
        for contact in touches {
            let key = ObjectIdentifier(contact)
            if let button = hardwareButtons.removeValue(forKey: key) { model?.inputQueue.send { try await $0.mouse(owner: "hardware-pointer", button: button, down: false) } }
            if activePencil == key {
                activePencil = nil
                let target = model?.viewport ?? pencilViewport
                pencilViewport = nil
                if let target {
                    let point = contact.location(in: self)
                    let sample = penSample(from: contact)
                    let scale = model?.pointerScale ?? PointerScale()
                    let phase: Fpp.PenPhase = cancelled ? .cancel : .up
                    model?.inputQueue.send { try await $0.pen(viewport: target, x: point.x, y: point.y, phase: phase, sample: sample, scale: scale) }
                }
                continue
            }
            if sent.remove(key) != nil { touch(key, phase: cancelled ? .cancel : .up, point: contact.location(in: self)) }
            points[key] = nil; identifiers[key] = nil
        }
        if points.isEmpty {
            if threeFingers { switch threeFingerAction(delta: threeDelta, cancelled: gestureCancelled) { case .keyboard: model?.setPanel(.keyboard); case .nextScreen: model?.switchScreen(1); case .previousScreen: model?.switchScreen(-1); case .none: break } }
            box = nil; localGesture = false; threeFingers = false; peak = 0
        }
    }
    private func scheduleLongPress(_ key: ObjectIdentifier) {
        longPress?.cancel(); longPress = Task { [weak self] in
            try? await sleepMilliseconds(550)
            guard !Task.isCancelled, let self, self.points.count == 1, let point = self.points[key], let box = self.box, let model = self.model else { return }
            self.cancelSent(); self.localGesture = true
            model.inputQueue.send { input in try await input.absolute(viewport: box, x: point.x, y: point.y); try await input.mouse(owner: "long-press", button: RemoteInputEngine.right, down: true, viewport: box); try await input.mouse(owner: "long-press", button: RemoteInputEngine.right, down: false) }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
    private func cancelSent() { for key in sent { if let point = points[key] { touch(key, phase: .cancel, point: point) } }; sent.removeAll() }
    func releaseAll() {
        longPress?.cancel(); cancelSent(); points.removeAll(); identifiers.removeAll(); box = nil
        for button in hardwareButtons.values { model?.inputQueue.send { try await $0.mouse(owner: "hardware-pointer", button: button, down: false) } }; hardwareButtons.removeAll()
        if activePencil != nil {
            activePencil = nil
            if let target = pencilViewport { model?.inputQueue.send { try await $0.pen(viewport: target, x: 0, y: 0, phase: .cancel) } }
            pencilViewport = nil
        }
        for key in heldKeys { model?.inputQueue.send { try await $0.physicalKey(physical: Int(key), usage: HidKeyMap.keyboard(Int(key)), down: false) } }; heldKeys.removeAll()
    }
    @objc private func hovered(_ recognizer: UIHoverGestureRecognizer) {
        guard enabled, let model, !model.peripherals.capturing, let viewport = model.viewport else { return }; let point = recognizer.location(in: self)
        if recognizer.state == .began || recognizer.state == .changed { model.inputQueue.send { try await $0.absolute(viewport: viewport, x: point.x, y: point.y) } }
    }
    @objc private func pencilHovered(_ recognizer: UIHoverGestureRecognizer) {
        guard enabled, let model, let viewport = model.viewport else { return }
        let point = recognizer.location(in: self)
        let scale = model.pointerScale
        switch recognizer.state {
        case .began, .changed:
            if viewport.containsPoint(x: point.x, y: point.y) {
                model.inputQueue.send { try await $0.pen(viewport: viewport, x: point.x, y: point.y, phase: .hover, scale: scale) }
            }
        case .ended, .cancelled:
            model.inputQueue.send { try await $0.pen(viewport: viewport, x: point.x, y: point.y, phase: .leave, scale: scale) }
        default: break
        }
    }
    @objc private func scrolled(_ recognizer: UIPanGestureRecognizer) {
        guard enabled, let model else { return }; let delta = recognizer.translation(in: self); recognizer.setTranslation(.zero, in: self)
        if recognizer.state == .changed { model.inputQueue.send { try await $0.wheel(dx: Int32(clamping: Int(delta.x * 3)), dy: Int32(clamping: Int(-delta.y * 3))) } }
    }
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard enabled, let model else { super.pressesBegan(presses, with: event); return }
        for press in presses { if let key = press.key { let usage = UInt32(key.keyCode.rawValue), repeated = heldKeys.contains(usage); heldKeys.insert(usage); model.inputQueue.send { try await $0.physicalKey(physical: Int(usage), usage: HidKeyMap.keyboard(Int(usage)), down: true, repeat: repeated) } } }
    }
    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) { releaseKeys(presses) }
    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) { releaseKeys(presses) }
    private func releaseKeys(_ presses: Set<UIPress>) { for press in presses { if let key = press.key { let usage = UInt32(key.keyCode.rawValue); heldKeys.remove(usage); model?.inputQueue.send { try await $0.physicalKey(physical: Int(usage), usage: HidKeyMap.keyboard(Int(usage)), down: false) } } } }
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { true }
}
