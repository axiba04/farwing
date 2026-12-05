import Foundation
import WebRTC
import FarwingSessionCore

final class RTCDataChannelAdapter: NSObject, PeerDataChannel, RTCDataChannelDelegate, @unchecked Sendable {
    private let channel: RTCDataChannel
    private let lock = NSLock()
    private var stateChanged: (@Sendable () -> Void)?
    private var received: (@Sendable (Data) -> Void)?
    init(_ channel: RTCDataChannel) { self.channel = channel; super.init(); channel.delegate = self }
    var label: String { channel.label }
    // The native channel proxies these operations to its signaling queue. Never hold our
    // callback lock across a native call: that queue can synchronously invoke the delegate.
    var isOpen: Bool { channel.readyState == .open }
    var bufferedBytes: Int64 { Int64(clamping: channel.bufferedAmount) }
    func send(_ bytes: Data) -> Bool { channel.sendData(RTCDataBuffer(data: bytes, isBinary: true)) }
    func observe(onState: @escaping @Sendable () -> Void, onBinary: @escaping @Sendable (Data) -> Void) {
        lock.lock(); stateChanged = onState; received = onBinary; lock.unlock(); onState()
    }
    func close() { lock.lock(); stateChanged = nil; received = nil; lock.unlock(); channel.delegate = nil; channel.close() }
    func dataChannelDidChangeState(_ dataChannel: RTCDataChannel) { lock.lock(); let callback = stateChanged; lock.unlock(); callback?() }
    func dataChannel(_ dataChannel: RTCDataChannel, didReceiveMessageWith buffer: RTCDataBuffer) {
        guard buffer.isBinary else { return }; lock.lock(); let callback = received; lock.unlock(); callback?(buffer.data)
    }
}
