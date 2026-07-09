import SwiftUI

private struct Language: Identifiable {
    let id: String   // locale code
    let name: String
    let flag: String
}

private let languages: [Language] = [
    Language(id: "en", name: "English",    flag: "🇬🇧"),
    Language(id: "ru", name: "Русский",    flag: "🇷🇺"),
    Language(id: "zh", name: "中文",        flag: "🇨🇳"),
    Language(id: "hi", name: "हिन्दी",     flag: "🇮🇳"),
    Language(id: "es", name: "Español",    flag: "🇪🇸"),
    Language(id: "fr", name: "Français",   flag: "🇫🇷"),
    Language(id: "de", name: "Deutsch",    flag: "🇩🇪"),
    Language(id: "ar", name: "العربية",   flag: "🇸🇦"),
    Language(id: "pt", name: "Português",  flag: "🇧🇷"),
    Language(id: "bn", name: "বাংলা",      flag: "🇧🇩"),
]

struct SelectLanguageView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var selected = UserPrefs.locale

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 1) {
                        ForEach(languages) { lang in
                            languageRow(lang)
                            if lang.id != languages.last?.id {
                                Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                            }
                        }
                    }
                    .padding(.top, 16).padding(.bottom, 40)
                }

                Text("Language change takes effect on next app launch.")
                    .font(.xuraMicro)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("LANGUAGE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }

    @ViewBuilder
    private func languageRow(_ lang: Language) -> some View {
        let isSelected = selected == lang.id
        Button {
            HapticManager.bet()
            UiSoundPlayer.shared.play(.select)
            withAnimation(.easeInOut(duration: 0.2)) { selected = lang.id }
            UserPrefs.locale = lang.id
        } label: {
            HStack(spacing: 16) {
                Text(lang.flag)
                    .font(.system(size: 32))

                Text(lang.name)
                    .font(.xuraCardTitle)
                    .foregroundColor(.xuraTextPrimary)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.xuraCyan)
                        .font(.system(size: 20))
                }
            }
            .padding(.horizontal, 24)
            .frame(height: 72)
            .background(isSelected ? Color.xuraCyan.opacity(0.06) : Color.clear)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}

#Preview {
    NavigationStack { SelectLanguageView().environment(AppCoordinator()) }
}
