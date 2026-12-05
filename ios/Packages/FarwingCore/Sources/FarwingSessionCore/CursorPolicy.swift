import Foundation
import FarwingProtocol

/// The host embedded cursor is authoritative in every input/presentation mode.
public enum CursorPolicy {
    public static func showLocalPointer() -> Bool { false }
    public static func remoteCursorCaptureWanted(userWantsCursor: Bool = true) -> Bool { userWantsCursor }
}
public func cursorDrawScale(shapeWidth: Int, shapeHeight: Int, viewportWidth: Double, remoteWidth: Int, density: Float) -> Float {
    let safeDensity = density.isFinite && density > 0 ? density : 1
    let videoScale = remoteWidth > 0 && viewportWidth > 0 ? Float(viewportWidth/Double(remoteWidth)) : safeDensity*0.75
    let natural = Float(max(shapeWidth,shapeHeight,1))*videoScale, lo = 18*safeDensity, hi = 40*safeDensity
    if natural < lo { return videoScale*(lo/natural) }; if natural > hi { return videoScale*(hi/natural) }; return videoScale
}
public enum MouseControlsLayout: Sendable { case none, pointerBarAndWheel, touchVirtualDisc }
public func resolveMouseControlsLayout(mode: InputMode, mouseButtons: Bool, virtualMouse: Bool, keyboard: Bool, drawer: Bool, files: Bool, annotations: Bool) -> MouseControlsLayout {
    if keyboard || drawer || files || annotations { return .none }
    if mode.isPointerMode && mouseButtons { return .pointerBarAndWheel }
    return mode == .directTouch && virtualMouse ? .touchVirtualDisc : .none
}
