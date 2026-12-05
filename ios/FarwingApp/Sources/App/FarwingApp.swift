import SwiftUI

@MainActor final class AppBootstrap: ObservableObject {
    @Published var container: AppContainer?
    @Published var failure: String?
    init() { load() }
    func load() { do { container = try AppContainer(); failure = nil } catch { failure = userMessage(error) } }
}
@main @MainActor struct FarwingApp: App {
    @UIApplicationDelegateAdaptor(FarwingAppDelegate.self) private var delegate
    @StateObject private var bootstrap = AppBootstrap()
    var body: some Scene {
        WindowGroup {
            if let app = bootstrap.container {
                AppRootView().environmentObject(app).environmentObject(app.repository).environmentObject(app.sessions).tint(FarwingTheme.primary)
            } else {
                VStack(spacing: 20) { Image(systemName: "lock.shield").font(.largeTitle); Text(bootstrap.failure ?? "正在打开 Farwing…"); Button("重试") { bootstrap.load() } }.padding()
            }
        }
    }
}
@MainActor struct AppRootView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var sessions: SessionCoordinator
    var body: some View {
        Group {
            switch startupRoute(repository.preferences) {
            case .server: NavigationStack { ServerSetupView() }
            case .login: NavigationStack { LoginView() }
            case .home: MainTabView()
            }
        }
        .overlay(alignment: .top) {
            if let remote = sessions.current, !sessions.isPresented {
                Button { sessions.resume() } label: { Label("返回远控 · " + remote.title, systemImage: "arrow.up.right.square").font(.caption.bold()).padding(12).background(FarwingTheme.primary).foregroundColor(.white).clipShape(Capsule()) }.padding(.top, 8)
            }
        }
        .fullScreenCover(item: Binding(get: { sessions.isPresented ? sessions.current : nil }, set: { value in if value == nil && sessions.isPresented { Task { await sessions.stop() } } })) { remote in
            SessionScreenView(remote: remote).environmentObject(app).environmentObject(app.repository).environmentObject(sessions).interactiveDismissDisabled()
        }
        .alert(item: Binding(get: { sessions.current == nil || !sessions.isPresented ? app.notice : nil }, set: { app.notice = $0 })) { notice in Alert(title: Text("Farwing"), message: Text(notice.message), dismissButton: .default(Text("知道了"))) }
    }
}
