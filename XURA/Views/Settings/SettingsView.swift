import SwiftUI

struct SettingsView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var isLiveMode      = UserPrefs.isLiveMode
    @State private var showTrialRow    = !UserPrefs.isLiveMode
    @State private var biometricOn     = UserPrefs.biometricEnabled
    @State private var soundOn         = UserPrefs.soundEnabled
    @State private var hapticsOn        = UserPrefs.hapticsEnabled
    @State private var hapticsIntensity = UserPrefs.hapticsIntensity
    @State private var animationsOn    = UserPrefs.animationsEnabled
    @State private var trialBalance    = UserPrefs.trialBalance
    @State private var lockTimeout     = UserPrefs.lockTimeout
    @State private var betTimeout      = UserPrefs.betTimeout
    @State private var devTapCount     = 0
    @State private var lastTapTime     = Date.distantPast
    @State private var showDevSection  = false
    @State private var isMainnet          = UserPrefs.isMainnet
    @State private var confirmSendWallet  = UserPrefs.confirmSendWallet
    @State private var confirmBetGame     = UserPrefs.confirmBetGame
    @State private var resultCountdown    = UserPrefs.resultCountdown

    private let lockOptions            = [30, 60, 120, 300, 900]
    private let betOptions             = [60, 120, 180, 300]
    private let resultCountdownOptions = [5, 10, 15, 30]
    private let intensityOptions: [Int] = [1, 2, 3]

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                LazyVStack(spacing: 16) {
                    // GAME
                    sectionCard("GAME", icon: "gamecontroller.fill", color: .xuraCyan, tapHeader: true) {
                        toggleRow(title: "LIVE MODE",
                                  subtitle: isLiveMode ? "Real XRP transactions" : "Simulation only",
                                  icon: "bolt.fill",
                                  color: isLiveMode ? .xuraSuccess : .xuraWarning,
                                  value: $isLiveMode)
                            .onChange(of: isLiveMode) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.isLiveMode = v
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                                    withAnimation(.easeInOut(duration: 0.28)) {
                                        showTrialRow = !v
                                    }
                                }
                            }

                        if showTrialRow {
                            cardDivider
                                .transition(.opacity)
                            trialBalanceRow
                                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                        }
                    }

                    // SECURITY
                    sectionCard("SECURITY", icon: "lock.shield.fill", color: .xuraCyan) {
                        settingsRow(title: "SET / CHANGE PASSWORD",
                                    subtitle: "Protect your wallet",
                                    icon: "key.fill", color: .xuraCyan) {
                            coordinator.push(.changePassword)
                        }

                        if BiometricManager.isAvailable() {
                            cardDivider
                            toggleRow(title: "BIOMETRICS",
                                      subtitle: "Face ID / Touch ID",
                                      icon: "faceid", color: .xuraCyan,
                                      value: $biometricOn)
                                .onChange(of: biometricOn) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.biometricEnabled = v
                            }
                        }

                        cardDivider
                        pickerRow(title: "AUTO-LOCK",
                                  icon: "lock.fill", color: .xuraCyan,
                                  options: lockOptions, value: $lockTimeout,
                                  label: { timeLabel($0) })
                            .onChange(of: lockTimeout) { _, v in UserPrefs.lockTimeout = v }

                        cardDivider
                        toggleRow(title: "CONFIRM SEND",
                                  subtitle: "Password before wallet transfers",
                                  icon: "lock.shield.fill", color: .xuraCyan,
                                  value: $confirmSendWallet)
                            .onChange(of: confirmSendWallet) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.confirmSendWallet = v
                            }

                        cardDivider
                        toggleRow(title: "CONFIRM BET",
                                  subtitle: "Password before each bet in LIVE mode",
                                  icon: "lock.fill", color: .xuraGold,
                                  value: $confirmBetGame)
                            .onChange(of: confirmBetGame) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.confirmBetGame = v
                            }
                    }

                    // SOUND & ANIMATIONS
                    sectionCard("SOUND & ANIMATIONS", icon: "speaker.wave.2.fill", color: .xuraGold) {
                        toggleRow(title: "SOUND",
                                  subtitle: soundOn ? "Enabled" : "Disabled",
                                  icon: soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill",
                                  color: .xuraGold, value: $soundOn)
                            .onChange(of: soundOn) { _, v in
                                UserPrefs.soundEnabled = v
                                if v { UiSoundPlayer.shared.play(.select) }
                            }

                        cardDivider

                        toggleRow(title: "HAPTICS",
                                  subtitle: hapticsOn ? "Vibration on game actions" : "No vibration",
                                  icon: hapticsOn ? "hand.tap.fill" : "hand.raised.slash.fill",
                                  color: .xuraGold, value: $hapticsOn)
                            .onChange(of: hapticsOn) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.hapticsEnabled = v
                            }

                        if hapticsOn {
                            cardDivider
                            pickerRow(title: "HAPTIC INTENSITY",
                                      icon: "waveform.path", color: .xuraGold,
                                      options: intensityOptions, value: $hapticsIntensity,
                                      label: { v in v == 1 ? "SOFT" : v == 2 ? "NORMAL" : "STRONG" })
                                .onChange(of: hapticsIntensity) { _, v in
                                    UserPrefs.hapticsIntensity = v
                                    HapticManager.tap()
                                    UiSoundPlayer.shared.play(.select)
                                }
                        }

                        cardDivider

                        toggleRow(title: "ANIMATIONS",
                                  subtitle: animationsOn ? "Buttons cascade in on enter" : "Buttons appear instantly",
                                  icon: animationsOn ? "sparkles" : "rectangle.3.offgrid",
                                  color: .xuraMagenta, value: $animationsOn)
                            .onChange(of: animationsOn) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.animationsEnabled = v
                            }
                    }

                    // LANGUAGE & REFERRAL
                    sectionCard("LANGUAGE & REFERRAL", icon: "globe", color: .xuraMagenta) {
                        settingsRow(title: "SELECT LANGUAGE",
                                    subtitle: "10 languages available",
                                    icon: "globe", color: .xuraMagenta) {
                            coordinator.push(.selectLanguage)
                        }
                        cardDivider
                        settingsRow(title: "BECOME A REFERRAL",
                                    subtitle: "Earn from invited players",
                                    icon: "person.badge.plus.fill", color: .xuraGold) {
                            coordinator.push(.becomeReferral)
                        }
                    }

                    // BET SETTINGS & INFO
                    sectionCard("BET SETTINGS", icon: "timer", color: .xuraPink) {
                        pickerRow(title: "BET TIMEOUT",
                                  icon: "timer", color: .xuraPink,
                                  options: betOptions, value: $betTimeout,
                                  label: { timeLabel($0) })
                            .onChange(of: betTimeout) { _, v in UserPrefs.betTimeout = v }

                        cardDivider

                        pickerRow(title: "RESULT COUNTDOWN",
                                  icon: "clock.arrow.circlepath", color: .xuraPink,
                                  options: resultCountdownOptions, value: $resultCountdown,
                                  label: { timeLabel($0) })
                            .onChange(of: resultCountdown) { _, v in UserPrefs.resultCountdown = v }

                        cardDivider

                        settingsRow(title: "INFO",
                                    subtitle: "About XURA",
                                    icon: "info.circle.fill", color: .xuraTextTertiary) {
                            coordinator.push(.infoMain)
                        }
                    }

                    // DEV (hidden, revealed via 7-tap on GAME header)
                    if showDevSection {
                        sectionCard("DEV", icon: "wrench.and.screwdriver.fill", color: .xuraOrange) {
                            toggleRow(title: "MAINNET",
                                      subtitle: isMainnet ? "Real network" : "Testnet",
                                      icon: "antenna.radiowaves.left.and.right",
                                      color: .xuraOrange, value: $isMainnet)
                                .onChange(of: isMainnet) { _, v in
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                UserPrefs.isMainnet = v
                            }
                        }
                    }

                    footer
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
        }
    }

    // MARK: - Trial balance row

    private var trialBalanceRow: some View {
        HStack(spacing: 16) {
            Image(systemName: "chart.bar.fill")
                .frame(width: 24)
                .foregroundColor(.xuraWarning)
            VStack(alignment: .leading, spacing: 2) {
                Text("TRIAL BALANCE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Text(formatXRPBalance(Decimal(trialBalance)))
                    .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
            }
            Spacer()
            HStack(spacing: 6) {
                ForEach([1_000.0, 10_000.0, 100_000.0], id: \.self) { amount in
                    Button {
                        HapticManager.tap()
                        UiSoundPlayer.shared.play(.select)
                        UserPrefs.trialBalance    = amount
                        UserPrefs.trialStartAmount = amount
                        trialBalance              = amount
                    } label: {
                        Text("\(Int(amount / 1_000))K")
                            .font(.montserrat(11, weight: .bold))
                            .foregroundColor(.xuraWarning)
                            .frame(width: 40, height: 28)
                            .background(Color.xuraWarning.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
        .onAppear { trialBalance = UserPrefs.trialBalance }
    }

    // MARK: - Section card

    @ViewBuilder
    private func sectionCard<Content: View>(_ title: LocalizedStringKey, icon: String, color: Color,
                                            tapHeader: Bool = false,
                                            @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 11)).foregroundColor(color)
                Text(title)
                    .font(.montserrat(10, weight: .bold)).tracking(1.5)
                    .foregroundColor(color)
                Spacer()
            }
            .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 10)
            .contentShape(Rectangle())
            .onTapGesture { if tapHeader { handleDevTap() } }

            content()
                .padding(.bottom, 4)
        }
        .background(Color.xuraGlassFill)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.xuraGlassBorder, lineWidth: 1))
        .onAppear { HapticManager.tap() }
    }

    // MARK: - Row helpers

    private func toggleRow(title: LocalizedStringKey, subtitle: LocalizedStringKey, icon: String,
                           color: Color, value: Binding<Bool>) -> some View {
        Toggle(isOn: value) {
            HStack(spacing: 16) {
                Image(systemName: icon).frame(width: 24).foregroundColor(color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Text(subtitle).font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                }
            }
        }
        .tint(color)
        .padding(.horizontal, 16)
        .frame(height: 56)
    }

    private func settingsRow(title: LocalizedStringKey, subtitle: LocalizedStringKey, icon: String,
                             color: Color, action: @escaping () -> Void) -> some View {
        Button(action: { HapticManager.tap(); UiSoundPlayer.shared.play(.tap); action() }) {
            HStack(spacing: 16) {
                Image(systemName: icon).frame(width: 24).foregroundColor(color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Text(subtitle).font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.xuraTextTertiary)
                    .font(.system(size: 13, weight: .semibold))
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func pickerRow<T: Hashable>(title: LocalizedStringKey, icon: String, color: Color,
                                        options: [T], value: Binding<T>,
                                        label: @escaping (T) -> LocalizedStringKey) -> some View {
        Menu {
            ForEach(options, id: \.self) { opt in
                Button {
                    HapticManager.tap()
                    UiSoundPlayer.shared.play(.select)
                    value.wrappedValue = opt
                } label: {
                    Text(label(opt))
                }
            }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon).frame(width: 24).foregroundColor(color)
                Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Spacer()
                HStack(spacing: 4) {
                    Text(label(value.wrappedValue)).font(.xuraBody).foregroundColor(color)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(color.opacity(0.7))
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var cardDivider: some View {
        Divider().background(Color.xuraGlassBorder).padding(.horizontal, 16)
    }

    // MARK: - Helpers

    private func timeLabel(_ seconds: Int) -> LocalizedStringKey {
        let s: String
        if seconds < 60 { s = "\(seconds)s" }
        else {
            let m = seconds / 60
            s = m == 1 ? "1 min" : "\(m) min"
        }
        return LocalizedStringKey(s)
    }

    private func handleDevTap() {
        let now = Date()
        if now.timeIntervalSince(lastTapTime) > 3 { devTapCount = 0 }
        lastTapTime = now
        devTapCount += 1
        HapticManager.tap()
        UiSoundPlayer.shared.play(.tap)
        if devTapCount >= 7 {
            devTapCount = 0
            withAnimation { showDevSection.toggle() }
        }
    }

    // MARK: - Footer

    private var footer: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        return VStack(spacing: 4) {
            Text("XURA v\(version)").font(.xuraMicro).foregroundColor(.xuraTextTertiary)
            Text("© 2026 Samuil Olegovich")
                .font(.xuraMicro).foregroundColor(.xuraTextTertiary.opacity(0.5))
        }
        .padding(.vertical, 32)
    }
}

#Preview {
    SettingsView().environment(AppCoordinator())
}
