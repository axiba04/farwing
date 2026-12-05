import Foundation
import FarwingProtocol

public struct VideoViewport: Equatable, Sendable {
    public var screenId: Int32; public var left: Double, top: Double, width: Double, height: Double
    public init(screenId: Int32, left: Double, top: Double, width: Double, height: Double) throws {
        guard [left,top,width,height].allSatisfy(\.isFinite), width > 0, height > 0 else { throw WireError.malformed("viewport") }
        self.screenId = screenId; self.left = left; self.top = top; self.width = width; self.height = height
    }
    public func normalize(x: Double, y: Double) throws -> (x: Double, y: Double) {
        guard x.isFinite, y.isFinite else { throw WireError.malformed("pointer coordinates") }
        return (min(max((x-left)/width, 0),1), min(max((y-top)/height,0),1))
    }
    public func transform(zoom: Double, panX: Double, panY: Double) throws -> Self {
        guard zoom.isFinite, zoom > 0 else { throw WireError.malformed("zoom") }
        return try Self(screenId: screenId, left: left+width*(1-zoom)/2+panX, top: top+height*(1-zoom)/2+panY, width: width*zoom, height: height*zoom)
    }
    public func containsPoint(x: Double, y: Double) -> Bool { x >= left && y >= top && x < left+width && y < top+height }
    public func project(x: Double, y: Double) -> (x: Double, y: Double) { (left+x*width, top+y*height) }
}
public enum SessionViewportMath {
    public struct Transform: Equatable, Sendable {
        public var zoom: Float, panX: Float, panY: Float
        public init(zoom: Float = 1, panX: Float = 0, panY: Float = 0) { self.zoom = zoom; self.panX = panX; self.panY = panY }
    }
    public struct Geometry: Sendable {
        public let width: Int, height: Int, videoWidth: Int, videoHeight: Int, fill: Bool
        public init(width: Int, height: Int, videoWidth: Int, videoHeight: Int, fill: Bool) throws {
            guard min(min(width,height),min(videoWidth,videoHeight)) > 0 else { throw WireError.malformed("video geometry") }
            self.width = width; self.height = height; self.videoWidth = videoWidth; self.videoHeight = videoHeight; self.fill = fill
        }
        private var scale: Double { let a = Double(width)/Double(videoWidth), b = Double(height)/Double(videoHeight); return fill ? max(a,b) : min(a,b) }
        private var baseWidth: Double { Double(videoWidth)*scale }; private var baseHeight: Double { Double(videoHeight)*scale }
        public func constrain(_ value: Transform) -> Transform {
            let zoom = value.zoom.isFinite ? min(max(value.zoom,1),4) : 1
            let x = Float(max(0,(baseWidth*Double(zoom)-Double(width))/2)), y = Float(max(0,(baseHeight*Double(zoom)-Double(height))/2))
            return Transform(zoom: zoom, panX: value.panX.isFinite ? min(max(value.panX,-x),x) : 0, panY: value.panY.isFinite ? min(max(value.panY,-y),y) : 0)
        }
        public func viewport(screen: Int32, transform: Transform) throws -> VideoViewport {
            let t = constrain(transform), w = max(1, floor(baseWidth*Double(t.zoom)+0.5)), h = max(1, floor(baseHeight*Double(t.zoom)+0.5))
            return try VideoViewport(screenId: screen, left: floor((Double(width)-w)/2+Double(t.panX)+0.5), top: floor((Double(height)-h)/2+Double(t.panY)+0.5), width: w, height: h)
        }
        public func pinch(transform: Transform, factor: Float, oldX: Float, oldY: Float, x: Float, y: Float) -> Transform {
            guard factor.isFinite, factor > 0, [oldX,oldY,x,y].allSatisfy(\.isFinite) else { return constrain(transform) }
            let t = constrain(transform), zoom = min(max(t.zoom*factor,1),4), ratio = zoom/t.zoom
            return constrain(.init(zoom: zoom, panX: x-Float(width)/2-(oldX-Float(width)/2-t.panX)*ratio, panY: y-Float(height)/2-(oldY-Float(height)/2-t.panY)*ratio))
        }
    }
}
public func activeVideo<T>(displays: Fpp.Displays?, tracks: [Int32: T]) -> (Fpp.Display?, T?) {
    guard let displays else { return (nil, tracks[0] ?? tracks.keys.min().flatMap { tracks[$0] }) }
    let screen = displays.displays.first { $0.id == displays.active }
    return (screen, screen.flatMap { $0.track >= 0 ? tracks[$0.track] : nil })
}
