// Fields/defaults ported from Android data/AppPreferences.kt.
import Foundation

public struct ServerConfiguration: Codable, Equatable, Sendable {
    public var address: String
    public var mode: TrustMode
    public var trustMaterial: String
    public init(address: String, mode: TrustMode, trustMaterial: String = "") {
        self.address = address
        self.mode = mode
        self.trustMaterial = trustMaterial
    }
    private enum CodingKeys: String, CodingKey { case address, mode, trustMaterial }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        address = try c.decode(String.self, forKey: .address)
        mode = try c.decode(TrustMode.self, forKey: .mode)
        trustMaterial = try c.decodeIfPresent(String.self, forKey: .trustMaterial) ?? ""
    }
}

public struct Credentials: Codable, Equatable, Sendable {
    public var access: String?
    public var guest: String?
    public var guestExpiresAt: Int64
    public var account: API.Me?
    public init(access: String? = nil, guest: String? = nil, guestExpiresAt: Int64 = 0, account: API.Me? = nil) {
        self.access = access
        self.guest = guest
        self.guestExpiresAt = guestExpiresAt
        self.account = account
    }
    private enum CodingKeys: String, CodingKey { case access, guest, guestExpiresAt, account }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        access = try c.decodeIfPresent(String.self, forKey: .access)
        guest = try c.decodeIfPresent(String.self, forKey: .guest)
        guestExpiresAt = try c.decodeIfPresent(Int64.self, forKey: .guestExpiresAt) ?? 0
        account = try c.decodeIfPresent(API.Me.self, forKey: .account)
    }
}

public struct KnownLanHost: Codable, Equatable, Sendable {
    public var deviceId: String
    public var publicKey: String
    public var name: String
    public var address: String
    public var port: Int
    public var seenAt: Int64
    public init(deviceId: String, publicKey: String, name: String, address: String, port: Int, seenAt: Int64) {
        self.deviceId = deviceId
        self.publicKey = publicKey
        self.name = name
        self.address = address
        self.port = port
        self.seenAt = seenAt
    }
    private enum CodingKeys: String, CodingKey { case deviceId, publicKey, name, address, port, seenAt }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        deviceId = try c.decode(String.self, forKey: .deviceId)
        publicKey = try c.decode(String.self, forKey: .publicKey)
        name = try c.decode(String.self, forKey: .name)
        address = try c.decode(String.self, forKey: .address)
        port = try c.decode(Int.self, forKey: .port)
        seenAt = try c.decode(Int64.self, forKey: .seenAt)
    }
}

