import SwiftUI

struct DevSettingsView: View {
    @Environment(AppCoordinator.self) private var coordinator

    // NETWORK
    @State private var isMainnet = UserPrefs.isMainnet

    // GAME SERVER
    @State private var serverField       = UserPrefs.customGameServer ?? ""
    @State private var activeServer      = UserPrefs.customGameServer
    @FocusState private var serverFocused: Bool

    // TESTNET FAUCET
    @State private var faucetAddress  = ""
    @State private var faucetAmount   = 1000
    @State private var faucetLoading  = false
    @State private var faucetStatus: String? = nil
    @State private var faucetIsError  = false
    @State private var generatedSeed: String? = nil
    @FocusState private var faucetFocused: Bool

    // RESET
    @State private var referralCode = UserPrefs.referralCode

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    warningBanner

                    // NETWORK
                    sectionCard("NETWORK", icon: "antenna.radiowaves.left.and.right", color: .xuraOrange) {
                        Toggle(isOn: $isMainnet) {
                            HStack(spacing: 16) {
                                Image(systemName: "antenna.radiowaves.left.and.right")
                                    .frame(width: 24).foregroundColor(.xuraOrange)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("MAINNET").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                                    Text(isMainnet ? "Real network" : "Testnet")
                                        .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                                }
                            }
                        }
                        .tint(.xuraOrange)
                        .padding(.horizontal, 16).frame(height: 56)
                        .onChange(of: isMainnet) { _, v in
                            HapticManager.tap()
                            UiSoundPlayer.shared.play(.select)
                            UserPrefs.isMainnet = v
                        }
                    }

                    // GAME SERVER
                    sectionCard("GAME SERVER", icon: "server.rack", color: .xuraCyan) {
                        // Active address display
                        HStack(spacing: 16) {
                            Image(systemName: "mappin.circle.fill")
                                .frame(width: 24).foregroundColor(.xuraCyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("ACTIVE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                                Text(activeServer ?? "default")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(activeServer != nil ? .xuraCyan : .xuraTextTertiary)
                                    .lineLimit(1).truncationMode(.middle)
                            }
                            Spacer()
                            if activeServer != nil {
                                Button {
                                    HapticManager.tap()
                                    UiSoundPlayer.shared.play(.tap)
                                    UserPrefs.customGameServer = nil
                                    activeServer = nil
                                    serverField  = ""
                                } label: {
                                    Text("RESET")
                                        .font(.montserrat(10, weight: .bold))
                                        .foregroundColor(.xuraCyan)
                                        .padding(.horizontal, 8).padding(.vertical, 4)
                                        .background(Color.xuraCyan.opacity(0.15))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16).frame(height: 56)

                        cardDivider

                        // Edit field + Save
                        HStack(spacing: 8) {
                            TextField("r... custom server address", text: $serverField)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.xuraTextPrimary)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .focused($serverFocused)

                            Button {
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.select)
                                let addr = serverField.trimmingCharacters(in: .whitespaces)
                                guard !addr.isEmpty else { return }
                                UserPrefs.customGameServer = addr
                                activeServer  = addr
                                serverFocused = false
                            } label: {
                                Text("SAVE")
                                    .font(.montserrat(11, weight: .bold))
                                    .foregroundColor(.xuraBlack)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(serverField.trimmingCharacters(in: .whitespaces).isEmpty
                                                ? Color.xuraGlassFill : Color.xuraCyan)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(serverField.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding(.horizontal, 16).frame(height: 48)
                    }

                    // TESTNET FAUCET
                    sectionCard("TESTNET FAUCET", icon: "drop.fill", color: .xuraIndigo) {
                        // Address field
                        HStack(spacing: 8) {
                            TextField("r... XRP address to fund", text: $faucetAddress)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.xuraTextPrimary)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .focused($faucetFocused)

                            // Generate new wallet
                            Button {
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.tap)
                                let w = XRPWallet.generate()
                                faucetAddress = w.address
                                generatedSeed = w.seed
                                faucetStatus  = nil
                                faucetFocused = false
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.xuraIndigo)
                                    .frame(width: 32, height: 32)
                                    .background(Color.xuraIndigo.opacity(0.12))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16).frame(height: 56)

                        cardDivider

                        // Amount + Fund button
                        HStack(spacing: 8) {
                            ForEach([1000, 5000, 10000], id: \.self) { xrp in
                                Button {
                                    HapticManager.tap()
                                    UiSoundPlayer.shared.play(.select)
                                    faucetAmount = xrp
                                } label: {
                                    Text(xrp == 1000 ? "1K" : xrp == 5000 ? "5K" : "10K")
                                        .font(.montserrat(12, weight: .bold))
                                        .foregroundColor(faucetAmount == xrp ? .xuraBlack : .xuraIndigo)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(faucetAmount == xrp
                                                    ? Color.xuraIndigo : Color.xuraIndigo.opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                                .animation(.easeInOut(duration: 0.12), value: faucetAmount)
                            }

                            Button {
                                HapticManager.tap()
                                UiSoundPlayer.shared.play(.spin)
                                let addr = faucetAddress.trimmingCharacters(in: .whitespaces)
                                guard !addr.isEmpty else { return }
                                faucetFocused = false
                                Task { await fundAddress(addr) }
                            } label: {
                                ZStack {
                                    if faucetLoading {
                                        ProgressView().tint(.xuraBlack).scaleEffect(0.8)
                                    } else {
                                        Text("FUND")
                                            .font(.montserrat(12, weight: .bold))
                                            .foregroundColor(.xuraBlack)
                                    }
                                }
                                .frame(width: 64).frame(height: 36)
                                .background(canFund ? Color.xuraIndigo : Color.xuraGlassFill)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                            .disabled(!canFund)
                        }
                        .padding(.horizontal, 16).frame(height: 52)

                        // Status
                        if let status = faucetStatus {
                            cardDivider
                            HStack(spacing: 8) {
                                Image(systemName: faucetIsError ? "xmark.circle.fill" : "checkmark.circle.fill")
                                    .foregroundColor(faucetIsError ? .xuraError : .xuraSuccess)
                                Text(status)
                                    .font(.xuraMicro)
                                    .foregroundColor(faucetIsError ? .xuraError : .xuraSuccess)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                            }
                            .padding(.horizontal, 16).padding(.vertical, 10)
                        }

                        // Generated wallet credentials
                        if let seed = generatedSeed, !faucetAddress.isEmpty {
                            cardDivider
                            credentialRow(label: "ADDR", value: faucetAddress, color: .xuraIndigo)
                            Divider().background(Color.xuraGlassBorder).padding(.horizontal, 16)
                            credentialRow(label: "SEED", value: seed, color: .xuraError)
                        }
                    }

                    // RESET
                    sectionCard("RESET", icon: "trash.fill", color: .xuraError) {
                        actionRow("Clear Referral Data", icon: "person.crop.circle.badge.minus") {
                            UserPrefs.referralCode = "0"
                            UserPrefs.referredBy   = nil
                            referralCode = "0"
                        }
                        cardDivider
                        actionRow("Reset Onboarding", icon: "arrow.counterclockwise") {
                            UserPrefs.onboardingSeen = false
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { HapticManager.tap(); UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                HStack(spacing: 6) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.system(size: 11)).foregroundColor(.xuraWarning)
                    Text("DEV SETTINGS").font(.xuraCardTitle).foregroundColor(.xuraWarning)
                }
            }
        }
        .onTapGesture {
            serverFocused = false
            faucetFocused = false
        }
    }

    // MARK: - Computed

    private var canFund: Bool {
        !faucetAddress.trimmingCharacters(in: .whitespaces).isEmpty && !faucetLoading
    }

    // MARK: - Faucet

    private func fundAddress(_ address: String) async {
        faucetLoading = true
        faucetStatus  = nil
        faucetIsError = false

        let calls = faucetAmount / 1000
        do {
            for i in 0..<calls {
                var req = URLRequest(
                    url: URL(string: "https://faucet.altnet.rippletest.net/accounts")!
                )
                req.httpMethod = "POST"
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.httpBody = try? JSONSerialization.data(
                    withJSONObject: ["destination": address, "userAgent": "xura-dev"]
                )
                req.timeoutInterval = 30
                let (_, resp) = try await URLSession.shared.data(for: req)
                guard let http = resp as? HTTPURLResponse,
                      (200...299).contains(http.statusCode) else {
                    throw URLError(.badServerResponse)
                }
                if i < calls - 1 {
                    try await Task.sleep(for: .milliseconds(800))
                }
            }
            faucetStatus  = "+\(faucetAmount) XRP → ...\(address.suffix(8))"
            faucetIsError = false
        } catch {
            faucetStatus  = error.localizedDescription
            faucetIsError = true
        }
        faucetLoading = false
    }

    // MARK: - Sub-views

    private var warningBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.xuraWarning)
            Text("Developer mode — changes apply immediately")
                .font(.xuraMicro).foregroundColor(.xuraWarning)
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Color.xuraWarning.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(Color.xuraWarning.opacity(0.3), lineWidth: 0.5))
    }

    private func sectionCard<Content: View>(_ title: String, icon: String, color: Color,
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
            content().padding(.bottom, 4)
        }
        .background(Color.xuraGlassFill)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.xuraGlassBorder, lineWidth: 1))
    }

    private func actionRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: { HapticManager.tap(); UiSoundPlayer.shared.play(.tap); action() }) {
            HStack(spacing: 16) {
                Image(systemName: icon).frame(width: 24).foregroundColor(.xuraError)
                Text(title).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.xuraTextTertiary).font(.system(size: 13, weight: .semibold))
            }
            .padding(.horizontal, 16).frame(height: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func credentialRow(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.montserrat(9, weight: .bold)).tracking(0.8)
                .foregroundColor(color)
                .frame(width: 36, alignment: .leading)
            Text(value)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.xuraTextPrimary)
                .lineLimit(1).truncationMode(.middle)
            Spacer()
            Button {
                HapticManager.tap()
                UiSoundPlayer.shared.play(.copy)
                UIPasteboard.general.string = value
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11)).foregroundColor(color)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16).frame(height: 40)
    }

    private var cardDivider: some View {
        Divider().background(Color.xuraGlassBorder).padding(.horizontal, 16)
    }
}

#Preview {
    NavigationStack { DevSettingsView().environment(AppCoordinator()) }
}
