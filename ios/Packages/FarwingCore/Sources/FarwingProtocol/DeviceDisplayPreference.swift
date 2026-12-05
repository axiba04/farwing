import Foundation

public struct DeviceDisplayPreference: Codable, Equatable, Sendable {
    public var fps: UInt32?
    public var quality: SessionJSON.Quality?
    public var customBitrateKbps: UInt32?
    public var screenId: Int?
    public var width: UInt32?
    public var height: UInt32?
    public var scale: UInt32?
    public var fillScreen: Bool?
    public init(fps: UInt32? = nil, quality: SessionJSON.Quality? = nil, customBitrateKbps: UInt32? = nil, screenId: Int? = nil, width: UInt32? = nil, height: UInt32? = nil, scale: UInt32? = nil, fillScreen: Bool? = nil) {
        self.fps = fps
        self.quality = quality
        self.customBitrateKbps = customBitrateKbps
        self.screenId = screenId
        self.width = width
        self.height = height
        self.scale = scale
        self.fillScreen = fillScreen
    }
    private enum CodingKeys: String, CodingKey { case fps, quality, customBitrateKbps, screenId, width, height, scale, fillScreen }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fps = try c.decodeIfPresent(UInt32.self, forKey: .fps)
        quality = try c.decodeIfPresent(SessionJSON.Quality.self, forKey: .quality)
        customBitrateKbps = try c.decodeIfPresent(UInt32.self, forKey: .customBitrateKbps)
        screenId = try c.decodeIfPresent(Int.self, forKey: .screenId)
        width = try c.decodeIfPresent(UInt32.self, forKey: .width)
        height = try c.decodeIfPresent(UInt32.self, forKey: .height)
        scale = try c.decodeIfPresent(UInt32.self, forKey: .scale)
        fillScreen = try c.decodeIfPresent(Bool.self, forKey: .fillScreen)
    }
}

public struct EffectiveDisplayPreference: Codable, Equatable, Sendable {
    public var fps: UInt32
    public var quality: SessionJSON.Quality
    public var customBitrateKbps: UInt32
    public var fillScreen: Bool
    public var screenId: Int?
    public var width: UInt32?
    public var height: UInt32?
    public var scale: UInt32?
    public init(fps: UInt32, quality: SessionJSON.Quality, customBitrateKbps: UInt32, fillScreen: Bool, screenId: Int?, width: UInt32?, height: UInt32?, scale: UInt32?) {
        self.fps = fps
        self.quality = quality
        self.customBitrateKbps = customBitrateKbps
        self.fillScreen = fillScreen
        self.screenId = screenId
        self.width = width
        self.height = height
        self.scale = scale
    }
    private enum CodingKeys: String, CodingKey { case fps, quality, customBitrateKbps, fillScreen, screenId, width, height, scale }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fps = try c.decode(UInt32.self, forKey: .fps)
        quality = try c.decode(SessionJSON.Quality.self, forKey: .quality)
        customBitrateKbps = try c.decode(UInt32.self, forKey: .customBitrateKbps)
        fillScreen = try c.decode(Bool.self, forKey: .fillScreen)
        screenId = try c.decodeIfPresent(Int.self, forKey: .screenId)
        width = try c.decodeIfPresent(UInt32.self, forKey: .width)
        height = try c.decodeIfPresent(UInt32.self, forKey: .height)
        scale = try c.decodeIfPresent(UInt32.self, forKey: .scale)
    }
}

