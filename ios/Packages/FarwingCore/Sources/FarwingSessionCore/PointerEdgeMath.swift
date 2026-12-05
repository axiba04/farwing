import Foundation

public struct PointerFrameInsets: Equatable, Sendable {
    public var left: Float, top: Float, right: Float, bottom: Float, keyboardHeight: Float, edgeMarginPx: Float
    public init(left: Float = 0, top: Float = 0, right: Float = 0, bottom: Float = 0, keyboardHeight: Float = 0, edgeMarginPx: Float = 0) {
        self.left = left; self.top = top; self.right = right; self.bottom = bottom; self.keyboardHeight = keyboardHeight; self.edgeMarginPx = edgeMarginPx
    }
}
public struct PointerEdgeStep: Equatable, Sendable {
    public var pointerX: Float, pointerY: Float, translateSurfaceX: Float, translateSurfaceY: Float
    public var snappedX: Bool, snappedY: Bool
}
public func orderedRange(_ a: Float, _ b: Float) -> (Float, Float) { a <= b ? (a,b) : (b,a) }
public func computePointerEdgeStep(currentX: Float, currentY: Float, deltaX: Float, deltaY: Float, containerWidth: Float, containerHeight: Float, viewport: VideoViewport, insets: PointerFrameInsets, deadZonePx: Float = 0.5) -> PointerEdgeStep {
    let vl = Float(viewport.left), vt = Float(viewport.top), vr = Float(viewport.left+viewport.width), vb = Float(viewport.top+viewport.height)
    let bottom = insets.keyboardHeight > 0 ? min(containerHeight-insets.keyboardHeight,containerHeight-insets.bottom) : containerHeight-insets.bottom
    let (sl,sr) = orderedRange(max(insets.left+insets.edgeMarginPx,0),max(containerWidth-insets.right-insets.edgeMarginPx,0))
    let (st,sb) = orderedRange(max(insets.top+insets.edgeMarginPx,0),max(bottom-insets.edgeMarginPx,0))
    let pl = vl < insets.left-deadZonePx, pr = vr > containerWidth-insets.right+deadZonePx, pt = vt < insets.top-deadZonePx, pb = vb > bottom+deadZonePx
    let (minX,maxX) = orderedRange(pl ? sl : vl, pr ? sr : vr), (minY,maxY) = orderedRange(pt ? st : vt, pb ? sb : vb)
    let rx = currentX+deltaX, ry = currentY+deltaY, cx = min(max(rx,minX),maxX), cy = min(max(ry,minY),maxY)
    var tx: Float = 0, ty: Float = 0
    if pl && rx < minX && (minX-rx > deadZonePx || currentX <= minX+deadZonePx) { tx = minX-rx }
    else if pr && rx > maxX && (rx-maxX > deadZonePx || currentX >= maxX-deadZonePx) { tx = maxX-rx }
    if pt && ry < minY && (minY-ry > deadZonePx || currentY <= minY+deadZonePx) { ty = minY-ry }
    else if pb && ry > maxY && (ry-maxY > deadZonePx || currentY >= maxY-deadZonePx) { ty = maxY-ry }
    return PointerEdgeStep(pointerX: cx, pointerY: cy, translateSurfaceX: tx, translateSurfaceY: ty, snappedX: cx <= minX+deadZonePx || cx >= maxX-deadZonePx, snappedY: cy <= minY+deadZonePx || cy >= maxY-deadZonePx)
}
public func keyboardAvoidanceShift(viewportTop: Float, viewportBottom: Float, containerHeight: Float, keyboardHeight: Float, pointerY: Float, marginPx: Float) -> Float {
    guard keyboardHeight > 0, containerHeight > 0 else { return 0 }
    let visible = max(containerHeight-keyboardHeight-marginPx,0)
    guard pointerY > visible else { return 0 }
    return -min(pointerY-visible,max(viewportBottom-visible,0),max(viewportTop+keyboardHeight,keyboardHeight))
}
