import SwiftUI

struct MainTabView: View {
    @Environment(AppCoordinator.self) private var coordinator
    var body: some View {
        @Bindable var coordinator = coordinator
        TabView(selection: $coordinator.selectedTab) {
            WalletView()
                .tabItem {
                    Label("Wallet", systemImage: coordinator.selectedTab == 0 ? "wallet.bifold.fill" : "wallet.bifold")
                }
                .tag(0)

            SelectGameView()
                .tabItem {
                    Label("Games", systemImage: coordinator.selectedTab == 1 ? "gamecontroller.fill" : "gamecontroller")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: coordinator.selectedTab == 2 ? "gearshape.fill" : "gearshape")
                }
                .tag(2)
        }
        .tint(.xuraCyan)
        .toolbarBackground(Color.xuraSurface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .onChange(of: coordinator.selectedTab) { UiSoundPlayer.shared.play(.tap) }
    }
}

#Preview {
    MainTabView()
        .environment(AppCoordinator())
}
