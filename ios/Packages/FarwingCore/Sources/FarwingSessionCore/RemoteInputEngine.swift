import Foundation
import FarwingProtocol

public struct PointerScale: Equatable, Sendable {
    public var x: Double, y: Double
    public init(x: Double = 1, y: Double = 1) { self.x = x; self.y = y }
    public static func forViewport(_ viewport: VideoViewport, remoteWidth: Int, remoteHeight: Int, sensitivity: Int) -> Self {
        let factor = Double(min(max(sensitivity,20),200))/100
        return Self(x: (remoteWidth > 0 ? Double(remoteWidth)/viewport.width : 1)*factor, y: (remoteHeight > 0 ? Double(remoteHeight)/viewport.height : 1)*factor)
    }
}
public struct PointerGestures: Sendable {
    public var scale: PointerScale, touchSlop: Double, doubleTapSlop: Double, doubleTapTimeoutMs: Int64, sensitivity: Int, scrollSensitivity: Double, naturalScroll: Bool
    public init(scale: PointerScale = .init(), touchSlop: Double = 12, doubleTapSlop: Double = 48, doubleTapTimeoutMs: Int64 = 300, sensitivity: Int = 100, scrollSensitivity: Double = 3, naturalScroll: Bool = false) {
        self.scale = scale; self.touchSlop = touchSlop; self.doubleTapSlop = doubleTapSlop; self.doubleTapTimeoutMs = doubleTapTimeoutMs
        self.sensitivity = sensitivity; self.scrollSensitivity = scrollSensitivity; self.naturalScroll = naturalScroll
    }
}
public struct PointerContact: Sendable { public var id: Int, x: Double, y: Double
    public init(id: Int, x: Double, y: Double) { self.id = id; self.x = x; self.y = y }
}
public struct NormalizedPointer: Equatable, Sendable { public var x: Double, y: Double
    public init(x: Double = 0.5, y: Double = 0.5) { self.x = x; self.y = y }
}
public protocol RemoteInputSink: Sendable { func send(type: FrameType, body: Data) async throws }
public struct PeerRemoteInputSink: RemoteInputSink {
    private let peer: any PeerMessages
    public init(peer: any PeerMessages) { self.peer = peer }
    public func send(type: FrameType, body: Data) async throws {
        switch type {
        case .input: try await peer.send(type: type,message: Fpp.InputMessage.decode(body),channel: FppChannels.CONTROL)
        case .touch: try await peer.send(type: type,message: Fpp.Touch.decode(body),channel: FppChannels.CONTROL)
        case .pen: try await peer.send(type: type,message: Fpp.Pen.decode(body),channel: FppChannels.CONTROL)
        default: throw WireError.unsupported("input type")
        }
    }
}

