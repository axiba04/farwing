import Foundation
import WebRTC

/// Native delegate callbacks can arrive on multiple WebRTC queues. AsyncStream serializes their delivery.
final class RtcObserver: NSObject, RTCPeerConnectionDelegate {
    let callback: (ControllerEvent) -> Void
    init(_ callback: @escaping (ControllerEvent) -> Void) { self.callback = callback }
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
    func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) { callback(.ice(newState)) }
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCPeerConnectionState) { callback(.connection(newState)) }
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) { callback(.candidate(candidate)) }
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) { callback(.channel(dataChannel)) }
    func peerConnection(_ peerConnection: RTCPeerConnection, didStartReceivingOn transceiver: RTCRtpTransceiver) { callback(.track(transceiver.mid, transceiver.receiver)) }
    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd rtpReceiver: RTCRtpReceiver, streams: [RTCMediaStream]) { callback(.track(nil, rtpReceiver)) }
}
final class FirstFrameProbe: NSObject, RTCVideoRenderer {
    private let lock = NSLock()
    private var epoch = 0, sent = false
    let callback: (Int) -> Void
    init(_ callback: @escaping (Int) -> Void) { self.callback = callback }
    func arm(_ value: Int) { lock.lock(); epoch = value; sent = false; lock.unlock() }
    func setSize(_ size: CGSize) {}
    func renderFrame(_ frame: RTCVideoFrame?) {
        guard frame != nil else { return }
        lock.lock(); guard !sent else { lock.unlock(); return }; sent = true; let value = epoch; lock.unlock(); callback(value)
    }
}
