import Foundation
import Combine
import WebRTC
import FarwingProtocol
import FarwingNetwork
import FarwingSessionCore

enum ControllerSessionState: Equatable {
    case connecting, negotiating, connectingTransport, openingChannels, waitingMedia, switchingCodec, playing, reconnecting, ended(String)
    var ended: Bool { if case .ended = self { return true }; return false }
    var title: String { switch self {
    case .connecting: return "正在连接远端设备…"; case .negotiating: return "正在协商安全连接…"
    case .connectingTransport: return "正在建立媒体连接…"; case .openingChannels: return "正在打开控制通道…"
    case .waitingMedia: return "正在等待首帧画面…"; case .switchingCodec: return "正在切换视频解码…"
    case .playing: return "已连接"; case .reconnecting: return "正在恢复连接…"; case .ended(let reason): return reason
    } }
}
struct ControllerPeerState {
    var displays: Fpp.Displays?, stream: Fpp.StreamState?, audio: Fpp.AudioState?, microphone: Fpp.MicrophoneState?
    var features = Set<String>(), permissions = Set<String>()
    var participants: Fpp.Participants?, cursor: Fpp.CursorShape?, pointer: Fpp.Pointer?
    var pointers: [Fpp.ParticipantPointer] = []
    var controlHeld = false, desktopAudioMuted = false, microphoneOn = false
    var relayOnly = false, canForceRelay = false, forwardedMedia = false
    var budgetKbps: UInt32?
}
enum ControllerEvent {
    case started(RealtimeJSON.SessionStarted)
    case signal(RealtimeJSON.Envelope), link(SignalingState), frame(FppFrame), hello(Fpp.Hello?), channels(Set<String>)
    case ice(RTCIceConnectionState), candidate(RTCIceCandidate), channel(RTCDataChannel), track(String?, RTCRtpReceiver)
    case connection(RTCPeerConnectionState)
    case firstFrame(Int), timeout(Int), failure(String), audio(AudioRuntimeEvent), qos(QosSnapshot)
    case forwarded(UInt32, ForwardLeg?), forwardLost(ForwardLeg)
    case pointersExpired(Int)
}
private final class PermissionGate: @unchecked Sendable {
    private let lock = NSLock(); private var grants = Set<String>()
    func replace(_ value: Set<String>) { lock.lock(); grants = value; lock.unlock() }
    func contains(_ value: String) -> Bool { lock.lock(); defer { lock.unlock() }; return grants.contains(value) }
}

@MainActor final class ControllerSession: ObservableObject {
    @Published private(set) var state = ControllerSessionState.connecting
    @Published private(set) var peer = ControllerPeerState()
    @Published private(set) var video: [Int: RTCVideoTrack] = [:]
    @Published private(set) var qos = QosSnapshot()
    @Published private(set) var controlReady = false
    @Published var feedback: String?
    private(set) var hostDeviceId = ""
    let transport: FppPeerTransport, bulk: BulkTransfer, input: RemoteInputEngine, clipboard: ClipboardEngine, files: FileTransferEngine, annotation: AnnotationEngine
    let display: StreamDisplayController
    let hostEvents = EventStream<Fpp.HostEvent>()
    let purpose: API.Purpose
    private let runtime: WebRtcRuntime, key: FarwingCrypto.DeviceKey, connector: SessionConnector, options: SessionJSON.ConnectOptions, visit: String
    private var preferences: RemotePreferences
    private let permissions: PermissionGate
    private let collector = QosCollector()
    private let inbox: AsyncStream<ControllerEvent>, continuation: AsyncStream<ControllerEvent>.Continuation
    private var worker: Task<Void, Never>?, starter: Task<Void, Never>?, tasks: [Task<Void, Never>] = [], timer: Task<Void, Never>?
    private var admission: SessionAdmission?, connection: RTCPeerConnection?, observer: RtcObserver?, localAudio: RTCAudioTrack?, desktopAudio: RTCAudioTrack?
    private var qosMonitor: QosMonitor?, channels: [RTCDataChannelAdapter] = [], probes: [Int: FirstFrameProbe] = [:]
    private var remoteCandidates: [RealtimeJSON.Candidate] = [], mids: [String: Int] = [:], iceServers: [RealtimeJSON.IceServer] = []
    private var hostKey = "", sessionId: String?, attemptId = UUID().uuidString.lowercased(), generation: UInt64 = 0, localUfrag: String?
    private var linkReady = false, remoteSet = false, connected = false, disconnected = false, fppReady = false, focused = false, localTurn = false
    private var sawMedia = false, mediaEpoch = 0, stopping = false, forceRelay = false, desiredRelay = false, relayAllowed = false, microphoneWanted = false
    private var linkRevision: Int64?, waitPhase: SessionWait?, waitRevision = 0, recovery = SessionRecovery()
    private var audioFeedback = AudioFeedback()
    private var forwardReceiver: ForwardReceiver?, forwardLeg: ForwardLeg?, forwardJob: Task<Void, Never>?
    private var forwardGeneration: UInt32?, forwardSequence: UInt32 = 0, forwardingAllowed = true
    private var directTracks: [Int: RTCVideoTrack] = [:], unclaimedForwardLegs: [ForwardLeg] = []
    private let negotiations = AsyncMutex()
    private var relayNegotiation = RelayNegotiationPolicy()
    var videoCodecs: [SessionJSON.Codec] { runtime.decoders.map(\.codec) }
    private var pointerExpiry: Task<Void, Never>?, pointerRevision = 0
    private let ended = EventStream<Bool>(initial: false)

