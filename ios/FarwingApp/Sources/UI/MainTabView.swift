import SwiftUI
import FarwingProtocol

@MainActor struct MainTabView: View {
    @EnvironmentObject private var repository: FarwingRepository
    @State private var selection = 0
    @State private var initialized = false
    var body: some View {
        TabView(selection: $selection) {
            NavigationStack { DevicesView() }.tabItem { Label("我的设备", systemImage: selection == 0 ? "rectangle.fill.on.rectangle.fill" : "rectangle.on.rectangle") }.tag(0)
            NavigationStack { AssistView() }.tabItem { Label("远程协助", systemImage: selection == 1 ? "person.2.fill" : "person.2") }.tag(1)
            NavigationStack { LanView() }.tabItem { Label("局域网", systemImage: selection == 2 ? "globe.asia.australia.fill" : "globe.asia.australia") }.tag(2)
            NavigationStack { ProfileView() }.tabItem { Label("我的", systemImage: selection == 3 ? "person.crop.circle.fill" : "person.crop.circle") }.tag(3)
        }
        .tint(FarwingTheme.primary).toolbarBackground(FarwingTheme.card, for: .tabBar).toolbarBackground(.visible, for: .tabBar)
        .onAppear { if !initialized { selection = repository.preferences.lanOnly ? 2 : (repository.account ? 0 : 1); initialized = true } }
    }
}