/// Input decisions never suspend. Their wire batches are chained before yielding, preserving
/// button/move/up order across actor reentrancy, timers and concurrently delivered UI events.
public actor RemoteInputEngine {
    public static let left: UInt32 = 1, right: UInt32 = 2, middle: UInt32 = 16, back: UInt32 = 32, forward: UInt32 = 64
    public nonisolated let localPointer = EventStream<NormalizedPointer>(initial: .init())
    private struct Finger: Sendable { let startX: Double, startY: Double; var x: Double, y: Double
        init(_ x: Double,_ y: Double) { startX = x; startY = y; self.x = x; self.y = y }
    }
    private struct Residual: Sendable {
        var x = 0.0, y = 0.0
        mutating func delta(_ dx: Double,_ dy: Double) -> (Int32,Int32) {
            guard dx.isFinite, dy.isFinite else { return (0,0) }
            x = min(max(x+dx,Double(Int32.min)),Double(Int32.max)); y = min(max(y+dy,Double(Int32.min)),Double(Int32.max))
            let ix = Int32(x), iy = Int32(y); x -= Double(ix); y -= Double(iy); return (ix,iy)
        }
    }
    private let sink: any RemoteInputSink, nowMs: @Sendable () -> Int64
    private var mapper = HidKeyMapper(), keys: [UInt32:Set<String>] = [:], buttons: [UInt32:Set<String>] = [:], keyOrder: [UInt32] = []
    private var touches: [Int:Fpp.Contact] = [:], touchOrder: [Int] = [], fingers: [Int:Finger] = [:], fingerOrder: [Int] = []
    private var pointerX = 0.5, pointerY = 0.5, pointerScreen: Int32?, pointerViewport: VideoViewport?
    private var touchScreen: Int32 = 0, penScreen: Int32 = 0, penPhase = Fpp.PenPhase.cancel, penNative = false, primaryFinger: Int?
    private var mouseContacts: [Int:NormalizedPointer] = [:], mouseOrder: [Int] = [], mouseScrolling = false, mouseScrollResidual = Residual()
    private var mode = InputMode.directTouch, tabletTouch = true, active = false, features: Set<String> = []
    private var heartbeat: Task<Void,Never>?, dragTimer: Task<Void,Never>?, dragGeneration = 0
    private var began: Int64 = 0, moved = false, peak = 0, dragging = false, suppressTap = false
    private var lastTap: (x: Double,y: Double,at: Int64)?
    private var pointerMotion = Residual(), overlayMotion = Residual(), scrolling = Residual(), penMotion = Residual(), penPosition: NormalizedPointer?
    private var output: [FppFrame] = [], tail: Task<Void,Error>?
    public init(sink: any RemoteInputSink, nowMs: @escaping @Sendable () -> Int64 = { Int64(ProcessInfo.processInfo.systemUptime*1000) }) { self.sink = sink; self.nowMs = nowMs }
    private func input(_ kind: Fpp.InputKind) { output.append(FppFrame(.input,Fpp.InputMessage(kind: kind))) }
    private func emit<M: ProtoMessage>(_ type: FrameType,_ message: M) { output.append(FppFrame(type,message)) }
    private func flush() async throws {
        guard !output.isEmpty else { return }; let batch = output; output.removeAll()
        let before = tail, sink = sink
        let task = Task { if let before { _ = try? await before.value }; for frame in batch { guard let type = frame.frameType else { continue }; try await sink.send(type: type,body: frame.body) } }
        tail = task; try await task.value
    }
    public func configure(mode: InputMode, features: Set<String>, substitutions: KeySubstitutions? = nil, tabletTouch: Bool = true) async throws {
        let substitutions = substitutions ?? mapper.substitutions, changed = self.mode != mode
        if changed || self.features != features || mapper.substitutions != substitutions || self.tabletTouch != tabletTouch { releaseLocked() }
        if changed { resetPointerLocked() }; self.mode = mode; self.features = features; self.tabletTouch = tabletTouch; mapper.substitutions = substitutions
        try await flush()
    }
    public func resetLocalPointer() { resetPointerLocked() }
    public func setControl(_ active: Bool) async throws { self.active = active; if !active { releaseLocked() }; try await flush() }
    public func focusLost() async throws { try await setControl(false) }
    public func close() async { active = false; releaseLocked(); try? await flush(); localPointer.finish() }
    public func physicalKey(physical: Int, usage: UInt32?, down: Bool, repeat repeated: Bool = false) async throws {
        guard active else { return }; if let key = mapper.event(physical: physical,usage: usage,down: down,repeat: repeated) { keyLocked("physical",key.usage,key.down,key.repeat) }; updateHeartbeat(); try await flush()
    }
    public func key(owner: String, usage: UInt32, down: Bool) async throws { if down && !active { return }; keyLocked(owner,usage,down,false); updateHeartbeat(); try await flush() }
    public func mouse(owner: String, button: UInt32, down: Bool, viewport: VideoViewport? = nil) async throws {
        if down && !active { return }
        if down && (mode == .pointerMouse || mode == .directTouch && viewport != nil), let target = viewport ?? pointerViewport { sendPointerAbsoluteLocked(target) }
        buttonLocked(owner,button,down); updateHeartbeat(); try await flush()
    }
    public func absolute(viewport: VideoViewport, x: Double, y: Double) async throws {
        if active && mode != .trackpad { try setLocalPointerLocked(viewport,x,y) }; try await flush()
    }
    public func relative(dx: Int32, dy: Int32) async throws { if active && (dx != 0 || dy != 0) { input(.mouseRelative(.init(dx: dx,dy: dy))) }; try await flush() }
    public func hardwarePointer(dx: Double, dy: Double, viewport: VideoViewport, sensitivity: Int = 100) async throws {
        guard active, dx.isFinite, dy.isFinite else { return }
        moveLocalPointerLocked(viewport, dx, dy, sensitivity); try await flush()
    }
    public func wheel(dx: Int32, dy: Int32) async throws { if active { wheelLocked(dx,dy) }; try await flush() }
    public func command(_ command: Fpp.SystemCommand) async throws { if active { input(.systemCommand(command.rawValue)) }; try await flush() }
    public func text(_ value: String) async throws -> Bool {
        guard active, features.contains(FppFeature.INPUT_TEXT), !value.isEmpty else { return false }
        for chunk in try chunkUtf8ByCodePoints(value) { input(.text(.init(value: chunk))) }; try await flush(); return true
    }
    public func textControl(_ kind: Fpp.TextControlKind, count: Int = 1) async throws -> Bool {
        guard active, features.contains(FppFeature.INPUT_TEXT), count > 0 else { return false }
        guard kind != .unspecified else { throw WireError.malformed("text control") }; input(.textControl(.init(kind: kind.rawValue,count: UInt32(min(count,64))))); try await flush(); return true
    }
    public func shortcut(_ usages: [UInt32], owner: String = "shortcut") async throws {
        guard active else { return }; for usage in usages { keyLocked(owner,usage,true,false) }; for usage in usages.reversed() { keyLocked(owner,usage,false,false) }; updateHeartbeat(); try await flush()
    }
    public func floatingLeft(phase: Fpp.TouchPhase, dx: Double = 0, dy: Double = 0, scale: PointerScale = .init(), viewport: VideoViewport? = nil, sensitivity: Int = 100) async throws {
        guard active else { return }
        switch phase {
        case .down:
            lastTap = nil
            if mode == .pointerMouse || mode == .directTouch && viewport != nil {
                if !fingers.isEmpty { suppressTap = true; cancelDragTimer() }; if let target = viewport ?? pointerViewport { sendPointerAbsoluteLocked(target) }
            }
            overlayMotion = Residual(); buttonLocked("floating-mouse",Self.left,true)
        case .move:
            if buttons[Self.left]?.contains("floating-mouse") == true {
                let target = mode == .pointerMouse ? viewport ?? pointerViewport : mode == .directTouch ? viewport : nil
                if let target { moveLocalPointerLocked(target,dx,dy,sensitivity) }
                else { let (x,y) = overlayMotion.delta(dx*scale.x,dy*scale.y); relativeLocked(x,y) }
            }
        case .up,.cancel: buttonLocked("floating-mouse",Self.left,false); overlayMotion = Residual()
        default: break
        }; updateHeartbeat(); try await flush()
    }
    public func touch(pointerId: Int, phase: Fpp.TouchPhase, viewport: VideoViewport, x: Double, y: Double, pressure: Float = 0, width: Float = 0, height: Float = 0, orientation: UInt32 = 0, pointer: PointerGestures = .init(), eventTimeMs: Int64? = nil) async throws {
        guard active else { return }; guard x.isFinite, y.isFinite else { throw WireError.malformed("touch coordinate") }
        switch mode {
        case .trackpad,.pointerMouse: pointerTouch(pointerId,phase,x,y,pointer,eventTimeMs ?? nowMs(),mode == .pointerMouse ? viewport : nil)
        case .immersiveMouse: break
        case .directTouch:
            if tabletTouch && features.contains(FppFeature.TOUCH) { try nativeTouch(pointerId,phase,viewport,x,y,pressure,width,height,orientation) }
            else { try mouseTouch(pointerId,phase,viewport,x,y,pointer) }
        }; updateHeartbeat(); try await flush()
    }
    public func movePointerTouches(_ contacts: [PointerContact], pointer: PointerGestures, viewport: VideoViewport? = nil) async throws {
        if active && (mode == .pointerMouse || mode == .trackpad) { moveTrackpad(contacts,pointer,mode == .pointerMouse ? viewport ?? pointerViewport : nil); updateHeartbeat() }; try await flush()
    }
    public func syncPointerEdge(pointerId: Int?, x: Double, y: Double, viewport: VideoViewport, nx: Double, ny: Double) async throws {
        guard active, mode == .pointerMouse, [x,y,nx,ny].allSatisfy(\.isFinite) else { return }
        if let id = pointerId, var finger = fingers[id] { finger.x = x; finger.y = y; fingers[id] = finger; moved = true; cancelDragTimer() }
        pointerScreen = viewport.screenId; pointerViewport = viewport; pointerX = min(max(nx,0),1); pointerY = min(max(ny,0),1); publishPointer()
        input(.mouseAbsolute(.init(screenId: viewport.screenId,x: pointerX,y: pointerY))); updateHeartbeat(); try await flush()
    }
    private func nativeTouch(_ id: Int,_ phase: Fpp.TouchPhase,_ viewport: VideoViewport,_ x: Double,_ y: Double,_ pressure: Float,_ width: Float,_ height: Float,_ orientation: UInt32) throws {
        let old = touches[id]; if old == nil && (phase != .down || touches.count >= 10) { return }
        if touches.isEmpty { touchScreen = viewport.screenId }; if touchScreen != viewport.screenId { return }
        let usage = old?.id ?? (UInt32(1)...10).first { candidate in !touches.values.contains { $0.id == candidate } }!
        let (nx,ny) = try viewport.normalize(x: x,y: y)
        if (phase == .down || phase == .move) && (touches.isEmpty || touchOrder.first == id) { pointerX = nx; pointerY = ny; pointerScreen = viewport.screenId; pointerViewport = viewport; publishPointer() }
        if old == nil { touchOrder.append(id) }
        func unit(_ n: Float) -> Float { n.isFinite ? min(max(n,0),1) : 0 }
        touches[id] = .init(id: usage,phase: phase.rawValue,x: Float(nx),y: Float(ny),pressure: unit(pressure),width: unit(width),height: unit(height),orientation: orientation)
        let samples = touchOrder.compactMap { key -> Fpp.Contact? in guard var contact = touches[key] else { return nil }; if key != id { contact.phase = Fpp.TouchPhase.move.rawValue }; return contact }
        if phase == .up || phase == .cancel { touches.removeValue(forKey: id); touchOrder.removeAll { $0 == id } }
        emit(.touch,Fpp.Touch(screenId: touchScreen,contacts: samples,timeUs: timeUs()))
    }
    private func mouseCenter() -> NormalizedPointer {
        let points = mouseOrder.prefix(2).compactMap { mouseContacts[$0] }, n = Double(max(points.count,1))
        return .init(x: points.reduce(0) { $0+$1.x }/n,y: points.reduce(0) { $0+$1.y }/n)
    }
    private func mouseTouch(_ id: Int,_ phase: Fpp.TouchPhase,_ viewport: VideoViewport,_ x: Double,_ y: Double,_ pointer: PointerGestures) throws {
        switch phase {
        case .down:
            guard mouseContacts[id] == nil, mouseContacts.count < 10 else { return }; mouseContacts[id] = .init(x: x,y: y); mouseOrder.append(id)
            if !mouseScrolling && mouseContacts.count == 1 { primaryFinger = id; try setLocalPointerLocked(viewport,x,y); buttonLocked("touch",Self.left,true) }
            else if !mouseScrolling && mouseContacts.count == 2 { buttonLocked("touch",Self.left,false); primaryFinger = nil; mouseScrolling = true; mouseScrollResidual = Residual(); let c = mouseCenter(); try setLocalPointerLocked(viewport,c.x,c.y) }
        case .move:
            guard mouseContacts[id] != nil else { return }; let old = mouseCenter(); mouseContacts[id] = .init(x: x,y: y)
            if mouseScrolling && mouseContacts.count >= 2 {
                let next = mouseCenter(), sensitivity = pointer.scrollSensitivity.isFinite && pointer.scrollSensitivity > 0 ? pointer.scrollSensitivity : 3
                let direction = pointer.naturalScroll ? -1.0 : 1.0
                let (wx,wy) = mouseScrollResidual.delta((next.x-old.x)*sensitivity*direction,(old.y-next.y)*sensitivity*direction); wheelLocked(wx,wy)
            } else if !mouseScrolling && primaryFinger == id { try setLocalPointerLocked(viewport,x,y) }
        case .up,.cancel:
            guard mouseContacts.removeValue(forKey: id) != nil else { return }; mouseOrder.removeAll { $0 == id }
            if !mouseScrolling && primaryFinger == id { if phase != .cancel { try setLocalPointerLocked(viewport,x,y) }; buttonLocked("touch",Self.left,false); primaryFinger = nil }
            if mouseContacts.isEmpty { mouseScrolling = false; mouseScrollResidual = Residual() }
        default: break
        }
    }
    public func pen(viewport: VideoViewport, x: Double, y: Double, phase: Fpp.PenPhase, sample: Fpp.PenSample = .init(), scale: PointerScale = .init()) async throws {
        guard active else { return }; guard x.isFinite,y.isFinite else { throw WireError.malformed("pen coordinate") }
        penScreen = viewport.screenId; penPhase = phase; penNative = features.contains(FppFeature.PEN)
        if penNative { let (nx,ny) = try viewport.normalize(x: x,y: y); var sample = sample; sample.phase = phase.rawValue; sample.x = Float(nx); sample.y = Float(ny); emit(.pen,Fpp.Pen(screenId: penScreen,samples: [sample],timeUs: timeUs())) }
        else {
            if mode == .trackpad {
                let previous = penPosition; penPosition = phase == .cancel || phase == .leave ? nil : .init(x: x,y: y)
                if phase == .down || penPosition == nil { penMotion = Residual() }
                else if let previous, phase == .move || phase == .hover { let (dx,dy) = penMotion.delta((x-previous.x)*scale.x,(y-previous.y)*scale.y); relativeLocked(dx,dy) }
            } else if phase != .cancel && phase != .leave { try setLocalPointerLocked(viewport,x,y) }
            if phase == .down { buttonLocked("pen",Self.left,true) }; if phase == .up || phase == .leave || phase == .cancel { buttonLocked("pen",Self.left,false) }
        }; updateHeartbeat(); try await flush()
    }
    private func pointerTouch(_ id: Int,_ phase: Fpp.TouchPhase,_ x: Double,_ y: Double,_ pointer: PointerGestures,_ at: Int64,_ viewport: VideoViewport?) {
        if let viewport { syncPointerScreen(viewport) }
        switch phase {
        case .down:
            if fingers[id] != nil { return }; if fingers.count >= 2 { suppressTap = true; return }
            if fingers.isEmpty {
                began = at; moved = false; suppressTap = false; dragging = false; peak = 1; pointerMotion = Residual(); scrolling = Residual()
                fingers[id] = Finger(x,y); fingerOrder = [id]; let previous = lastTap; lastTap = nil
                if viewport != nil && buttons[Self.left]?.contains("floating-mouse") == true { suppressTap = true }
                else if let previous, at >= previous.at, at-previous.at <= pointer.doubleTapTimeoutMs, hypot(x-previous.x,y-previous.y) <= pointer.doubleTapSlop {
                    if let viewport { sendPointerAbsoluteLocked(viewport) }; startDrag()
                } else {
                    cancelDragTimer(); let generation = dragGeneration
                    dragTimer = Task { do { try await sleepMilliseconds(450); try await self.longPress(generation,viewport) } catch {} }
                }
            } else {
                cancelDragTimer(); if peak == 2 { suppressTap = true }
                if dragging { buttonLocked("trackpad",Self.left,false); dragging = false; suppressTap = true }
                if let first = fingerOrder.first, let value = fingers[first] { fingers[first] = Finger(value.x,value.y) }
                fingers[id] = Finger(x,y); fingerOrder.append(id); peak = 2; moved = false; scrolling = Residual()
            }
        case .move: moveTrackpad([PointerContact(id: id,x: x,y: y)],pointer,viewport)
        case .up,.cancel:
            if phase == .cancel {
                if viewport == nil && fingers[id] == nil { return }; cancelDragTimer(); fingers.removeAll(); fingerOrder.removeAll()
                if dragging { buttonLocked("trackpad",Self.left,false) }; dragging = false; lastTap = nil; return
            }
            guard let finger = fingers.removeValue(forKey: id) else { return }; fingerOrder.removeAll { $0 == id }; cancelDragTimer()
            if hypot(x-finger.startX,y-finger.startY) > pointer.touchSlop { suppressTap = true }
            if fingers.isEmpty {
                if dragging { buttonLocked("trackpad",Self.left,false) }
                else if !moved && !suppressTap && at >= began && at-began <= 450 && (viewport == nil || buttons[Self.left]?.contains("floating-mouse") != true) {
                    if let viewport { sendPointerAbsoluteLocked(viewport) }; let button = peak == 2 ? Self.right : Self.left
                    buttonLocked("trackpad",button,true); buttonLocked("trackpad",button,false); if peak == 1 { lastTap = (x,y,at) }
                }; dragging = false
            }
        default: break
        }
    }
    private func moveTrackpad(_ contacts: [PointerContact],_ pointer: PointerGestures,_ viewport: VideoViewport?) {
        let count = fingers.count; if count == 0 || count != peak { return }; var dx = 0.0, dy = 0.0
        for contact in contacts { guard contact.x.isFinite,contact.y.isFinite,var finger = fingers[contact.id] else { continue }; dx += contact.x-finger.x; dy += contact.y-finger.y; finger.x = contact.x; finger.y = contact.y; fingers[contact.id] = finger }
        if !moved && !dragging {
            let totalX = fingers.values.reduce(0) { $0+$1.x-$1.startX }/Double(count), totalY = fingers.values.reduce(0) { $0+$1.y-$1.startY }/Double(count)
            if hypot(totalX,totalY) <= pointer.touchSlop { return }; moved = true; cancelDragTimer(); dx = totalX*Double(count); dy = totalY*Double(count)
        }
        if count == 1 { if let viewport { moveLocalPointerLocked(viewport,dx,dy,pointer.sensitivity) } else { let (x,y) = pointerMotion.delta(dx*pointer.scale.x,dy*pointer.scale.y); relativeLocked(x,y) } }
        else { let (x,y) = scrolling.delta(dx/Double(count)*3,-dy/Double(count)*3); wheelLocked(x,y) }
    }
    private func longPress(_ generation: Int,_ viewport: VideoViewport?) async throws {
        guard generation == dragGeneration, active,fingers.count == 1,peak == 1,!moved,viewport == nil || buttons[Self.left]?.contains("floating-mouse") != true else { return }
        if let viewport { sendPointerAbsoluteLocked(viewport) }; startDrag(); try await flush()
    }
    private func cancelDragTimer() { dragGeneration &+= 1; dragTimer?.cancel(); dragTimer = nil }
    private func startDrag() { dragging = true; buttonLocked("trackpad",Self.left,true); updateHeartbeat() }
    private func publishPointer() { localPointer.emit(.init(x: pointerX,y: pointerY)) }
    private func resetPointerLocked() { pointerX = 0.5; pointerY = 0.5; pointerScreen = nil; pointerViewport = nil; publishPointer() }
    private func syncPointerScreen(_ viewport: VideoViewport) {
        if let pointerScreen, pointerScreen != viewport.screenId { pointerX = 0.5; pointerY = 0.5; publishPointer() }; pointerScreen = viewport.screenId; pointerViewport = viewport
    }
    private func sendPointerAbsoluteLocked(_ viewport: VideoViewport) { syncPointerScreen(viewport); input(.mouseAbsolute(.init(screenId: viewport.screenId,x: pointerX,y: pointerY))) }
    private func moveLocalPointerLocked(_ viewport: VideoViewport,_ dx: Double,_ dy: Double,_ sensitivity: Int) {
        guard dx.isFinite,dy.isFinite else { return }; syncPointerScreen(viewport); let factor = Double(min(max(sensitivity,20),200))/100
        let nx = min(max(pointerX+dx*factor/viewport.width,0),1), ny = min(max(pointerY+dy*factor/viewport.height,0),1)
        if nx != pointerX || ny != pointerY { pointerX = nx; pointerY = ny; publishPointer(); input(.mouseAbsolute(.init(screenId: viewport.screenId,x: nx,y: ny))) }
    }
    private func setLocalPointerLocked(_ viewport: VideoViewport,_ x: Double,_ y: Double) throws {
        let (nx,ny) = try viewport.normalize(x: x,y: y); pointerScreen = viewport.screenId; pointerViewport = viewport; pointerX = nx; pointerY = ny; publishPointer(); input(.mouseAbsolute(.init(screenId: viewport.screenId,x: nx,y: ny)))
    }
    private func relativeLocked(_ x: Int32,_ y: Int32) { if x != 0 || y != 0 { input(.mouseRelative(.init(dx: x,dy: y))) } }
    private func wheelLocked(_ x: Int32,_ y: Int32) { if x != 0 || y != 0 { input(.mouseWheel(.init(dx: x,dy: y))) } }
    private static func change(_ map: inout [UInt32:Set<String>],_ id: UInt32,_ owner: String,_ down: Bool) -> Bool {
        if down { var owners = map[id] ?? []; let added = owners.insert(owner).inserted; map[id] = owners; return added && owners.count == 1 }
        guard var owners = map[id], owners.remove(owner) != nil else { return false }; if !owners.isEmpty { map[id] = owners; return false }; map.removeValue(forKey: id); return true
    }
    private func keyLocked(_ owner: String,_ usage: UInt32,_ down: Bool,_ repeated: Bool) {
        let changed = Self.change(&keys,usage,owner,down)
        if changed { if down { keyOrder.append(usage) } else { keyOrder.removeAll { $0 == usage } } }
        if changed || down && repeated { input(.key(.init(usage: usage,down: down,repeat: repeated))) }
    }
    private func buttonLocked(_ owner: String,_ button: UInt32,_ down: Bool) { if Self.change(&buttons,button,owner,down) { input(.mouseButton(.init(button: button,down: down))) } }
    private var holding: Bool { !keys.isEmpty || !buttons.isEmpty || !touches.isEmpty || penNative && (penPhase == .down || penPhase == .move) }
    private func updateHeartbeat() {
        if !active || !holding { heartbeat?.cancel(); heartbeat = nil }
        else if heartbeat == nil { heartbeat = Task { while !Task.isCancelled { do { try await sleepMilliseconds(50); try await self.beat() } catch { return } } } }
    }
    private func beat() async throws { if active && holding { input(.heartbeat(.init())); try await flush() } }
    private func releaseLocked() {
        heartbeat?.cancel(); heartbeat = nil; cancelDragTimer(); _ = mapper.releaseAll()
        for usage in keyOrder.reversed() { input(.key(.init(usage: usage))) }; for button in buttons.keys.sorted() { input(.mouseButton(.init(button: button))) }
        if !touches.isEmpty { emit(.touch,Fpp.Touch(screenId: touchScreen)) }
        if penNative && penPhase != .cancel && penPhase != .leave { emit(.pen,Fpp.Pen(screenId: penScreen,samples: [.init(phase: Fpp.PenPhase.cancel.rawValue)])) }
        keys.removeAll(); keyOrder.removeAll(); buttons.removeAll(); touches.removeAll(); touchOrder.removeAll(); fingers.removeAll(); fingerOrder.removeAll()
        dragging = false; lastTap = nil; pointerMotion = Residual(); overlayMotion = Residual(); scrolling = Residual(); penMotion = Residual(); penPosition = nil
        primaryFinger = nil; mouseContacts.removeAll(); mouseOrder.removeAll(); mouseScrolling = false; mouseScrollResidual = Residual(); penPhase = .cancel; penNative = false
    }
    private func timeUs() -> UInt32 { UInt32(truncatingIfNeeded: nowMs() &* 1000) }
}
