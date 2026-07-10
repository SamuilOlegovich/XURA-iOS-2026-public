import SwiftUI
import CoreText

@main
struct XURAApp: App {
    @State private var coordinator  = AppCoordinator()
    @State private var langManager  = LanguageManager()
    @Environment(\.scenePhase) private var scenePhase

    @State private var backgroundedAt: Date? = nil
    @State private var showPrivacy          = false

    init() {
        registerFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(coordinator)
                .environment(langManager)
                .environment(\.locale, langManager.locale)
                .preferredColorScheme(.dark)
                .overlay {
                    if showPrivacy {
                        privacyOverlay
                    }
                }
                .onChange(of: scenePhase, handlePhase)
        }
    }

    // MARK: - Privacy overlay (app switcher)

    private var privacyOverlay: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            XuraLogo()
        }
        .ignoresSafeArea()
    }

    // MARK: - Scene phase handling

    private func handlePhase(_ _old: ScenePhase, _ phase: ScenePhase) {
        switch phase {
        case .inactive:
            if coordinator.root == .main {
                showPrivacy = true
            }
        case .background:
            if coordinator.root == .main {
                showPrivacy = true
                if backgroundedAt == nil { backgroundedAt = Date() }
            }
        case .active:
            defer { showPrivacy = false }
            guard let bg = backgroundedAt else { return }
            backgroundedAt = nil
            guard coordinator.root == .main else { return }
            let elapsed = Date().timeIntervalSince(bg)
            if elapsed >= TimeInterval(UserPrefs.lockTimeout) {
                coordinator.lock()
            }
        @unknown default:
            break
        }
    }

    // MARK: - Fonts

    private func registerFonts() {
        let names = ["Montserrat-Regular", "Montserrat-Bold", "Montserrat-SemiBold", "Montserrat-Medium"]
        for name in names {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