public struct RemotePreferences: Codable, Equatable, Sendable {
    public var quality: SessionJSON.Quality
    public var codec: SessionJSON.Codec?
    public var fps: UInt32
    public var inputMode: String
    public var tabletTouch: Bool
    public var virtualMouse: Bool
    public var mouseButtons: Bool
    public var immersiveMouse: Bool
    public var mouseSensitivity: Int
    public var rightCtrlAsGui: Bool
    public var altCapsAsAltTab: Bool
    public var rightAltAsEscape: Bool
    public var lockOnExit: Bool
    public var microphoneShortcut: Bool
    public var avoidCutout: Bool
    public var toolbarVisibility: ToolbarVisibility
    public var toolbarDockEdge: String
    public var toolbarDockRatio: Float
    public var lowLatencyDecoder: Bool
    public var customBitrateKbps: UInt32
    public var fillScreen: Bool
    public var pinchToZoom: Bool
    public var showNetworkHud: Bool
    public init(quality: SessionJSON.Quality = SessionJSON.Quality.auto, codec: SessionJSON.Codec? = nil, fps: UInt32 = 60, inputMode: String = "DIRECT_TOUCH", tabletTouch: Bool = true, virtualMouse: Bool = true, mouseButtons: Bool = true, immersiveMouse: Bool = false, mouseSensitivity: Int = 100, rightCtrlAsGui: Bool = true, altCapsAsAltTab: Bool = true, rightAltAsEscape: Bool = false, lockOnExit: Bool = false, microphoneShortcut: Bool = false, avoidCutout: Bool = true, toolbarVisibility: ToolbarVisibility = ToolbarVisibility.globalHide, toolbarDockEdge: String = "RIGHT", toolbarDockRatio: Float = 0, lowLatencyDecoder: Bool = true, customBitrateKbps: UInt32 = 8_000, fillScreen: Bool = false, pinchToZoom: Bool = true, showNetworkHud: Bool = false) {
        self.quality = quality
        self.codec = codec
        self.fps = fps
        self.inputMode = inputMode
        self.tabletTouch = tabletTouch
        self.virtualMouse = virtualMouse
        self.mouseButtons = mouseButtons
        self.immersiveMouse = immersiveMouse
        self.mouseSensitivity = mouseSensitivity
        self.rightCtrlAsGui = rightCtrlAsGui
        self.altCapsAsAltTab = altCapsAsAltTab
        self.rightAltAsEscape = rightAltAsEscape
        self.lockOnExit = lockOnExit
        self.microphoneShortcut = microphoneShortcut
        self.avoidCutout = avoidCutout
        self.toolbarVisibility = toolbarVisibility
        self.toolbarDockEdge = toolbarDockEdge
        self.toolbarDockRatio = toolbarDockRatio
        self.lowLatencyDecoder = lowLatencyDecoder
        self.customBitrateKbps = customBitrateKbps
        self.fillScreen = fillScreen
        self.pinchToZoom = pinchToZoom
        self.showNetworkHud = showNetworkHud
    }
    private enum CodingKeys: String, CodingKey { case quality, codec, fps, inputMode, tabletTouch, virtualMouse, mouseButtons, immersiveMouse, mouseSensitivity, rightCtrlAsGui, altCapsAsAltTab, rightAltAsEscape, lockOnExit, microphoneShortcut, avoidCutout, toolbarVisibility, toolbarDockEdge, toolbarDockRatio, lowLatencyDecoder, customBitrateKbps, fillScreen, pinchToZoom, showNetworkHud }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        quality = try c.decodeIfPresent(SessionJSON.Quality.self, forKey: .quality) ?? SessionJSON.Quality.auto
        codec = try c.decodeIfPresent(SessionJSON.Codec.self, forKey: .codec)
        fps = try c.decodeIfPresent(UInt32.self, forKey: .fps) ?? 60
        inputMode = try c.decodeIfPresent(String.self, forKey: .inputMode) ?? "DIRECT_TOUCH"
        tabletTouch = try c.decodeIfPresent(Bool.self, forKey: .tabletTouch) ?? true
        virtualMouse = try c.decodeIfPresent(Bool.self, forKey: .virtualMouse) ?? true
        mouseButtons = try c.decodeIfPresent(Bool.self, forKey: .mouseButtons) ?? true
        immersiveMouse = try c.decodeIfPresent(Bool.self, forKey: .immersiveMouse) ?? false
        mouseSensitivity = try c.decodeIfPresent(Int.self, forKey: .mouseSensitivity) ?? 100
        rightCtrlAsGui = try c.decodeIfPresent(Bool.self, forKey: .rightCtrlAsGui) ?? true
        altCapsAsAltTab = try c.decodeIfPresent(Bool.self, forKey: .altCapsAsAltTab) ?? true
        rightAltAsEscape = try c.decodeIfPresent(Bool.self, forKey: .rightAltAsEscape) ?? false
        lockOnExit = try c.decodeIfPresent(Bool.self, forKey: .lockOnExit) ?? false
        microphoneShortcut = try c.decodeIfPresent(Bool.self, forKey: .microphoneShortcut) ?? false
        avoidCutout = try c.decodeIfPresent(Bool.self, forKey: .avoidCutout) ?? true
        toolbarVisibility = try c.decodeIfPresent(ToolbarVisibility.self, forKey: .toolbarVisibility) ?? ToolbarVisibility.globalHide
        toolbarDockEdge = try c.decodeIfPresent(String.self, forKey: .toolbarDockEdge) ?? "RIGHT"
        toolbarDockRatio = try c.decodeIfPresent(Float.self, forKey: .toolbarDockRatio) ?? 0
        lowLatencyDecoder = try c.decodeIfPresent(Bool.self, forKey: .lowLatencyDecoder) ?? true
        customBitrateKbps = try c.decodeIfPresent(UInt32.self, forKey: .customBitrateKbps) ?? 8_000
        fillScreen = try c.decodeIfPresent(Bool.self, forKey: .fillScreen) ?? false
        pinchToZoom = try c.decodeIfPresent(Bool.self, forKey: .pinchToZoom) ?? true
        showNetworkHud = try c.decodeIfPresent(Bool.self, forKey: .showNetworkHud) ?? false
    }
}

