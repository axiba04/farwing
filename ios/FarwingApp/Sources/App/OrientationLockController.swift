import UIKit

@MainActor final class OrientationLockController {
    static let shared = OrientationLockController()
    private(set) var mask: UIInterfaceOrientationMask = UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
    private var revision = 0
    static func defaultMask(tablet: Bool) -> UIInterfaceOrientationMask { tablet ? .all : .allButUpsideDown }
    func toggle(error: @escaping (String) -> Void) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }) else { return }
        let previous = mask; mask = scene.interfaceOrientation.isLandscape ? .portrait : .landscapeRight; revision += 1
        let generation = revision
        invalidate(scene)
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { [weak self] _ in Task { @MainActor in
            guard let self, generation == self.revision else { return }; self.mask = previous; self.invalidate(scene); error("当前窗口无法旋转，请退出分屏后重试")
        } }
    }
    func restore() {
        revision += 1; mask = Self.defaultMask(tablet: UIDevice.current.userInterfaceIdiom == .pad)
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) { invalidate(scene) }
    }
    private func invalidate(_ scene: UIWindowScene) {
        func visit(_ controller: UIViewController?) { guard let controller else { return }; controller.setNeedsUpdateOfSupportedInterfaceOrientations(); for child in controller.children { visit(child) }; visit(controller.presentedViewController) }
        scene.windows.forEach { visit($0.rootViewController) }
    }
}
@MainActor final class FarwingAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask { OrientationLockController.shared.mask }
}
