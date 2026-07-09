import SwiftUI
import CoreImage

struct ReceivePaymentView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var qrMask: UIImage?
    @State private var copied  = false

    private var address: String { UserPrefs.walletAddress ?? "" }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Text("YOUR ADDRESS")
                        .font(.montserrat(11))
                        .tracking(1.6)
                        .foregroundColor(.xuraTextTertiary)
                        .padding(.top, 24)
                        .padding(.bottom, 24)

                    // ── QR code ──────────────────────────────────────────────
                    ZStack {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color.xuraCard)
                            .frame(width: 280, height: 280)
                            .shadow(color: Color.xuraGold.opacity(0.18), radius: 24, x: 0, y: 0)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24)
                                    .strokeBorder(Color.xuraGold.opacity(0.22), lineWidth: 1)
                            )

                        if let mask = qrMask {
                            Color.xuraGold
                                .frame(width: 240, height: 240)
                                .mask(
                                    Image(uiImage: mask)
                                        .resizable()
                                        .interpolation(.none)
                                        .frame(width: 240, height: 240)
                                )
                        } else {
                            ProgressView().tint(.xuraGold)
                        }
                    }
                    .padding(.bottom, 24)

                    // ── Address text ──────────────────────────────────────────
                    Text(address)
                        .font(.montserrat(13))
                        .foregroundColor(.xuraGold)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 32)
                        .padding(.bottom, 32)

                    // ── Action buttons ────────────────────────────────────────
                    HStack(spacing: 12) {
                        Button { copyAddress() } label: {
                            Label(copied ? "COPIED" : "COPY",
                                  systemImage: copied ? "checkmark" : "doc.on.doc")
                                .font(.xuraCardTitle)
                                .foregroundColor(copied ? .xuraSuccess : .xuraCyan)
                                .frame(height: 56)
                                .frame(maxWidth: .infinity)
                                .xuraActionCard(border: copied ? .xuraSuccess : .xuraCyan)
                        }
                        .buttonStyle(.plain)

                        ShareLink(item: address, subject: Text("XURA Wallet"),
                                  message: Text("My XRP address")) {
                            Label("SHARE", systemImage: "square.and.arrow.up")
                                .font(.xuraCardTitle)
                                .foregroundColor(.xuraPink)
                                .frame(height: 56)
                                .frame(maxWidth: .infinity)
                                .xuraActionCard(border: .xuraPink)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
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
                Text("RECEIVE XRP").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
        .task { await buildQR() }
    }

    // MARK: - Actions

    private func copyAddress() {
        UiSoundPlayer.shared.play(.copy)
        UIPasteboard.general.string = address
        withAnimation(.easeInOut) { copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation(.easeInOut) { copied = false }
        }
    }

    private func buildQR() async {
        let addr = address
        guard !addr.isEmpty else { return }
        let image = await Task.detached(priority: .userInitiated) {
            Self.generateGradientMask(for: addr)
        }.value
        qrMask = image
    }

    // MARK: - QR generation (runs on background thread)

    private static func generateGradientMask(for content: String) -> UIImage? {
        // 1. Generate QR (black dots, white background)
        guard let qrFilter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        qrFilter.setValue(Data(content.utf8), forKey: "inputMessage")
        qrFilter.setValue("M", forKey: "inputCorrectionLevel")
        guard let ciQR = qrFilter.outputImage else { return nil }

        // 2. Scale up 10× for crisp rendering
        let scale  = CGAffineTransform(scaleX: 10, y: 10)
        let scaled = ciQR.transformed(by: scale)

        // 3. Invert: black QR dots become white; white background becomes black
        guard let invertFilter = CIFilter(name: "CIColorInvert") else { return nil }
        invertFilter.setValue(scaled, forKey: kCIInputImageKey)
        guard let inverted = invertFilter.outputImage else { return nil }

        // 4. Convert luminance to alpha: white → opaque, black → transparent
        guard let maskFilter = CIFilter(name: "CIMaskToAlpha") else { return nil }
        maskFilter.setValue(inverted, forKey: kCIInputImageKey)
        guard let masked = maskFilter.outputImage else { return nil }

        // 5. Render to UIImage (transparent background, opaque where QR dots are)
        let ctx = CIContext(options: [.useSoftwareRenderer: false])
        guard let cgImage = ctx.createCGImage(masked, from: masked.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

#Preview {
    NavigationStack {
        ReceivePaymentView()
            .environment(AppCoordinator())
    }
}
