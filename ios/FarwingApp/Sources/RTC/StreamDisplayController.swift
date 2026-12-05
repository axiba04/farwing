import Foundation
import FarwingProtocol
import FarwingSessionCore

struct StreamDisplayController: Sendable {
    let peer: any PeerMessages
    func capture(_ screen: Int32, track: Int32? = nil) async throws { _ = try await session(.capture(Fpp.CaptureControl(screenId: screen, start: true, track: track))) }
    func stream(_ request: Fpp.StreamRequest) async throws { _ = try await session(.streamRequest(request)) }
    func setMode(_ screen: Int32, width: UInt32, height: UInt32) async throws { _ = try await session(.display(Fpp.DisplayRequest(op: .setMode(Fpp.SetMode(id: screen, width: width, height: height))))) }
    func setScale(_ screen: Int32, scale: UInt32) async throws { _ = try await session(.display(Fpp.DisplayRequest(op: .setScale(Fpp.SetScale(id: screen, scale: scale))))) }
    func addVirtual(width: UInt32, height: UInt32, exclusive: Bool) async throws {
        let size = Fpp.AddVirtual(width: width, height: height, scale: 100)
        _ = try await session(.display(Fpp.DisplayRequest(op: exclusive ? .enterExclusive(size) : .addVirtual(size))))
    }
    func removeDisplay(_ id: Int32) async throws { _ = try await session(.display(Fpp.DisplayRequest(op: .remove(Fpp.RemoveDisplay(id: id))))) }
    func exitExclusive() async throws { _ = try await session(.display(Fpp.DisplayRequest(op: .exitExclusive(Fpp.ExitExclusive())))) }
    func microphone(_ enabled: Bool) async throws { _ = try await session(.microphonePolicy(Fpp.PolicyRequest(enabled: enabled))) }
    func turn(_ take: Bool, automatic: Bool = false, ask: Bool = false) async throws {
        _ = try await peer.request(type: .session, message: Fpp.SessionMessage(body: .controlTurn(Fpp.TurnRequest(take: take, automatic: automatic, ask: ask))), timeoutMs: ask ? 65_000 : 15_000)
    }
    func audio(_ kbps: UInt32) async throws {
        guard [64, 128, 192, 256].contains(kbps) else { throw AppFailure("不支持的音频码率") }
        _ = try await peer.request(type: .audio, message: Fpp.AudioMessage(body: .request(Fpp.AudioRequest(kbps: kbps))))
    }
    private func session(_ body: Fpp.SessionBody) async throws -> Data { try await peer.request(type: .session, message: Fpp.SessionMessage(body: body)) }
}