public struct AppPreferences: Codable, Equatable, Sendable {
    public var installationId: String
    public var seed: String
    public var server: ServerConfiguration?
    public var lanOnly: Bool
    public var credentials: Credentials
    public var alias: String
    public var wol: Bool
    public var toolOrder: [String]
    public var quickTools: [String]
    public var knownHosts: [KnownLanHost]
    public var remote: RemotePreferences
    public var recentRemarks: [String: String]
    public var shortcuts: [SessionShortcut]
    public var deviceDisplayPrefs: [String: DeviceDisplayPreference]
    public var deviceDisplayOrder: [String]
    public init(installationId: String, seed: String, server: ServerConfiguration? = nil, lanOnly: Bool = false, credentials: Credentials = Credentials(), alias: String = "", wol: Bool = false, toolOrder: [String] = [], quickTools: [String] = [], knownHosts: [KnownLanHost] = [], remote: RemotePreferences = RemotePreferences(), recentRemarks: [String: String] = [:], shortcuts: [SessionShortcut] = SessionShortcuts.defaults, deviceDisplayPrefs: [String: DeviceDisplayPreference] = [:], deviceDisplayOrder: [String] = []) {
        self.installationId = installationId
        self.seed = seed
        self.server = server
        self.lanOnly = lanOnly
        self.credentials = credentials
        self.alias = alias
        self.wol = wol
        self.toolOrder = toolOrder
        self.quickTools = quickTools
        self.knownHosts = knownHosts
        self.remote = remote
        self.recentRemarks = recentRemarks
        self.shortcuts = shortcuts
        self.deviceDisplayPrefs = deviceDisplayPrefs
        self.deviceDisplayOrder = deviceDisplayOrder
    }
    private enum CodingKeys: String, CodingKey { case installationId, seed, server, lanOnly, credentials, alias, wol, toolOrder, quickTools, knownHosts, remote, recentRemarks, shortcuts, deviceDisplayPrefs, deviceDisplayOrder }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        installationId = try c.decode(String.self, forKey: .installationId)
        seed = try c.decode(String.self, forKey: .seed)
        server = try c.decodeIfPresent(ServerConfiguration.self, forKey: .server)
        lanOnly = try c.decodeIfPresent(Bool.self, forKey: .lanOnly) ?? false
        credentials = try c.decodeIfPresent(Credentials.self, forKey: .credentials) ?? Credentials()
        alias = try c.decodeIfPresent(String.self, forKey: .alias) ?? ""
        wol = try c.decodeIfPresent(Bool.self, forKey: .wol) ?? false
        toolOrder = try c.decodeIfPresent([String].self, forKey: .toolOrder) ?? []
        quickTools = try c.decodeIfPresent([String].self, forKey: .quickTools) ?? []
        knownHosts = try c.decodeIfPresent([KnownLanHost].self, forKey: .knownHosts) ?? []
        remote = try c.decodeIfPresent(RemotePreferences.self, forKey: .remote) ?? RemotePreferences()
        recentRemarks = try c.decodeIfPresent([String: String].self, forKey: .recentRemarks) ?? [:]
        shortcuts = try c.decodeIfPresent([SessionShortcut].self, forKey: .shortcuts) ?? SessionShortcuts.defaults
        deviceDisplayPrefs = try c.decodeIfPresent([String: DeviceDisplayPreference].self, forKey: .deviceDisplayPrefs) ?? [:]
        deviceDisplayOrder = try c.decodeIfPresent([String].self, forKey: .deviceDisplayOrder) ?? []
    }
}

