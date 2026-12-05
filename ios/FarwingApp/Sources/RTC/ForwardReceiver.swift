import Foundation
import WebRTC
import FarwingProtocol
import FarwingNetwork

@MainActor final class ForwardLeg {
    let instruction: Fpp.Forward, number: UInt32, connection: RTCPeerConnection, observer: RtcObserver
    var tracks: [Int: RTCVideoTrack] = [:], audio: RTCAudioTrack?
    var failure = false
    var onFailure: (() -> Void)?
    init(instruction: Fpp.Forward, number: UInt32, connection: RTCPeerConnection, observer: RtcObserver) {
        self.instruction = instruction; self.number = number; self.connection = connection; self.observer = observer
    }
}
@MainActor final class ForwardReceiver {
    private let runtime: WebRtcRuntime, api: FarwingApiClient
    init(runtime: WebRtcRuntime, api: FarwingApiClient) { self.runtime = runtime; self.api = api }
    static func requested(_ instruction: Fpp.Forward) throws -> [Fpp.ForwardedTrack] {
        guard instruction.mode == "compatible", !instruction.room.isEmpty, !instruction.session.isEmpty else { throw OperationError.unavailable }
        var seen = Set<UInt32>(); let tracks = instruction.tracks.filter { seen.insert($0.index).inserted }.sorted { $0.index < $1.index }
        guard !tracks.isEmpty, tracks.count <= 5, tracks.allSatisfy({ $0.index < 5 && !$0.track.isEmpty }) else { throw WireError.malformed("Forward tracks") }; return tracks
    }
    func join(_ instruction: Fpp.Forward, number: UInt32, ice: [RealtimeJSON.IceServer], relay: Bool) async throws -> ForwardLeg {
        let requested = try Self.requested(instruction), config = RTCConfiguration()
        config.sdpSemantics = .unifiedPlan; config.bundlePolicy = .maxBundle
        config.iceServers = ice.map { RTCIceServer(urlStrings: $0.urls, username: $0.username, credential: $0.credential) }; config.iceTransportPolicy = relay ? .relay : .all
        weak var leg: ForwardLeg?
        let observer = RtcObserver { event in Task { @MainActor in
            if case .ice(let state) = event, state == .failed, let leg { leg.failure = true; leg.onFailure?() }
        } }
        guard let pc = runtime.factory.peerConnection(with: config, constraints: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil), delegate: observer) else { throw OperationError.unavailable }
        let current = ForwardLeg(instruction: instruction, number: number, connection: pc, observer: observer); leg = current
        var subscribed = false, probes: [(RTCVideoTrack, FirstFrameProbe)] = [], receivedFrame = false
        do {
            let videos = try requested.map { _ -> RTCRtpTransceiver in
                let config = RTCRtpTransceiverInit(); config.direction = .recvOnly
                guard let tx = pc.addTransceiver(of: .video, init: config) else { throw OperationError.unavailable }; return tx
            }
            if !instruction.audio.isEmpty { let config = RTCRtpTransceiverInit(); config.direction = .recvOnly; _ = pc.addTransceiver(of: .audio, init: config) }
            let codecs = Set(runtime.decoders.map { $0.codec == .h264 ? "H264" : "AV1" }), offer = try await pc.offer(restart: false)
            try await pc.applyLocal(RTCSessionDescription(type: .offer, sdp: SdpHelper.filterVideoOffer(offer.sdp, allowed: codecs)))
            let gathering = ProcessInfo.processInfo.systemUptime + (relay ? 3 : 0.5)
            while pc.iceGatheringState != .complete && ProcessInfo.processInfo.systemUptime < gathering { try await sleepMilliseconds(25) }
            guard let sdp = pc.localDescription?.sdp else { throw OperationError.unavailable }
            subscribed = true
            let response = try await api.subscribe(room: instruction.room, value: API.SubscribeRequest(session: instruction.session, connection: number, offer: SdpHelper.withoutAv1Level(sdp), tracks: requested.map(\.track) + (instruction.audio.isEmpty ? [] : [instruction.audio])))
            guard response.mode == .compatible else { throw WireError.malformed("Forward mode") }
            try await pc.applyRemote(RTCSessionDescription(type: .answer, sdp: response.answer))
            let deadline = ProcessInfo.processInfo.systemUptime + 10
            while ProcessInfo.processInfo.systemUptime < deadline {
                try Task.checkCancellation(); if current.failure { throw OperationError.unavailable }
                for (tx, request) in zip(videos, requested) {
                    if let track = tx.receiver.track as? RTCVideoTrack, current.tracks[Int(request.index)] == nil {
                        current.tracks[Int(request.index)] = track
                        let probe = FirstFrameProbe { _ in Task { @MainActor in receivedFrame = true } }; track.add(probe); probes.append((track, probe))
                    }
                }
                if let audio = pc.transceivers.last?.receiver.track as? RTCAudioTrack { audio.isEnabled = false; current.audio = audio }
                if current.tracks.count == requested.count && (instruction.audio.isEmpty || current.audio != nil) && receivedFrame { break }
                try await sleepMilliseconds(25)
            }
            guard receivedFrame, current.tracks.count == requested.count, instruction.audio.isEmpty || current.audio != nil else { throw OperationError.timeout }
            probes.forEach { $0.0.remove($0.1) }; return current
        } catch {
            probes.forEach { $0.0.remove($0.1) }; pc.close(); if subscribed { await unsubscribe(current) }; throw error
        }
    }
    func drop(_ leg: ForwardLeg) async { leg.onFailure = nil; leg.connection.close(); await unsubscribe(leg) }
    private func unsubscribe(_ leg: ForwardLeg) async {
        let api = api, instruction = leg.instruction, number = leg.number
        let cleanup = Task.detached { _ = try? await withTimeout(1_500) { try await api.unsubscribe(room: instruction.room, sessionId: instruction.session, connection: number) } }; await cleanup.value
    }
}
