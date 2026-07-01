import SwiftUI

struct MainTabView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            WalletView()
                .tabItem {
                    Label("Wallet", systemImage: selectedTab == 0 ? "wallet.bifold.fill" : "wallet.bifold")
                }
                .tag(0)

            SelectGameView()
                .tabItem {
                    Label("Games", systemImage: selectedTab == 1 ? "gamecontroller.fill" : "gamecontroller")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: selectedTab == 2 ? "gearshape.fill" : "gearshape")
                }
                .tag(2)
        }
        .tint(.xuraCyan)
        .toolbarBackground(Color.xuraSurface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

#Preview {
    MainTabView()
        .environment(AppCoordinator())
}
