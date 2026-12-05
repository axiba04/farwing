/// Coalesces relay updates until the outstanding answer (or signaling link) is ready.
struct RelayNegotiationPolicy {
    private(set) var dirty = false
    mutating func changed(remoteSet: Bool, linkReady: Bool) -> Bool { dirty = true; return remoteSet && linkReady }
    mutating func began() { dirty = false }
    func afterAnswer(linkReady: Bool) -> Bool { dirty && linkReady }
    func afterLink(remoteSet: Bool, revisionChanged: Bool) -> Bool { revisionChanged || (dirty && remoteSet) }
}
