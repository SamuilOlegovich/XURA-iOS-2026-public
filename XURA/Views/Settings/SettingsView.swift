import SwiftUI

struct SettingsView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var isLiveMode      = UserPrefs.isLiveMode
    @State private var biometricOn     = UserPrefs.biometricEnabled
    @State private var soundOn         = UserPrefs.soundEnabled
    @State private var animationsOn    = UserPrefs.animationsEnabled
    @State private var trialBalance    = UserPrefs.trialBalance
    @State private var trialStart      = UserPrefs.trialStartAmount
    @State private var lockTimeout     = UserPrefs.lockTimeout
    @State private var betTimeout      = UserPrefs.betTimeout
    @State private var betInputStyle   = UserPrefs.betInputStyle
    @State private var devTapCount     = 0
    @State private var lastTapTime     = Date.distantPast
    @State private var showDevSection  = false
    @State private var isMainnet       = UserPrefs.isMainnet

    private let lockOptions  = [30, 60, 120, 300, 900]
    private let betOptions   = [60, 120, 180, 300]

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 1) {
                    sectionHeader("GAME")
                        .onTapGesture { handleDevTap() }

                    toggle(title: "LIVE MODE", subtitle: isLiveMode ? "Real XRP transactions" : "Simulation only",
                           icon: "bolt.fill", color: isLiveMode ? .xuraSuccess : .xuraWarning,
                           value: $isLiveMode)
                        .onChange(of: isLiveMode) { _, v in UserPrefs.isLiveMode = v }

                    if !isLiveMode {
                        Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)

                        trialBalanceRow

                        Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)

                        pickerRow(title: "TRIAL START AMOUNT", icon: "banknote", color: .xuraWarning,
                                  options: UserPrefs.trialAmountOptions, value: $trialStart,
                                  label: { formatXRPBalance(Decimal($0)) })
                            .onChange(of: trialStart) { _, v in UserPrefs.trialStartAmount = v }
                    }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                    sectionHeader("SECURITY")

                    settingsRow(title: "SET / CHANGE PASSWORD", subtitle: "Protect your wallet",
                                icon: "key.fill", color: .xuraCyan) {
                        coordinator.push(.changePassword)
                    }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)

                    if BiometricManager.isAvailable() {
                        toggle(title: "BIOMETRICS", subtitle: "Face ID / Touch ID",
                               icon: "faceid", color: .xuraCyan, value: $biometricOn)
                            .onChange(of: biometricOn) { _, v in UserPrefs.biometricEnabled = v }
                        Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                    }

                    pickerRow(title: "AUTO-LOCK", icon: "lock.fill", color: .xuraCyan,
                              options: lockOptions, value: $lockTimeout,
                              label: { timeLabel($0) })
                        .onChange(of: lockTimeout) { _, v in UserPrefs.lockTimeout = v }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                    sectionHeader("SOUND")

                    toggle(title: "SOUND", subtitle: soundOn ? "Enabled" : "Disabled",
                           icon: soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill",
                           color: .xuraGold, value: $soundOn)
                        .onChange(of: soundOn) { _, v in UserPrefs.soundEnabled = v }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)

                    toggle(title: "ANIMATIONS", subtitle: animationsOn ? "Buttons cascade in on enter" : "Buttons appear instantly",
                           icon: animationsOn ? "sparkles" : "rectangle.3.offgrid",
                           color: .xuraMagenta, value: $animationsOn)
                        .onChange(of: animationsOn) { _, v in UserPrefs.animationsEnabled = v }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                    sectionHeader("LANGUAGE & REFERRAL")

                    settingsRow(title: "SELECT LANGUAGE", subtitle: "10 languages available",
                                icon: "globe", color: .xuraMagenta) {
                        coordinator.push(.selectLanguage)
                    }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)

                    settingsRow(title: "BECOME A REFERRAL", subtitle: "Earn from invited players",
                                icon: "person.badge.plus.fill", color: .xuraGold) {
                        coordinator.push(.becomeReferral)
                    }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                    sectionHeader("BET SETTINGS")

                    pickerRow(title: "BET TIMEOUT", icon: "timer", color: .xuraPink,
                              options: betOptions, value: $betTimeout,
                              label: { timeLabel($0) })
                        .onChange(of: betTimeout) { _, v in UserPrefs.betTimeout = v }

                    Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)

                    settingsRow(title: "INFO", subtitle: "About XURA",
                                icon: "info.circle.fill", color: .xuraTextTertiary) {
                        coordinator.push(.infoMain)
                    }

                    if showDevSection {
                        Divider().background(Color.xuraGlassBorder).padding(.horizontal, 24)
                        sectionHeader("DEV")
                        toggle(title: "MAINNET", subtitle: isMainnet ? "Real network" : "Testnet",
                               icon: "antenna.radiowaves.left.and.right", color: .xuraOrange,
                               value: $isMainnet)
                            .onChange(of: isMainnet) { _, v in UserPrefs.isMainnet = v }
                    }

                    footer
                }
                .padding(.top, 24)
            }
        }
    }

    @ViewBuilder
    private var trialBalanceRow: some View {
        HStack(spacing: 16) {
            Image(systemName: "chart.bar.fill")
                .frame(width: 24)
                .foregroundColor(.xuraWarning)
            VStack(alignment: .leading, spacing: 2) {
                Text("TRIAL BALANCE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Text(formatXRPBalance(Decimal(trialBalance)) + " virtual XRP")
                    .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
            }
            Spacer()
            Button {
                UserPrefs.trialBalance = trialStart
                trialBalance = trialStart
            } label: {
                Text("RESET")
                    .font(.montserrat(11, weight: .bold))
                    .foregroundColor(.xuraWarning)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.xuraWarning.opacity(0.15))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .frame(height: 64)
        .onAppear { trialBalance = UserPrefs.trialBalance }
    }

    @ViewBuilder
    private func sectionHeader(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.montserrat(11, weight: .bold))
                .tracking(1.5)
                .foregroundColor(.xuraTextTertiary)
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func toggle(title: String, subtitle: String, icon: String,
                        color: Color, value: Binding<Bool>) -> some View {
        Button { value.wrappedValue.toggle() } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .frame(width: 24)
                    .foregroundColor(color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Text(subtitle).font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                }
                Spacer()
                Toggle("", isOn: value).tint(color).allowsHitTesting(false)
            }
            .padding(.horizontal, 24)
            .frame(height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func settingsRow(title: String, subtitle: String, icon: String,
                             color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .frame(width: 24)
                    .foregroundColor(color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Text(subtitle).font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.xuraTextTertiary)
                    .font(.system(size: 13, weight: .semibold))
            }
            .padding(.horizontal, 24)
            .frame(height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func pickerRow<T: Hashable>(title: String, icon: String, color: Color,
                                        options: [T], value: Binding<T>,
                                        label: @escaping (T) -> String) -> some View {
        Menu {
            ForEach(options, id: \.self) { opt in
                Button(label(opt)) { value.wrappedValue = opt }
            }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .frame(width: 24)
                    .foregroundColor(color)
                Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Spacer()
                HStack(spacing: 4) {
                    Text(label(value.wrappedValue))
                        .font(.xuraBody)
                        .foregroundColor(color)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(color.opacity(0.7))
                }
            }
            .padding(.horizontal, 24)
            .frame(height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func timeLabel(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        let m = seconds / 60
        return m == 1 ? "1 min" : "\(m) min"
    }

    @ViewBuilder
    private var footer: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        VStack(spacing: 4) {
            Text("XURA v\(version)")
                .font(.xuraMicro)
                .foregroundColor(.xuraTextTertiary)
            Text("© 2026 Samuil Olegovich")
                .font(.xuraMicro)
                .foregroundColor(.xuraTextTertiary.opacity(0.5))
        }
        .padding(.vertical, 32)
    }

    private func handleDevTap() {
        let now = Date()
        if now.timeIntervalSince(lastTapTime) > 3 { devTapCount = 0 }
        lastTapTime = now
        devTapCount += 1
        if devTapCount >= 7 {
            devTapCount = 0
            withAnimation { showDevSection.toggle() }
        }
    }
}

#Preview {
    SettingsView()
        .environment(AppCoordinator())
}
