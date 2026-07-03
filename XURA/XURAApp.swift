 import SwiftUI
import CoreText

@main
struct XURAApp: App {
    @State private var coordinator = AppCoordinator()

    init() {
        registerFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(coordinator)
                .preferredColorScheme(.dark)
        }
    }

    private func registerFonts() {
        let names = ["Montserrat-Regular", "Montserrat-Bold", "Montserrat-SemiBold", "Montserrat-Medium"]
        for name in names {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
