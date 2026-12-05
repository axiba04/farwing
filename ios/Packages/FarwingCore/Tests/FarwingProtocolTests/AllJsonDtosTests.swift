// Complete JSON field/coding-key/default coverage against Android DTO schemas.
import XCTest
import Foundation
@testable import FarwingProtocol

final class AllJsonDtosTests: XCTestCase {
    func testAPIServerInfo() throws {
        let bytes = Data(#"{"protocol":{"name":"设备🙂","min":123,"max":123},"server":{"name":"设备🙂","version":"设备🙂","instance_name":"设备🙂"},"features":{"nat_discovery":["设备🙂"],"forwarding":{"threshold":123,"modes":["e2ee"]},"e2ee":"required"},"time_ms":123}"#.utf8)
        let decoded = try WireJson.decode(API.ServerInfo.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ServerInfo.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["protocol","server"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.ServerInfo.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIProtocolRange() throws {
        let bytes = Data(#"{"name":"设备🙂","min":123,"max":123}"#.utf8)
        let decoded = try WireJson.decode(API.ProtocolRange.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ProtocolRange.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["name","min","max"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.ProtocolRange.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIServerIdentity() throws {
        let bytes = Data(#"{"name":"设备🙂","version":"设备🙂","instance_name":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.ServerIdentity.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ServerIdentity.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["name","version"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.ServerIdentity.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIServerFeatures() throws {
        let bytes = Data(#"{"nat_discovery":["设备🙂"],"forwarding":{"threshold":123,"modes":["e2ee"]},"e2ee":"required"}"#.utf8)
        let decoded = try WireJson.decode(API.ServerFeatures.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ServerFeatures.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.ServerFeatures.self, from: Data("{}".utf8)))
    }
    func testAPIForwarding() throws {
        let bytes = Data(#"{"threshold":123,"modes":["e2ee"]}"#.utf8)
        let decoded = try WireJson.decode(API.Forwarding.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Forwarding.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["threshold"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.Forwarding.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPILayerRequest() throws {
        let bytes = Data(#"{"layer":"auto"}"#.utf8)
        let decoded = try WireJson.decode(API.LayerRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.LayerRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["layer"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.LayerRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIDevicePolicy() throws {
        let bytes = Data(#"{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true}"#.utf8)
        let decoded = try WireJson.decode(API.DevicePolicy.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DevicePolicy.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.DevicePolicy.self, from: Data("{}".utf8)))
    }
    func testAPIHardwareInfo() throws {
        let bytes = Data(#"{"cpu":"设备🙂","base_board":"设备🙂","video":["设备🙂"],"memory":123,"screen":"设备🙂","mac":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.HardwareInfo.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.HardwareInfo.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.HardwareInfo.self, from: Data("{}".utf8)))
    }
    func testAPIDeviceInitRequest() throws {
        let bytes = Data(#"{"installation_id":"设备🙂","name":"设备🙂","platform":"ios","os":"设备🙂","version":"设备🙂","public_key":"设备🙂","timestamp":123,"proof":"设备🙂","capabilities":["设备🙂"],"policy":{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true},"hardware":{"cpu":"设备🙂","base_board":"设备🙂","video":["设备🙂"],"memory":123,"screen":"设备🙂","mac":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(API.DeviceInitRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DeviceInitRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.DeviceInitRequest.self, from: Data("{}".utf8)))
    }
    func testAPIDeviceInitResponse() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.DeviceInitResponse.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DeviceInitResponse.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["device_id"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.DeviceInitResponse.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIParticipant() throws {
        let bytes = Data(#"{"participant_id":"设备🙂","session_id":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","device_id":"设备🙂","device_alias":"设备🙂","relation":"own","purpose":"设备🙂","started_at":123}"#.utf8)
        let decoded = try WireJson.decode(API.Participant.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Participant.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.Participant.self, from: Data("{}".utf8)))
    }
    func testAPIUserSummary() throws {
        let bytes = Data(#"{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.UserSummary.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.UserSummary.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.UserSummary.self, from: Data("{}".utf8)))
    }
    func testAPIDevice() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂","status":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"policy":{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true},"wol_supported":true,"wallpaper_url":"设备🙂","participants":[{"participant_id":"设备🙂","session_id":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","device_id":"设备🙂","device_alias":"设备🙂","relation":"own","purpose":"设备🙂","started_at":123}],"last_seen_at":123,"owner":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"granted":["设备🙂"],"public_key":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.Device.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Device.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.Device.self, from: Data("{}".utf8)))
    }
    func testAPIDeviceList() throws {
        let bytes = Data(#"{"current_device":{"device_id":"设备🙂","alias":"设备🙂","status":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"policy":{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true},"wol_supported":true,"wallpaper_url":"设备🙂","participants":[{"participant_id":"设备🙂","session_id":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","device_id":"设备🙂","device_alias":"设备🙂","relation":"own","purpose":"设备🙂","started_at":123}],"last_seen_at":123,"owner":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"granted":["设备🙂"],"public_key":"设备🙂"},"own":[{"device_id":"设备🙂","alias":"设备🙂","status":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"policy":{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true},"wol_supported":true,"wallpaper_url":"设备🙂","participants":[{"participant_id":"设备🙂","session_id":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","device_id":"设备🙂","device_alias":"设备🙂","relation":"own","purpose":"设备🙂","started_at":123}],"last_seen_at":123,"owner":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"granted":["设备🙂"],"public_key":"设备🙂"}],"shared":[{"device_id":"设备🙂","alias":"设备🙂","status":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"policy":{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true},"wol_supported":true,"wallpaper_url":"设备🙂","participants":[{"participant_id":"设备🙂","session_id":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","device_id":"设备🙂","device_alias":"设备🙂","relation":"own","purpose":"设备🙂","started_at":123}],"last_seen_at":123,"owner":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"granted":["设备🙂"],"public_key":"设备🙂"}]}"#.utf8)
        let decoded = try WireJson.decode(API.DeviceList.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DeviceList.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["current_device"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.DeviceList.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIDeviceDetail() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂","platform":"ios","os":"设备🙂","version":"设备🙂","online":true,"registered_at":123,"last_seen_at":123,"connect_id":"设备🙂","hardware":{"cpu":"设备🙂","base_board":"设备🙂","video":["设备🙂"],"memory":123,"screen":"设备🙂","mac":"设备🙂"},"owner":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(API.DeviceDetail.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DeviceDetail.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.DeviceDetail.self, from: Data("{}".utf8)))
    }
    func testAPIRenameRequest() throws {
        let bytes = Data(#"{"alias":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.RenameRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.RenameRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["alias"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.RenameRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIRenameResponse() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.RenameResponse.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.RenameResponse.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["device_id","alias"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.RenameResponse.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIWallpaperResponse() throws {
        let bytes = Data(#"{"wallpaper_url":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.WallpaperResponse.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.WallpaperResponse.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["wallpaper_url"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.WallpaperResponse.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIWolInfoRequest() throws {
        let bytes = Data(#"{"mac":"设备🙂","inner_ip":"设备🙂","subnet_mask":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.WolInfoRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.WolInfoRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["mac","inner_ip","subnet_mask"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.WolInfoRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIWolInfoResponse() throws {
        let bytes = Data(#"{"supported":true}"#.utf8)
        let decoded = try WireJson.decode(API.WolInfoResponse.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.WolInfoResponse.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["supported"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.WolInfoResponse.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPILoginRequest() throws {
        let bytes = Data(#"{"username":"设备🙂","password":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.LoginRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.LoginRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["username","password"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.LoginRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPILoginResponse() throws {
        let bytes = Data(#"{"access_token":"设备🙂","user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.LoginResponse.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.LoginResponse.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["access_token","user_id"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.LoginResponse.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIMe() throws {
        let bytes = Data(#"{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.Me.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Me.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["user_id"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.Me.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIAuthSession() throws {
        let bytes = Data(#"{"device_id":"设备🙂","device_alias":"设备🙂","platform":"ios","created_at":123,"last_used_at":123,"current":true}"#.utf8)
        let decoded = try WireJson.decode(API.AuthSession.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AuthSession.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.AuthSession.self, from: Data("{}".utf8)))
    }
    func testAPIAuthSessions() throws {
        let bytes = Data(#"{"sessions":[{"device_id":"设备🙂","device_alias":"设备🙂","platform":"ios","created_at":123,"last_used_at":123,"current":true}]}"#.utf8)
        let decoded = try WireJson.decode(API.AuthSessions.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AuthSessions.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.AuthSessions.self, from: Data("{}".utf8)))
    }
    func testAPIGuestSession() throws {
        let bytes = Data(#"{"guest_token":"设备🙂","expires_at":123}"#.utf8)
        let decoded = try WireJson.decode(API.GuestSession.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.GuestSession.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["guest_token","expires_at"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.GuestSession.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIFriend() throws {
        let bytes = Data(#"{"user":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"since":123}"#.utf8)
        let decoded = try WireJson.decode(API.Friend.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Friend.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.Friend.self, from: Data("{}".utf8)))
    }
    func testAPIFriendList() throws {
        let bytes = Data(#"{"friends":[{"user":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"since":123}]}"#.utf8)
        let decoded = try WireJson.decode(API.FriendList.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendList.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.FriendList.self, from: Data("{}".utf8)))
    }
    func testAPIFriendRequestCreate() throws {
        let bytes = Data(#"{"username":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.FriendRequestCreate.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendRequestCreate.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["username"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.FriendRequestCreate.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIFriendAccept() throws {
        let bytes = Data(#"{"caps":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(API.FriendAccept.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendAccept.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["caps"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.FriendAccept.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIFriendRequest() throws {
        let bytes = Data(#"{"id":"设备🙂","user":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"created_at":123}"#.utf8)
        let decoded = try WireJson.decode(API.FriendRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.FriendRequest.self, from: Data("{}".utf8)))
    }
    func testAPIFriendRequests() throws {
        let bytes = Data(#"{"incoming":[{"id":"设备🙂","user":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"created_at":123}],"outgoing":[{"id":"设备🙂","user":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"created_at":123}]}"#.utf8)
        let decoded = try WireJson.decode(API.FriendRequests.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendRequests.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.FriendRequests.self, from: Data("{}".utf8)))
    }
    func testAPIGrants() throws {
        let bytes = Data(#"{"default":["设备🙂"],"devices":{"a":["设备🙂"]}}"#.utf8)
        let decoded = try WireJson.decode(API.Grants.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Grants.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.Grants.self, from: Data("{}".utf8)))
    }
    func testAPIUpdateInfo() throws {
        let bytes = Data(#"{"latest":{"version":"设备🙂","prerelease":true,"published_at":123,"notes":"设备🙂","url":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(API.UpdateInfo.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.UpdateInfo.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.UpdateInfo.self, from: Data("{}".utf8)))
    }
    func testAPIReleaseInfo() throws {
        let bytes = Data(#"{"version":"设备🙂","prerelease":true,"published_at":123,"notes":"设备🙂","url":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.ReleaseInfo.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ReleaseInfo.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.ReleaseInfo.self, from: Data("{}".utf8)))
    }
    func testAPIPresenceTicket() throws {
        let bytes = Data(#"{"ticket":"设备🙂","endpoints":["设备🙂"],"connect_timeout_ms":123,"retry_delay_ms":123,"max_reconnect_delay_s":123}"#.utf8)
        let decoded = try WireJson.decode(API.PresenceTicket.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.PresenceTicket.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["ticket","endpoints","connect_timeout_ms","retry_delay_ms","max_reconnect_delay_s"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.PresenceTicket.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPICreateSessionRequest() throws {
        let bytes = Data(#"{"target_device_id":"设备🙂","purpose":"desktop","presence":true,"visit":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.CreateSessionRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.CreateSessionRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["target_device_id","purpose"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.CreateSessionRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPISessionTarget() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"relation":"own","granted":["设备🙂"],"public_key":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.SessionTarget.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.SessionTarget.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.SessionTarget.self, from: Data("{}".utf8)))
    }
    func testAPISessionTicket() throws {
        let bytes = Data(#"{"session_id":"设备🙂","ticket":"设备🙂","endpoints":["设备🙂"],"connect_timeout_ms":123,"retry_delay_ms":123,"target":{"device_id":"设备🙂","alias":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"relation":"own","granted":["设备🙂"],"public_key":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(API.SessionTicket.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.SessionTicket.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["session_id","endpoints","connect_timeout_ms","retry_delay_ms"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.SessionTicket.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIAssistJoinRequest() throws {
        let bytes = Data(#"{"connect_id":"设备🙂","device_id":"设备🙂","pake":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(API.AssistJoinRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistJoinRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.AssistJoinRequest.self, from: Data("{}".utf8)))
    }
    func testAPIAssistHost() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂","platform":"ios","version":"设备🙂","public_key":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.AssistHost.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistHost.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.AssistHost.self, from: Data("{}".utf8)))
    }
    func testAPIAssistPending() throws {
        let bytes = Data(#"{"request_id":"设备🙂","mode":"password","trusted":true,"pake":["设备🙂"],"key_confirm":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(API.AssistPending.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistPending.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["request_id","mode"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.AssistPending.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIAssistAcceptRequest() throws {
        let bytes = Data(#"{"key_confirm":"设备🙂","visit":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.AssistAcceptRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistAcceptRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.AssistAcceptRequest.self, from: Data("{}".utf8)))
    }
    func testAPIAssistJoin() throws {
        let bytes = Data(#"{"session_id":"设备🙂","ticket":"设备🙂","endpoints":["设备🙂"],"connect_timeout_ms":123,"retry_delay_ms":123,"target":{"device_id":"设备🙂","alias":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"relation":"own","granted":["设备🙂"],"public_key":"设备🙂"},"host":{"device_id":"设备🙂","alias":"设备🙂","platform":"ios","version":"设备🙂","public_key":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(API.AssistJoin.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistJoin.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["session_id","endpoints","connect_timeout_ms","retry_delay_ms","host"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.AssistJoin.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIAssistPakeReply() throws {
        let bytes = Data(#"{"allowed":true,"mode":"password","pake":["设备🙂"],"key_confirm":["设备🙂"],"trusted":true}"#.utf8)
        let decoded = try WireJson.decode(API.AssistPakeReply.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistPakeReply.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["allowed","mode"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.AssistPakeReply.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIAssistDecision() throws {
        let bytes = Data(#"{"allowed":true,"refusal":"code_invalid","trusted":true}"#.utf8)
        let decoded = try WireJson.decode(API.AssistDecision.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistDecision.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["allowed"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.AssistDecision.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIFriendAccess() throws {
        let bytes = Data(#"{"device_id":"设备🙂","public_key":"设备🙂","alias":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","grants":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(API.FriendAccess.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendAccess.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.FriendAccess.self, from: Data("{}".utf8)))
    }
    func testAPIFriendAccessList() throws {
        let bytes = Data(#"{"devices":[{"device_id":"设备🙂","public_key":"设备🙂","alias":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","grants":["设备🙂"]}]}"#.utf8)
        let decoded = try WireJson.decode(API.FriendAccessList.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FriendAccessList.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.FriendAccessList.self, from: Data("{}".utf8)))
    }
    func testAPISavedDevice() throws {
        let bytes = Data(#"{"publisher_device_id":"设备🙂","connect_id":"设备🙂","remark":"设备🙂","is_favorite":true,"last_connected_at":123,"favorited_at":123,"public_key":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.SavedDevice.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.SavedDevice.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.SavedDevice.self, from: Data("{}".utf8)))
    }
    func testAPISavedList() throws {
        let bytes = Data(#"{"saved":[{"publisher_device_id":"设备🙂","connect_id":"设备🙂","remark":"设备🙂","is_favorite":true,"last_connected_at":123,"favorited_at":123,"public_key":"设备🙂"}]}"#.utf8)
        let decoded = try WireJson.decode(API.SavedList.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.SavedList.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.SavedList.self, from: Data("{}".utf8)))
    }
    func testAPIFavoriteItem() throws {
        let bytes = Data(#"{"connect_id":"设备🙂","remark":"设备🙂","favorited_at":123}"#.utf8)
        let decoded = try WireJson.decode(API.FavoriteItem.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FavoriteItem.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["connect_id","remark","favorited_at"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.FavoriteItem.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIFavoritesRequest() throws {
        let bytes = Data(#"{"favorites":[{"connect_id":"设备🙂","remark":"设备🙂","favorited_at":123}]}"#.utf8)
        let decoded = try WireJson.decode(API.FavoritesRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FavoritesRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["favorites"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.FavoritesRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIAssistIdentity() throws {
        let bytes = Data(#"{"connect_id":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.AssistIdentity.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AssistIdentity.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["connect_id"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.AssistIdentity.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIPowerRequest() throws {
        let bytes = Data(#"{"action":"wake"}"#.utf8)
        let decoded = try WireJson.decode(API.PowerRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.PowerRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["action"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.PowerRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIPowerReceipt() throws {
        let bytes = Data(#"{"request_id":"设备🙂","current_device_in_same_network":true,"assist_count":123,"target":{"mac":"设备🙂","inner_ip":"设备🙂","subnet_mask":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(API.PowerReceipt.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.PowerReceipt.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.PowerReceipt.self, from: Data("{}".utf8)))
    }
    func testAPIWolTarget() throws {
        let bytes = Data(#"{"mac":"设备🙂","inner_ip":"设备🙂","subnet_mask":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.WolTarget.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.WolTarget.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.WolTarget.self, from: Data("{}".utf8)))
    }
    func testAPIPowerResult() throws {
        let bytes = Data(#"{"code":123,"message":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.PowerResult.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.PowerResult.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["code"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.PowerResult.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIRecordParty() throws {
        let bytes = Data(#"{"device_id":"设备🙂","name":"设备🙂","user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂","platform":"ios"}"#.utf8)
        let decoded = try WireJson.decode(API.RecordParty.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.RecordParty.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.RecordParty.self, from: Data("{}".utf8)))
    }
    func testAPIViewerReport() throws {
        let bytes = Data(#"{"route":"设备🙂","relay":"设备🙂","seconds":123,"width":123,"height":123,"fps":1.25,"rtt_ms":123,"stalls":123,"reconnects":123}"#.utf8)
        let decoded = try WireJson.decode(API.ViewerReport.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ViewerReport.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.ViewerReport.self, from: Data("{}".utf8)))
    }
    func testAPIFileRecord() throws {
        let bytes = Data(#"{"name":"设备🙂","count":123,"bytes":123,"upload":true,"outcome":"done"}"#.utf8)
        let decoded = try WireJson.decode(API.FileRecord.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.FileRecord.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.FileRecord.self, from: Data("{}".utf8)))
    }
    func testAPIHostReport() throws {
        let bytes = Data(#"{"controlled":true,"camera":true,"files":[{"name":"设备🙂","count":123,"bytes":123,"upload":true,"outcome":"done"}],"more_files":123,"ports":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(API.HostReport.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.HostReport.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.HostReport.self, from: Data("{}".utf8)))
    }
    func testAPIDirectRecord() throws {
        let bytes = Data(#"{"started_at":123,"ended_at":123,"relation":"own","purpose":"desktop","admission":"设备🙂","host_name":"设备🙂","controller_name":"设备🙂","controller_platform":"ios"}"#.utf8)
        let decoded = try WireJson.decode(API.DirectRecord.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DirectRecord.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.DirectRecord.self, from: Data("{}".utf8)))
    }
    func testAPIRecordReport() throws {
        let bytes = Data(#"{"visit":"设备🙂","host_device_id":"设备🙂","controller_device_id":"设备🙂","direct":{"started_at":123,"ended_at":123,"relation":"own","purpose":"desktop","admission":"设备🙂","host_name":"设备🙂","controller_name":"设备🙂","controller_platform":"ios"},"viewer":{"route":"设备🙂","relay":"设备🙂","seconds":123,"width":123,"height":123,"fps":1.25,"rtt_ms":123,"stalls":123,"reconnects":123},"host":{"controlled":true,"camera":true,"files":[{"name":"设备🙂","count":123,"bytes":123,"upload":true,"outcome":"done"}],"more_files":123,"ports":["设备🙂"]}}"#.utf8)
        let decoded = try WireJson.decode(API.RecordReport.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.RecordReport.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.RecordReport.self, from: Data("{}".utf8)))
    }
    func testAPIConnectionRecord() throws {
        let bytes = Data(#"{"id":123,"host":{"device_id":"设备🙂","name":"设备🙂","user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂","platform":"ios"},"controller":{"device_id":"设备🙂","name":"设备🙂","user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂","platform":"ios"},"relation":"own","admission":"设备🙂","purpose":"desktop","direct":true,"ip":"设备🙂","started_at":123,"ended_at":123,"outcome":"open","end_reason":"设备🙂","reconnects":123,"viewer":{"route":"设备🙂","relay":"设备🙂","seconds":123,"width":123,"height":123,"fps":1.25,"rtt_ms":123,"stalls":123,"reconnects":123},"host_report":{"controlled":true,"camera":true,"files":[{"name":"设备🙂","count":123,"bytes":123,"upload":true,"outcome":"done"}],"more_files":123,"ports":["设备🙂"]}}"#.utf8)
        let decoded = try WireJson.decode(API.ConnectionRecord.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.ConnectionRecord.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.ConnectionRecord.self, from: Data("{}".utf8)))
    }
    func testAPIAccountEvent() throws {
        let bytes = Data(#"{"id":123,"at":123,"kind":"设备🙂","actor":"设备🙂","target":"设备🙂","detail":{"z":[true,7,"设备"],"a":null},"ok":true,"ip":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.AccountEvent.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.AccountEvent.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.AccountEvent.self, from: Data("{}".utf8)))
    }
    func testAPIDeviceEvent() throws {
        let bytes = Data(#"{"kind":"设备🙂","device_id":"设备🙂","device_name":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.DeviceEvent.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.DeviceEvent.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.DeviceEvent.self, from: Data("{}".utf8)))
    }
    func testAPINotice() throws {
        let bytes = Data(#"{"id":123,"kind":"设备🙂","data":{"z":[true,7,"设备"],"a":null},"created_at":123,"read":true}"#.utf8)
        let decoded = try WireJson.decode(API.Notice.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Notice.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.Notice.self, from: Data("{}".utf8)))
    }
    func testAPINoticeList() throws {
        let bytes = Data(#"{"notices":[{"id":123,"kind":"设备🙂","data":{"z":[true,7,"设备"],"a":null},"created_at":123,"read":true}],"unread":123}"#.utf8)
        let decoded = try WireJson.decode(API.NoticeList.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.NoticeList.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.NoticeList.self, from: Data("{}".utf8)))
    }
    func testAPINoticeRead() throws {
        let bytes = Data(#"{"ids":[123],"all":true}"#.utf8)
        let decoded = try WireJson.decode(API.NoticeRead.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.NoticeRead.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.NoticeRead.self, from: Data("{}".utf8)))
    }
    func testAPINoticeSetting() throws {
        let bytes = Data(#"{"kind":"设备🙂","enabled":true}"#.utf8)
        let decoded = try WireJson.decode(API.NoticeSetting.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.NoticeSetting.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.NoticeSetting.self, from: Data("{}".utf8)))
    }
    func testAPINoticeSettings() throws {
        let bytes = Data(#"{"settings":[{"kind":"设备🙂","enabled":true}]}"#.utf8)
        let decoded = try WireJson.decode(API.NoticeSettings.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.NoticeSettings.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.NoticeSettings.self, from: Data("{}".utf8)))
    }
    func testAPICreateRoomRequest() throws {
        let bytes = Data(#"{"sessions":["设备🙂"],"mode":"e2ee","offer":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.CreateRoomRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.CreateRoomRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["sessions","offer"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.CreateRoomRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIRoomCreated() throws {
        let bytes = Data(#"{"room":"设备🙂","mode":"e2ee","answer":"设备🙂","node":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.RoomCreated.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.RoomCreated.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["room","mode","answer"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.RoomCreated.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIUpdateRoomRequest() throws {
        let bytes = Data(#"{"sessions":["设备🙂"],"offer":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.UpdateRoomRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.UpdateRoomRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.UpdateRoomRequest.self, from: Data("{}".utf8)))
    }
    func testAPIRoomUpdated() throws {
        let bytes = Data(#"{"answer":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(API.RoomUpdated.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.RoomUpdated.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(API.RoomUpdated.self, from: Data("{}".utf8)))
    }
    func testAPISubscribeRequest() throws {
        let bytes = Data(#"{"session":"设备🙂","connection":123,"offer":"设备🙂","tracks":["设备🙂"],"layer":"auto"}"#.utf8)
        let decoded = try WireJson.decode(API.SubscribeRequest.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.SubscribeRequest.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["session","connection"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.SubscribeRequest.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPISubscription() throws {
        let bytes = Data(#"{"answer":"设备🙂","mode":"e2ee"}"#.utf8)
        let decoded = try WireJson.decode(API.Subscription.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(API.Subscription.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["answer","mode"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(API.Subscription.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testSessionJSONDecoder() throws {
        let bytes = Data(#"{"codec":"h264","chroma444":true,"bit10":true,"width":123,"height":123,"hardware":true,"av1_visible_size":true}"#.utf8)
        let decoded = try WireJson.decode(SessionJSON.Decoder.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(SessionJSON.Decoder.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["codec","chroma444","bit10","width","height","hardware"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(SessionJSON.Decoder.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testSessionJSONLocalDisplay() throws {
        let bytes = Data(#"{"width":123,"height":123,"scale":123}"#.utf8)
        let decoded = try WireJson.decode(SessionJSON.LocalDisplay.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(SessionJSON.LocalDisplay.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["width","height"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(SessionJSON.LocalDisplay.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testSessionJSONStreamSettings() throws {
        let bytes = Data(#"{"quality":"auto","bitrate_kbps":123,"fps":123,"chroma444":true,"hdr":true,"codec":"h264","cursor":true,"weak_network":"bitrate","cinema":true}"#.utf8)
        let decoded = try WireJson.decode(SessionJSON.StreamSettings.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(SessionJSON.StreamSettings.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(SessionJSON.StreamSettings.self, from: Data("{}".utf8)))
    }
    func testSessionJSONConnectOptions() throws {
        let bytes = Data(#"{"decoders":[{"codec":"h264","chroma444":true,"bit10":true,"width":123,"height":123,"hardware":true,"av1_visible_size":true}],"display":{"width":123,"height":123,"scale":123},"stream":{"quality":"auto","bitrate_kbps":123,"fps":123,"chroma444":true,"hdr":true,"codec":"h264","cursor":true,"weak_network":"bitrate","cinema":true},"e2ee_only":true}"#.utf8)
        let decoded = try WireJson.decode(SessionJSON.ConnectOptions.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(SessionJSON.ConnectOptions.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(SessionJSON.ConnectOptions.self, from: Data("{}".utf8)))
    }
    func testRealtimeJSONEnvelope() throws {
        let bytes = Data(#"{"v":123,"type":"设备🙂","id":"设备🙂","re":"设备🙂","sid":"设备🙂","gen":123,"data":{"z":[true,7,"设备"],"a":null}}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.Envelope.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.Envelope.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["v","type"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.Envelope.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONLimits() throws {
        let bytes = Data(#"{"max_frame_bytes":123,"max_sdp_bytes":123,"max_candidates":123,"rate_per_s":123}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.Limits.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.Limits.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["max_frame_bytes","max_sdp_bytes","max_candidates","rate_per_s"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.Limits.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONHello() throws {
        let bytes = Data(#"{"epoch":123,"session_id":"设备🙂","resume_token":"设备🙂","heartbeat_ms":123,"idle_timeout_ms":123,"resumed":true,"probe_nodes":[{"id":"设备🙂","stun":"设备🙂"}]}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.Hello.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.Hello.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["resume_token","heartbeat_ms","idle_timeout_ms"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.Hello.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONProbeNode() throws {
        let bytes = Data(#"{"id":"设备🙂","stun":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.ProbeNode.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.ProbeNode.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["id","stun"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.ProbeNode.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONNodesRtt() throws {
        let bytes = Data(#"{"rtt":{"a":123}}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.NodesRtt.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.NodesRtt.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["rtt"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.NodesRtt.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONPing() throws {
        let bytes = Data(#"{"t":123}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.Ping.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.Ping.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["t"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.Ping.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONResumeRefreshAck() throws {
        let bytes = Data(#"{"resume_token":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.ResumeRefreshAck.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.ResumeRefreshAck.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["resume_token"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.ResumeRefreshAck.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONSessionStart() throws {
        let bytes = Data(#"{"attempt_id":"设备🙂","options":{"decoders":[{"codec":"h264","chroma444":true,"bit10":true,"width":123,"height":123,"hardware":true,"av1_visible_size":true}],"display":{"width":123,"height":123,"scale":123},"stream":{"quality":"auto","bitrate_kbps":123,"fps":123,"chroma444":true,"hdr":true,"codec":"h264","cursor":true,"weak_network":"bitrate","cinema":true},"e2ee_only":true},"purpose":"desktop","visit":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.SessionStart.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.SessionStart.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["attempt_id","options"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.SessionStart.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONPeerIdentity() throws {
        let bytes = Data(#"{"device_id":"设备🙂","public_key":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.PeerIdentity.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.PeerIdentity.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(RealtimeJSON.PeerIdentity.self, from: Data("{}".utf8)))
    }
    func testRealtimeJSONIceServer() throws {
        let bytes = Data(#"{"urls":["设备🙂"],"username":"设备🙂","credential":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.IceServer.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.IceServer.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["urls"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.IceServer.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONRelayAccess() throws {
        let bytes = Data(#"{"allowed":true,"reason":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.RelayAccess.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.RelayAccess.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(RealtimeJSON.RelayAccess.self, from: Data("{}".utf8)))
    }
    func testRealtimeJSONSessionStarted() throws {
        let bytes = Data(#"{"participant_id":"设备🙂","session_id":"设备🙂","ice_servers":[{"urls":["设备🙂"],"username":"设备🙂","credential":"设备🙂"}],"force_relay":true,"relay":{"allowed":true,"reason":"设备🙂"},"host":{"device_id":"设备🙂","public_key":"设备🙂"},"relation":"own","grants":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.SessionStarted.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.SessionStarted.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["participant_id","session_id","ice_servers"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.SessionStarted.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONControllerInfo() throws {
        let bytes = Data(#"{"device_id":"设备🙂","alias":"设备🙂","user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂","platform":"ios","version":"设备🙂","public_key":"设备🙂","caps_limit":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.ControllerInfo.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.ControllerInfo.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(RealtimeJSON.ControllerInfo.self, from: Data("{}".utf8)))
    }
    func testRealtimeJSONRtcDescription() throws {
        let bytes = Data(#"{"attempt_id":"设备🙂","restart":true,"network":123,"sdp":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.RtcDescription.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.RtcDescription.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["attempt_id","sdp"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.RtcDescription.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONCandidate() throws {
        let bytes = Data(#"{"candidate":"设备🙂","sdpMid":"设备🙂","sdpMLineIndex":123,"usernameFragment":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.Candidate.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.Candidate.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["candidate"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.Candidate.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONRtcCandidate() throws {
        let bytes = Data(#"{"attempt_id":"设备🙂","candidate":{"candidate":"设备🙂","sdpMid":"设备🙂","sdpMLineIndex":123,"usernameFragment":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.RtcCandidate.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.RtcCandidate.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["attempt_id","candidate"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.RtcCandidate.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONSessionPermissions() throws {
        let bytes = Data(#"{"grants":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.SessionPermissions.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.SessionPermissions.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(RealtimeJSON.SessionPermissions.self, from: Data("{}".utf8)))
    }
    func testRealtimeJSONSessionRelays() throws {
        let bytes = Data(#"{"ice_servers":[{"urls":["设备🙂"],"username":"设备🙂","credential":"设备🙂"}],"relay":{"allowed":true,"reason":"设备🙂"},"forward":true}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.SessionRelays.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.SessionRelays.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(RealtimeJSON.SessionRelays.self, from: Data("{}".utf8)))
    }
    func testRealtimeJSONSessionBudget() throws {
        let bytes = Data(#"{"budget_kbps":123}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.SessionBudget.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.SessionBudget.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["budget_kbps"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.SessionBudget.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONSessionEnd() throws {
        let bytes = Data(#"{"reason":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.SessionEnd.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.SessionEnd.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["reason"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.SessionEnd.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONServerChanged() throws {
        let bytes = Data(#"{"url":"设备🙂","previous":"设备🙂","sha256":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.ServerChanged.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.ServerChanged.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["url","previous"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.ServerChanged.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONDeviceChanged() throws {
        let bytes = Data(#"{"kind":"added","device":{"device_id":"设备🙂","alias":"设备🙂","status":"设备🙂","platform":"ios","version":"设备🙂","capabilities":["设备🙂"],"policy":{"control":true,"files":true,"ports":true,"power":true,"wol":true,"assist":true,"max_participants":123,"camera":true,"listen":true},"wol_supported":true,"wallpaper_url":"设备🙂","participants":[{"participant_id":"设备🙂","session_id":"设备🙂","user_id":"设备🙂","nickname":"设备🙂","device_id":"设备🙂","device_alias":"设备🙂","relation":"own","purpose":"设备🙂","started_at":123}],"last_seen_at":123,"owner":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"granted":["设备🙂"],"public_key":"设备🙂"},"shared":true}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.DeviceChanged.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.DeviceChanged.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["kind","device"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.DeviceChanged.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONFriendChanged() throws {
        let bytes = Data(#"{"kind":"request_received","user":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.FriendChanged.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.FriendChanged.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["kind","user"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.FriendChanged.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONAssistJoinPush() throws {
        let bytes = Data(#"{"request_id":"设备🙂","controller":{"device_id":"设备🙂","alias":"设备🙂","user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂","platform":"ios","version":"设备🙂","public_key":"设备🙂","caps_limit":["设备🙂"]},"pake":["设备🙂"]}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.AssistJoinPush.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.AssistJoinPush.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["request_id","controller"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.AssistJoinPush.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONAssistAcceptPush() throws {
        let bytes = Data(#"{"request_id":"设备🙂","key_confirm":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.AssistAcceptPush.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.AssistAcceptPush.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["request_id"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.AssistAcceptPush.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONAssistCancelled() throws {
        let bytes = Data(#"{"request_id":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.AssistCancelled.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.AssistCancelled.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["request_id"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.AssistCancelled.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONPowerRequestPush() throws {
        let bytes = Data(#"{"request_id":"设备🙂","action":"wake","requester":{"user_id":"设备🙂","username":"设备🙂","nickname":"设备🙂"},"requester_device":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.PowerRequestPush.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.PowerRequestPush.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["request_id","action"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.PowerRequestPush.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testRealtimeJSONWolWake() throws {
        let bytes = Data(#"{"request_id":"设备🙂","target":{"mac":"设备🙂","inner_ip":"设备🙂","subnet_mask":"设备🙂"}}"#.utf8)
        let decoded = try WireJson.decode(RealtimeJSON.WolWake.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(RealtimeJSON.WolWake.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["request_id","target"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(RealtimeJSON.WolWake.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testDirectJSONDirectHello() throws {
        let bytes = Data(#"{"device_id":"设备🙂","public_key":"设备🙂","name":"设备🙂","platform":"ios","version":"设备🙂","proof":"设备🙂","methods":["设备🙂"],"udp_port":123,"admits":true}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectHello.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectHello.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectHello.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectAuth() throws {
        let bytes = Data(#"{"method":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectAuth.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectAuth.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectAuth.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectPake() throws {
        let bytes = Data(#"{"kind":"设备🙂","messages":["设备🙂"],"confirm":["设备🙂"],"confirmation":true}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectPake.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectPake.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectPake.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectConfirm() throws {
        let bytes = Data(#"{"confirm":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectConfirm.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectConfirm.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectConfirm.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectAuthorized() throws {
        let bytes = Data(#"{"relation":"own","grants":["设备🙂"],"name":"设备🙂","platform":"ios","version":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectAuthorized.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectAuthorized.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectAuthorized.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectPair() throws {
        let bytes = Data(#"{"commit":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectPair.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectPair.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectPair.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectPairNonce() throws {
        let bytes = Data(#"{"nonce":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectPairNonce.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectPairNonce.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectPairNonce.self, from: Data("{}".utf8)))
    }
    func testDirectJSONDirectPaired() throws {
        let bytes = Data(#"{"grants":["设备🙂"],"name":"设备🙂","platform":"ios","version":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.DirectPaired.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.DirectPaired.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        XCTAssertNoThrow(try WireJson.decode(DirectJSON.DirectPaired.self, from: Data("{}".utf8)))
    }
    func testDirectJSONLanQuery() throws {
        let bytes = Data(#"{"t":"设备🙂","v":123,"nonce":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.LanQuery.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.LanQuery.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["t","v"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(DirectJSON.LanQuery.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testDirectJSONLanAnnounce() throws {
        let bytes = Data(#"{"t":"设备🙂","v":123,"device_id":"设备🙂","name":"设备🙂","platform":"ios","version":"设备🙂","public_key":"设备🙂","port":123,"udp_port":123,"methods":["设备🙂"],"ts":123,"nonce":"设备🙂","sig":"设备🙂"}"#.utf8)
        let decoded = try WireJson.decode(DirectJSON.LanAnnounce.self, from: bytes)
        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))
        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        object["future_unknown"] = ["nested":true]
        XCTAssertEqual(try WireJson.decode(DirectJSON.LanAnnounce.self, from: JSONSerialization.data(withJSONObject: object)), decoded)
        for key in ["t","v"] {
            var missing = object; missing.removeValue(forKey: key)
            XCTAssertThrowsError(try WireJson.decode(DirectJSON.LanAnnounce.self, from: JSONSerialization.data(withJSONObject: missing)))
        }
    }
    func testAPIE2eeWireValues() { XCTAssertEqual(API.E2ee.allCases.map(\.rawValue), ["required","allowed","off"]) }
    func testAPIForwardLayerWireValues() { XCTAssertEqual(API.ForwardLayer.allCases.map(\.rawValue), ["auto","main","low"]) }
    func testAPIForwardModeWireValues() { XCTAssertEqual(API.ForwardMode.allCases.map(\.rawValue), ["e2ee","compatible"]) }
    func testAPIRelationWireValues() { XCTAssertEqual(API.Relation.allCases.map(\.rawValue), ["own","friend","assist","trusted","share"]) }
    func testAPIPurposeWireValues() { XCTAssertEqual(API.Purpose.allCases.map(\.rawValue), ["desktop","audio","files","ports","diagnostics","camera"]) }
    func testAPIAssistModeWireValues() { XCTAssertEqual(API.AssistMode.allCases.map(\.rawValue), ["password","confirmation","password_confirmation"]) }
    func testAPIAssistRefusalWireValues() { XCTAssertEqual(API.AssistRefusal.allCases.map(\.rawValue), ["code_invalid","code_required","rejected","unavailable"]) }
    func testAPIPowerActionWireValues() { XCTAssertEqual(API.PowerAction.allCases.map(\.rawValue), ["wake","reboot","shutdown"]) }
    func testAPIRecordOutcomeWireValues() { XCTAssertEqual(API.RecordOutcome.allCases.map(\.rawValue), ["open","ended","rejected","code_invalid","no_answer","busy"]) }
    func testAPIFileOutcomeWireValues() { XCTAssertEqual(API.FileOutcome.allCases.map(\.rawValue), ["done","cancelled","failed","interrupted"]) }
    func testSessionJSONCodecWireValues() { XCTAssertEqual(SessionJSON.Codec.allCases.map(\.rawValue), ["h264","hevc","av1"]) }
    func testSessionJSONQualityWireValues() { XCTAssertEqual(SessionJSON.Quality.allCases.map(\.rawValue), ["auto","low","standard","high","ultra","custom"]) }
    func testSessionJSONWeakNetworkWireValues() { XCTAssertEqual(SessionJSON.WeakNetwork.allCases.map(\.rawValue), ["bitrate","frame_rate"]) }
    func testRealtimeJSONRoleWireValues() { XCTAssertEqual(RealtimeJSON.Role.allCases.map(\.rawValue), ["host","controller"]) }
    func testRealtimeJSONDeviceChangeKindWireValues() { XCTAssertEqual(RealtimeJSON.DeviceChangeKind.allCases.map(\.rawValue), ["added","updated","removed"]) }
    func testRealtimeJSONFriendChangeKindWireValues() { XCTAssertEqual(RealtimeJSON.FriendChangeKind.allCases.map(\.rawValue), ["request_received","request_accepted","request_rejected","request_cancelled","removed","grants_changed"]) }
}