    init(runtime: WebRtcRuntime, key: FarwingCrypto.DeviceKey, connector: @escaping SessionConnector, options: SessionJSON.ConnectOptions, purpose: API.Purpose, visit: String, preferences: RemotePreferences, initialRelay: Bool = false) {
        self.runtime = runtime; self.key = key; self.connector = connector; self.options = options; self.purpose = purpose; self.visit = visit; self.preferences = preferences
        desiredRelay = initialRelay
        let transport = FppPeerTransport(clientVersion: "0.1.0"), gate = PermissionGate(), bulk = BulkTransfer(peer: transport)
        self.permissions = gate; self.transport = transport; self.bulk = bulk
        input = RemoteInputEngine(sink: PeerRemoteInputSink(peer: transport))
        clipboard = ClipboardEngine(peer: transport, bulk: bulk, allowed: { gate.contains(Caps.CLIPBOARD) })
        files = FileTransferEngine(peer: transport, bulk: bulk, allowed: { gate.contains(Caps.FILES) })
        annotation = AnnotationEngine(peer: transport); display = StreamDisplayController(peer: transport)
        var sink: AsyncStream<ControllerEvent>.Continuation!
        inbox = AsyncStream(bufferingPolicy: .bufferingNewest(1024)) { sink = $0 }; continuation = sink
    }
    private func post(_ event: ControllerEvent) {
        guard !stopping else { return }
        if case .dropped = continuation.yield(event) { Task { await stop(reason: "会话事件队列已满") } }
    }
    func start() {
        guard worker == nil else { return }
        worker = Task { [weak self] in
            guard let self else { return }
            for await event in inbox { if Task.isCancelled || stopping { return }; do { try await process(event) } catch { await stop(reason: userMessage(error)); return } }
        }
        starter = Task { [weak self] in
            guard let self else { return }
            do { try await open() } catch { if !Task.isCancelled { await stop(reason: userMessage(error)) } }
        }
    }
    private func open() async throws {
        try await bulk.start(); try await clipboard.start(); try await files.start(); try await annotation.start()
        for type in [FrameType.session, .audio, .permissions, .participants, .cursor, .pointer, .hostEvent] {
            _ = try await transport.on(type: type) { [weak self] frame in await self?.post(.frame(frame)) }
        }
        tasks.append(Task { for await value in transport.hello.stream() { post(.hello(value)) } })
        tasks.append(Task { for await value in transport.openChannels.stream() { post(.channels(value)) } })
        tasks.append(Task { for await value in transport.failures.stream() { post(.failure(value.code)) } })
        tasks.append(Task { for await value in runtime.audioEvents.stream() { post(.audio(value)) } })
        let opened = try await connector()
        guard !Task.isCancelled, !stopping else { await opened.signaling.close(); throw CancellationError() }
        admission = opened; sessionId = opened.sessionId
        let signals = opened.signaling.events.stream(), states = opened.signaling.state.stream()
        tasks.append(Task { for await value in signals { post(.signal(value)) } })
        tasks.append(Task { for await value in states { post(.link(value)) } })
        try await opened.signaling.connect()
        try Task.checkCancellation(); guard !stopping else { return }
        var start = try RealtimeJSON.Envelope.of(RealtimeType.SESSION_START, body: RealtimeJSON.SessionStart(attemptId: attemptId, options: options, purpose: purpose, visit: visit)); start.sid = sessionId
        let reply = try await opened.signaling.request(start)
        post(.started(try reply.body(RealtimeJSON.SessionStarted.self)))
    }
    private func process(_ event: ControllerEvent) async throws {
        switch event {
        case .started(let started): try await sessionStarted(started)
        case .signal(let envelope): try await signal(envelope)
        case .link(let status):
            switch status {
            case .ready(let revision):
                let restart = linkRevision != nil && linkRevision != revision; linkRevision = revision; linkReady = true
                if relayNegotiation.afterLink(remoteSet: remoteSet, revisionChanged: restart), connection != nil { try await negotiate(restart: true) }
            case .connecting, .reconnecting: linkReady = false
            case .closed: throw OperationError.closed
            }; await updateGate(); refreshState()
        case .hello(let hello):
            if let hello { peer.features = Set(hello.features.filter { $0.value > 0 }.keys); try await configureInput() }
            await updateChannels()
        case .channels: await updateChannels()
        case .frame(let frame): try await receive(frame)
        case .ice(let ice):
            if ice == .connected || ice == .completed { connected = true; disconnected = false }
            else if ice == .disconnected { connected = false; disconnected = true; resetMedia() }
            else if ice == .failed { let recoverNow = !disconnected; connected = false; disconnected = true; if recoverNow { try await recover(.ice) } }
            else if ice == .closed { throw OperationError.closed }
            await updateGate(); refreshState()
        case .connection(let state):
            switch state {
            case .connected: connected = true; disconnected = false
            case .disconnected: connected = false; disconnected = true; resetMedia()
            case .failed: let recoverNow = !disconnected; connected = false; disconnected = true; if recoverNow { try await recover(.ice) }
            case .closed: throw OperationError.closed
            case .new, .connecting: connected = false
            @unknown default: break
            }
            await updateGate(); refreshState()
        case .candidate(let candidate): try await sendCandidate(candidate)
        case .channel(let channel):
            guard !channels.contains(where: { $0.label == channel.label }) else { channel.close(); return }
            if [FppChannels.CONTROL, FppChannels.SESSION, FppChannels.BULK].contains(channel.label) { let adapter = RTCDataChannelAdapter(channel); channels.append(adapter); try await transport.attach(adapter) }
            else { channel.close() }
        case .track(let mid, let receiver): receivedTrack(mid: mid, receiver: receiver)
        case .firstFrame(let epoch): if epoch == mediaEpoch { sawMedia = true; refreshState() }
        case .timeout(let revision): if revision == waitRevision, let waitPhase { try await recover(waitPhase) }
        case .failure(let reason): throw AppFailure("控制通道异常（\(reason)）")
        case .audio(let event): await audioEvent(event)
        case .qos(let snapshot): qos = snapshot
        case .pointersExpired(let revision): if revision == pointerRevision { peer.pointers = [] }
        case .forwarded(let revision, let leg):
            if let leg { unclaimedForwardLegs.removeAll { $0 === leg } }
            guard revision == forwardGeneration, forwardingAllowed else { if let leg { await forwardReceiver?.drop(leg) }; return }
            let previous = forwardLeg; forwardLeg = leg
            leg?.onFailure = { [weak self, weak leg] in if let leg { self?.post(.forwardLost(leg)) } }
            publishMedia(); if let previous { await forwardReceiver?.drop(previous) }
            try await reportForward(revision, receiving: leg != nil, error: leg == nil ? "forwarding_failed" : "")
            if leg != nil { sawMedia = true; refreshState() }
        case .forwardLost(let leg):
            guard forwardLeg === leg else { return }; await cancelForward(); try await reportForward(leg.instruction.generation, receiving: false, error: "forwarding_connection_lost")
        }
    }
    private func signal(_ envelope: RealtimeJSON.Envelope) async throws {
        if let sid = envelope.sid, let sessionId, sid != sessionId { return }
        switch envelope.type {
        case RealtimeType.RTC_ANSWER:
            let answer = try envelope.body(RealtimeJSON.RtcDescription.self)
            guard answer.attemptId == attemptId, envelope.generation == generation, !remoteSet, let connection, let sessionId else { return }
            try SdpHelper.verify(answer.sdp, publicKey: hostKey, sid: sessionId, attempt: attemptId, pake: admission?.pakeKey)
            mids = SdpHelper.videoTracks(answer.sdp)
            try await connection.applyRemote(RTCSessionDescription(type: .answer, sdp: answer.sdp)); remoteSet = true
            for candidate in remoteCandidates { try await add(candidate) }; remoteCandidates.removeAll()
            for transceiver in connection.transceivers { receivedTrack(mid: transceiver.mid, receiver: transceiver.receiver) }
            refreshState()
            if relayNegotiation.afterAnswer(linkReady: linkReady) { try await negotiate(restart: true) }
        case RealtimeType.RTC_CANDIDATE:
            let message = try envelope.body(RealtimeJSON.RtcCandidate.self)
            guard message.attemptId == attemptId, envelope.generation == generation else { return }
            guard message.candidate.candidate.utf8.count <= Limits.MAX_CANDIDATE_BYTES else { throw WireError.limit("ICE candidate") }
            if remoteSet { try await add(message.candidate) }
            else { guard remoteCandidates.count < Limits.MAX_CANDIDATES else { throw WireError.limit("ICE candidates") }; remoteCandidates.append(message.candidate) }
        case RealtimeType.SESSION_PERMISSIONS: try await updatePermissions(Set(try envelope.body(RealtimeJSON.SessionPermissions.self).grants))
        case RealtimeType.SESSION_BUDGET: peer.budgetKbps = try envelope.body(RealtimeJSON.SessionBudget.self).budgetKbps
        case RealtimeType.SESSION_RELAYS:
            let relays = try envelope.body(RealtimeJSON.SessionRelays.self); iceServers = relays.iceServers; try updateRelay(relays.relay)
            if let allowed = relays.forward { forwardingAllowed = allowed; if !allowed { await cancelForward() } }
            if connection != nil, relayNegotiation.changed(remoteSet: remoteSet, linkReady: linkReady) { try await negotiate(restart: true) }
        case RealtimeType.SESSION_END, RealtimeType.SESSION_ENDED: await stop(reason: "远端已结束连接")
        default: break
        }
    }
    private func sessionStarted(_ started: RealtimeJSON.SessionStarted) async throws {
        guard connection == nil, let admission else { return }
        guard sessionId == nil || sessionId == started.sessionId else { throw AppFailure("会话标识不匹配") }
        try SdpHelper.verifyIdentity(deviceId: started.host.deviceId, publicKey: started.host.publicKey, expected: admission.expectedHostId)
        guard admission.expectedPublicKey == nil || admission.expectedPublicKey == started.host.publicKey else { throw AppFailure("远端设备公钥发生变化") }
        hostDeviceId = started.host.deviceId
        hostKey = started.host.publicKey; sessionId = started.sessionId; iceServers = started.iceServers; forceRelay = started.forceRelay
        if let api = admission.forwardingApi { forwardReceiver = ForwardReceiver(runtime: runtime, api: api) }
        try updateRelay(started.relay); try await updatePermissions(Set(started.grants)); try makePeer(); try await negotiate(restart: false)
    }
    private func configuration(relayOnly: Bool? = nil) -> RTCConfiguration {
        let value = RTCConfiguration(); value.sdpSemantics = .unifiedPlan; value.bundlePolicy = .maxBundle; value.rtcpMuxPolicy = .require
        value.iceServers = iceServers.map { RTCIceServer(urlStrings: $0.urls, username: $0.username, credential: $0.credential) }
        value.iceTransportPolicy = (relayOnly ?? (forceRelay || desiredRelay)) ? .relay : .all; value.continualGatheringPolicy = .gatherContinually; return value
    }
    private func makePeer() throws {
        let sink = continuation
        let observer = RtcObserver { event in if case .dropped = sink.yield(event) { sink.yield(.failure("event_overflow")) } }; self.observer = observer
        guard let pc = runtime.factory.peerConnection(with: configuration(), constraints: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil), delegate: observer) else { throw AppFailure("无法创建 WebRTC 连接") }
        connection = pc; collector.bind(pc)
        let track = runtime.factory.audioTrack(withTrackId: "audio_0"); track.isEnabled = false; localAudio = track
        let audioInit = RTCRtpTransceiverInit(); audioInit.direction = .sendRecv; audioInit.streamIds = ["audio_0"]
        guard pc.addTransceiver(with: track, init: audioInit) != nil else { throw AppFailure("无法创建音频通道") }
        if !options.decoders.isEmpty {
            let codecs = runtime.factory.rtpReceiverCapabilities(forKind: "video").codecs.filter { codec in
                guard let kind = DecoderCapabilities.receiveCodec(codec.name, parameters: codec.parameters) else { return codec.name.lowercased() == "rtx" }
                return allowedCodecs.contains(kind == .h264 ? "H264" : "AV1")
            }
            for _ in 0..<5 { let config = RTCRtpTransceiverInit(); config.direction = .recvOnly; guard let video = pc.addTransceiver(of: .video, init: config) else { throw AppFailure("无法创建视频通道") }; video.setCodecPreferences(codecs) }
        }
        let listen = RTCRtpTransceiverInit(); listen.direction = .recvOnly; _ = pc.addTransceiver(of: .audio, init: listen)
        for label in [FppChannels.CONTROL, FppChannels.SESSION, FppChannels.BULK] {
            let config = RTCDataChannelConfiguration(); config.isOrdered = true
            guard let channel = pc.dataChannel(forLabel: label, configuration: config) else { throw AppFailure("无法创建数据通道") }; post(.channel(channel))
        }
        let collector = self.collector, transport = self.transport
        let monitor = QosMonitor(sample: { try await collector.sample() }, publish: { stats in try await transport.send(type: .session, message: Fpp.SessionMessage(body: .receiverStats(stats))) }, activeMid: { collector.snapshotContext().0 }, renderedFrames: { collector.snapshotContext().1 }, mobile: { collector.snapshotContext().2 })
        qosMonitor = monitor; tasks.append(Task { await monitor.start(); for await sample in monitor.snapshot.stream() { post(.qos(sample)) } })
    }
    private var allowedCodecs: Set<String> { Set(options.decoders.map { $0.codec == .h264 ? "H264" : "AV1" }) }
    private func negotiate(restart: Bool) async throws {
        try await negotiations.withLock { try await self.negotiateSerial(restart: restart) }
    }
    private func negotiateSerial(restart: Bool) async throws {
        guard !stopping else { throw CancellationError() }
        guard let connection, let sessionId, let admission else { return }
        guard linkReady else { refreshState(); return }
        relayNegotiation.began()
        let relayOnly = forceRelay || desiredRelay
        generation += 1; remoteSet = false; remoteCandidates.removeAll(); if restart { resetMedia() }
        guard connection.setConfiguration(configuration(relayOnly: relayOnly)) else { throw AppFailure("无法更新 ICE 配置") }
        if connection.signalingState == .haveLocalOffer { try await connection.applyLocal(RTCSessionDescription(type: .rollback, sdp: "")) }
        let offer = try await connection.offer(restart: restart)
        try Task.checkCancellation(); guard !stopping else { throw CancellationError() }
        let filtered = try SdpHelper.filterVideoOffer(SdpHelper.opusStereo(offer.sdp), allowed: allowedCodecs)
        guard SdpHelper.audioHasSsrc(filtered) else { throw AppFailure("WebRTC 音频协商缺少 SSRC") }
        try await connection.applyLocal(RTCSessionDescription(type: .offer, sdp: filtered))
        try Task.checkCancellation(); guard !stopping else { throw CancellationError() }
        guard let local = connection.localDescription?.sdp else { throw OperationError.unavailable }; localUfrag = SdpHelper.ufrag(local)
        let signed = try SdpHelper.signed(SdpHelper.withoutAv1Level(local), key: key, sid: sessionId, attempt: attemptId, pake: admission.pakeKey)
        var envelope = try RealtimeJSON.Envelope.of(RealtimeType.RTC_OFFER, body: RealtimeJSON.RtcDescription(attemptId: attemptId, restart: restart, network: relayOnly ? IceNetwork.RELAY : IceNetwork.ALL, sdp: signed))
        envelope.sid = sessionId; envelope.generation = generation; try await admission.signaling.send(envelope); refreshState()
    }
    private func sendCandidate(_ candidate: RTCIceCandidate) async throws {
        guard let sessionId, let admission, generation > 0 else { return }
        let fragments = candidate.sdp.components(separatedBy: " "), ufragIndex = fragments.firstIndex(of: "ufrag")
        let ufrag = ufragIndex.flatMap { $0 + 1 < fragments.count ? fragments[$0 + 1] : nil }
        let value = RealtimeJSON.Candidate(candidate: candidate.sdp, sdpMid: candidate.sdpMid, sdpMlineIndex: Int(candidate.sdpMLineIndex), usernameFragment: ufrag)
        guard SdpHelper.canTrickle(value, localUfrag: localUfrag, relayOnly: forceRelay || desiredRelay) else { return }
        var frame = try RealtimeJSON.Envelope.of(RealtimeType.RTC_CANDIDATE, body: RealtimeJSON.RtcCandidate(attemptId: attemptId, candidate: value)); frame.sid = sessionId; frame.generation = generation
        try await admission.signaling.send(frame)
    }
    private func add(_ candidate: RealtimeJSON.Candidate) async throws {
        guard let connection, let index = Int32(exactly: candidate.sdpMlineIndex ?? 0), index >= 0 else { throw WireError.malformed("ICE m-line") }
        try await connection.addCandidate(RTCIceCandidate(sdp: candidate.candidate, sdpMLineIndex: index, sdpMid: candidate.sdpMid))
    }
    private func receivedTrack(mid explicitMid: String?, receiver: RTCRtpReceiver) {
        guard let connection, let track = receiver.track else { return }
        let transceivers = connection.transceivers
        let matched = transceivers.first { $0.receiver.receiverId == receiver.receiverId || $0.receiver.track?.trackId == track.trackId }
        let mid = (explicitMid?.isEmpty == false ? explicitMid : nil) ?? matched?.mid
        if let audio = track as? RTCAudioTrack {
            let firstAudioId = transceivers.first?.receiver.receiverId
            if desktopAudio == nil || mid == "0" || (firstAudioId != nil && firstAudioId == receiver.receiverId) { desktopAudio = audio }
            audio.isEnabled = audio.trackId == desktopAudio?.trackId && forwardLeg?.audio == nil && peer.permissions.contains(Caps.AUDIO) && !peer.desktopAudioMuted
            if audio.isEnabled { try? runtime.acquireAudio() }; return
        }
        guard let videoTrack = track as? RTCVideoTrack else { return }
        let videoSlot = transceivers.filter { $0.mediaType == .video }.firstIndex { $0.receiver.receiverId == receiver.receiverId || $0.receiver.track?.trackId == videoTrack.trackId }
        let index = mid.flatMap { mids[$0] } ?? Int(videoTrack.trackId.replacingOccurrences(of: "video_", with: "")) ?? videoSlot
        guard let index, (0..<5).contains(index), directTracks[index]?.trackId != videoTrack.trackId else { return }
        if let old = directTracks[index], let probe = probes[index] { old.remove(probe) }
        let sink = continuation, probe = FirstFrameProbe { epoch in sink.yield(.firstFrame(epoch)) }; probe.arm(mediaEpoch)
        probes[index] = probe; directTracks[index] = videoTrack; videoTrack.add(probe); publishMedia()
    }
    private func receive(_ frame: FppFrame) async throws {
        switch frame.frameType {
        case .session:
            switch try Fpp.SessionMessage.decode(frame.body).body {
            case .displays(let value): peer.displays = value; publishMedia()
            case .stream(let value): peer.stream = value
            case .microphone(let value):
                peer.microphone = value
                if value.state == 3 && microphoneWanted { microphoneWanted = false; feedback = "远端麦克风设备发生变化，已关闭麦克风" }
                updateMicrophone()
            case .forward(let value): try await follow(value)
            default: if frame.requestId != 0 && !frame.isResponse { try await transport.reject(request: frame, code: PeerErrorCode.UNSUPPORTED) }
            }
        case .audio: if case .state(let value) = try Fpp.AudioMessage.decode(frame.body).body { peer.audio = value }
        case .permissions: try await updatePermissions(Set(Fpp.Permissions.decode(frame.body).grants))
        case .participants:
            let value = try Fpp.Participants.decode(frame.body); peer.participants = value
            localTurn = value.participants.first { $0.you }.map { $0.id == value.controlling } ?? false; await updateGate()
        case .cursor:
            let value = try Fpp.CursorMessage.decode(frame.body)
            if value.pointers || !value.participants.isEmpty {
                peer.pointers = value.participants; pointerExpiry?.cancel(); pointerRevision += 1
                let revision = pointerRevision; pointerExpiry = Task { try? await sleepMilliseconds(3_000); if !Task.isCancelled { post(.pointersExpired(revision)) } }
            } else { peer.cursor = value.shape }
        case .pointer: peer.pointer = try Fpp.Pointer.decode(frame.body)
        case .hostEvent: hostEvents.emit(try Fpp.HostEvent.decode(frame.body))
        default: break
        }; refreshState()
    }
    private func updatePermissions(_ grants: Set<String>) async throws {
        let old = peer.permissions; peer.permissions = grants; permissions.replace(grants)
        if old.contains(Caps.CLIPBOARD) && !grants.contains(Caps.CLIPBOARD) { await clipboard.permissionLost() }
        if old.contains(Caps.FILES) && !grants.contains(Caps.FILES) { await files.cancelAll() }
        if !grants.contains(Caps.MICROPHONE) { microphoneWanted = false }; updateMicrophone()
        if !grants.contains(Caps.VIEW) { await cancelForward() }; publishMedia()
        await updateGate()
    }
    private func configureInput() async throws { try await input.configure(mode: preferences.mode(), features: peer.features, substitutions: preferences.substitutions(), tabletTouch: preferences.tabletTouch) }
    private func updateChannels() async { fppReady = transport.hello.value.flatMap { $0 } != nil && (transport.openChannels.value ?? []).contains(FppChannels.SESSION); await updateGate(); refreshState() }
    private func updateGate() async {
        controlReady = connected && linkReady && fppReady && peer.permissions.contains(Caps.CONTROL)
        peer.controlHeld = localTurn && peer.permissions.contains(Caps.CONTROL)
        try? await input.setControl(controlReady && peer.controlHeld && focused && !stopping)
    }
    func setInputFocus(_ focused: Bool) async { self.focused = focused; await updateGate() }
    func updatePreferences(_ value: RemotePreferences) async throws { preferences = value; try await configureInput() }
    func renderedFrames(_ count: Int64?) { collector.renderedFrames(count) }
    var usingCellular: Bool { collector.snapshotContext().2 }
    func requestControl(_ take: Bool, automatic: Bool = false, ask: Bool = false) async throws {
        if !take { localTurn = false; await updateGate() }
        try await display.turn(take, automatic: automatic, ask: ask); localTurn = take; await updateGate()
    }
    func setDesktopAudioMuted(_ muted: Bool) { peer.desktopAudioMuted = muted; publishMedia() }
    func ensureAudioSessionForPiP() { try? runtime.acquireAudio() }
    func setMicrophone(_ enabled: Bool) async throws {
        guard !stopping else { throw CancellationError() }
        if enabled {
            guard peer.permissions.contains(Caps.MICROPHONE), await runtime.requestMicrophonePermission() else { throw AppFailure("麦克风权限未开启") }
            // Permission UI may outlive this session, or the host may revoke permission meanwhile.
            guard !stopping else { throw CancellationError() }
            guard peer.permissions.contains(Caps.MICROPHONE) else { throw AppFailure("远端已收回麦克风权限") }
            try runtime.acquireAudio()
        }
        microphoneWanted = enabled; if !enabled { updateMicrophone() }
        do { try await display.microphone(enabled); if !stopping { updateMicrophone() } }
        catch { if !stopping { microphoneWanted = false; updateMicrophone() }; throw error }
    }
    private func updateMicrophone() {
        let enabled = microphoneWanted && peer.permissions.contains(Caps.MICROPHONE) && peer.microphone?.state == 1
        peer.microphoneOn = enabled; localAudio?.isEnabled = enabled; runtime.setMicrophoneWanted(enabled)
    }
    private func audioEvent(_ event: AudioRuntimeEvent) async {
        if event == .recordError && !microphoneWanted { return }
        let message = audioFeedback.accept(event, microphoneWanted: microphoneWanted, now: ProcessInfo.processInfo.systemUptime)
        if event == .recordError && microphoneWanted { microphoneWanted = false; updateMicrophone(); try? await display.microphone(false) }
        if let message { feedback = message }
    }
    private func updateRelay(_ access: RealtimeJSON.RelayAccess) throws {
        let turn = iceServers.contains { $0.urls.contains { $0.lowercased().hasPrefix("turn:") || $0.lowercased().hasPrefix("turns:") } }
        guard !forceRelay || turn else { throw AppFailure("服务器要求中转，但没有可用的中转节点") }
        relayAllowed = access.allowed && turn; peer.canForceRelay = relayAllowed && !forceRelay
        if !relayAllowed && !forceRelay { desiredRelay = false }; peer.relayOnly = forceRelay || desiredRelay
    }
    func setRelayOnly(_ enabled: Bool) async throws {
        guard peer.canForceRelay || !enabled else { throw AppFailure("当前会话无法切换中转") }
        desiredRelay = enabled; peer.relayOnly = forceRelay || desiredRelay
        if relayNegotiation.changed(remoteSet: remoteSet, linkReady: linkReady) { try await negotiate(restart: true) }
    }
    func reconnect() async throws { recovery = SessionRecovery(); try await negotiate(restart: true) }
    private func resetMedia() { mediaEpoch += 1; sawMedia = forwardLeg != nil; for probe in probes.values { probe.arm(mediaEpoch) } }
    private func follow(_ instruction: Fpp.Forward) async throws {
        guard forwardGeneration != instruction.generation else { return }; forwardGeneration = instruction.generation; forwardJob?.cancel()
        if instruction.room.isEmpty { await cancelForward(); return }
        guard forwardingAllowed, let receiver = forwardReceiver, instruction.mode == "compatible", !options.e2eeOnly else {
            await cancelForward(); try await reportForward(instruction.generation, receiving: false, error: instruction.mode == "e2ee" ? "encoded_transform_unavailable" : "forwarding_unavailable"); return
        }
        forwardSequence &+= 1; let number = forwardSequence, ice = iceServers, relay = peer.relayOnly
        forwardJob = Task {
            do {
                let leg = try await receiver.join(instruction, number: number, ice: ice, relay: relay)
                guard !Task.isCancelled, !stopping else { await receiver.drop(leg); return }
                unclaimedForwardLegs.append(leg); post(.forwarded(instruction.generation, leg))
            } catch { if !Task.isCancelled { post(.forwarded(instruction.generation, nil)) } }
        }
    }
    private func reportForward(_ revision: UInt32, receiving: Bool, error: String) async throws {
        try await transport.send(type: .session, message: Fpp.SessionMessage(body: .forwardStatus(Fpp.ForwardStatus(generation: revision, receiving: receiving, error: error))), channel: FppChannels.CONTROL)
    }
    private func cancelForward() async {
        forwardJob?.cancel(); forwardJob = nil
        let old = forwardLeg; forwardLeg = nil; publishMedia(); if let old { resetMedia(); refreshState(); await forwardReceiver?.drop(old) }
    }
    private func publishMedia() {
        video = directTracks.merging(forwardLeg?.tracks ?? [:]) { _, next in next }; peer.forwardedMedia = forwardLeg != nil
        let audible = peer.permissions.contains(Caps.AUDIO) && !peer.desktopAudioMuted
        desktopAudio?.isEnabled = forwardLeg?.audio == nil && audible; forwardLeg?.audio?.isEnabled = audible
        if audible { try? runtime.acquireAudio() }
        collector.bind(forwardLeg?.connection ?? connection)
        let activeTrack = peer.displays.flatMap { displays in displays.displays.first { $0.id == displays.active }?.track }.map(Int.init) ?? 0
        collector.activeMid(forwardLeg == nil ? mids.first { $0.value == activeTrack }?.key : nil)
    }
    private func refreshState() {
        guard generation > 0, !stopping else { return }
        let wait = recovery.waiting(link: linkReady, answer: remoteSet, connected: connected, disconnected: disconnected, channels: fppReady, videoPending: !options.decoders.isEmpty && peer.permissions.contains(Caps.VIEW) && !sawMedia)
        switch wait {
        case .signaling, .disconnected: state = .reconnecting
        case .answer: state = .negotiating
        case .ice: state = .connectingTransport
        case .channels: state = .openingChannels
        case .video: state = .waitingMedia
        case nil: if state != .playing { recovery.playing() }; state = .playing
        }
        if wait != waitPhase { setWait(wait) }
    }
    private func setWait(_ wait: SessionWait?) {
        timer?.cancel(); waitPhase = wait; waitRevision += 1
        if let wait { let revision = waitRevision; timer = Task { try? await sleepMilliseconds(wait.timeout); if !Task.isCancelled { post(.timeout(revision)) } } }
    }
    private func recover(_ wait: SessionWait) async throws {
        let canCodec = allowedCodecs.contains("H264") && qos.codec?.uppercased() != "H264" && options.stream?.codec != .h264
        let action = recovery.next(wait, inbound: (qos.videoPacketsReceived ?? 0) > 0, canSwitchCodec: canCodec, canRelay: peer.canForceRelay && !peer.relayOnly)
        recovery.started(action)
        switch action {
        case .codec: state = .switchingCodec; try await display.stream(Fpp.StreamRequest(chroma444: false, hdr: false, codec: Fpp.Codec.h264.rawValue)); resetMedia(); setWait(.video)
        case .relay: desiredRelay = true; peer.relayOnly = true; try await negotiate(restart: true); setWait(.answer)
        case .ice: try await negotiate(restart: true); setWait(.answer)
        case .end: throw AppFailure("连接未能恢复，请重新连接或调整画质")
        }
    }
    func stop(reason: String = "连接已断开") async {
        if stopping { for await complete in ended.stream() { if complete { return } }; return }
        stopping = true; controlReady = false; permissions.replace([])
        starter?.cancel(); timer?.cancel(); pointerExpiry?.cancel(); tasks.forEach { $0.cancel() }; tasks.removeAll()
        let joining = forwardJob; joining?.cancel(); await joining?.value; await cancelForward()
        for leg in unclaimedForwardLegs { await forwardReceiver?.drop(leg) }; unclaimedForwardLegs.removeAll()
        await input.close(); microphoneWanted = false; updateMicrophone()
        if let admission, let sessionId { _ = try? await withTimeout(1_000) { await admission.signaling.leave(sessionId, reason: reason) } }
        await annotation.close(); await clipboard.close(); await files.close(); await bulk.close(); await qosMonitor?.close(); await transport.close(); await admission?.signaling.close()
        for (index, track) in directTracks { if let probe = probes[index] { track.remove(probe) } }; probes.removeAll(); directTracks.removeAll(); video.removeAll()
        collector.bind(nil); connection?.close(); connection = nil; desktopAudio = nil; localAudio = nil; channels.removeAll(); observer = nil; runtime.releaseAudio()
        continuation.finish(); worker?.cancel(); worker = nil; hostEvents.finish(); state = .ended(reason); ended.emit(true); ended.finish()
    }
}
