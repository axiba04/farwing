import Foundation

public enum ToolbarDockEdge: String, Codable, Sendable { case left = "LEFT", right = "RIGHT", top = "TOP", bottom = "BOTTOM" }
public struct ToolbarDock: Equatable, Sendable {
    public var edge: ToolbarDockEdge; public var ratio: Float
    public init(edge: ToolbarDockEdge, ratio: Float) { self.edge = edge; self.ratio = ratio }
}
private func dockBounds(size: Int, width: Int, height: Int, edgeGap: Int) -> (Float, Float, Float, Float) {
    let x = Float(max(width - size, 0)), y = Float(max(height - size, 0))
    let gx = min(Float(max(edgeGap, 0)), x / 2), gy = min(Float(max(edgeGap, 0)), y / 2)
    return (gx, gy, x - gx, y - gy)
}
public func resolveToolbarDock(x: Float, y: Float, size: Int, width: Int, height: Int, edgeGap: Int) -> ToolbarDock {
    let (left, top, right, bottom) = dockBounds(size: size, width: width, height: height, edgeGap: edgeGap)
    let cx = x.isFinite ? min(max(x, left), right) : right, cy = y.isFinite ? min(max(y, top), bottom) : top
    let edges: [(ToolbarDockEdge, Float)] = [(.right, abs(right-cx)), (.left, abs(cx-left)), (.top, abs(cy-top)), (.bottom, abs(bottom-cy))]
    let edge = edges.min { $0.1 < $1.1 }!.0
    let ratio = edge == .left || edge == .right ? (cy-top) / max(bottom-top, 1) : (cx-left) / max(right-left, 1)
    return ToolbarDock(edge: edge, ratio: min(max(ratio, 0), 1))
}
public func toolbarDockPosition(edge: ToolbarDockEdge, ratio: Float, size: Int, width: Int, height: Int, edgeGap: Int) -> (x: Float, y: Float) {
    let (left, top, right, bottom) = dockBounds(size: size, width: width, height: height, edgeGap: edgeGap)
    let t = ratio.isFinite ? min(max(ratio, 0), 1) : 0
    switch edge {
    case .left: return (left, top + t*(bottom-top))
    case .right: return (right, top + t*(bottom-top))
    case .top: return (left + t*(right-left), top)
    case .bottom: return (left + t*(right-left), bottom)
    }
}
