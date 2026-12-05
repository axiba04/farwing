import Foundation
import Combine
import GameController
import FarwingSessionCore

@MainActor final class SessionPeripherals: ObservableObject {
    @Published private(set) var keyboards: [String] = []
    @Published private(set) var mice: [String] = []
    private var observers: [NSObjectProtocol] = []
    private var devices: [GCMouse] = []
    private weak var model: SessionViewModel?
    func start(_ model: SessionViewModel) {
        self.model = model
        for name in [Notification.Name.GCKeyboardDidConnect, .GCKeyboardDidDisconnect, .GCMouseDidConnect, .GCMouseDidDisconnect] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.refresh() } })
        }; refresh()
    }
    var capturing: Bool { model?.preferences.immersiveMouse == true && model?.gesturesEnabled == true && !devices.isEmpty }
    private func refresh() {
        release(); devices = GCMouse.mice()
        keyboards = GCKeyboard.coalesced.map { [$0.vendorName ?? "外接键盘"] } ?? []
        mice = devices.map { $0.vendorName ?? "外接鼠标 / 触控板" }
        for device in devices {
            device.handlerQueue = .main
            guard let input = device.mouseInput else { continue }
            input.mouseMovedHandler = { [weak self] _, dx, dy in Task { @MainActor in
                guard let self, self.capturing, let model = self.model, let box = model.viewport else { return }
                let sensitivity = model.preferences.mouseSensitivity
                model.inputQueue.send { try await $0.hardwarePointer(dx: Double(dx), dy: -Double(dy), viewport: box, sensitivity: sensitivity) }
            } }
            // Buttons and scrolling stay on GestureSurface's UIKit hit-tested path.
            // A click on the toolbar must never also become a remote desktop click.
        }
    }
    private func release() {
        for device in devices { device.mouseInput?.mouseMovedHandler = nil }
    }
    func stop() { observers.forEach(NotificationCenter.default.removeObserver); observers.removeAll(); release(); devices.removeAll(); model = nil }
}
