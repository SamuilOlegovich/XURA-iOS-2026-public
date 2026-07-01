import SwiftUI
import AVFoundation

// Callback is passed via AppCoordinator environment; on successful scan
// we pop and write the result to coordinator.scannedQR.
struct ScanQRView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var authStatus: AVAuthorizationStatus = .notDetermined
    @State private var scanned: String? = nil

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            switch authStatus {
            case .authorized:
                cameraContent
            case .denied, .restricted:
                deniedContent
            default:
                Color.xuraBlack.ignoresSafeArea()
                    .onAppear { requestAccess() }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("SCAN QR CODE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
        .onAppear { authStatus = AVCaptureDevice.authorizationStatus(for: .video) }
    }

    // MARK: - Camera

    private var cameraContent: some View {
        ZStack {
            QRCameraPreview(onScan: { code in
                guard scanned == nil else { return }
                scanned = code
                coordinator.scannedQR = code
                coordinator.pop()
            })
            .ignoresSafeArea()

            // Viewfinder overlay
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height) * 0.65
                let cx   = geo.size.width  / 2
                let cy   = geo.size.height / 2

                ZStack {
                    // Dim background
                    Color.black.opacity(0.55)
                        .mask(
                            Rectangle()
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .frame(width: side, height: side)
                                        .blendMode(.destinationOut)
                                )
                        )

                    // Frame corners
                    viewfinderCorners(side: side)
                        .position(x: cx, y: cy)
                }
            }
            .ignoresSafeArea()

            // Instruction
            VStack {
                Spacer()
                Text("Point the camera at an XRP address QR code")
                    .font(.xuraBody)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 60)
            }
        }
    }

    private var deniedContent: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "camera.slash.fill")
                .resizable().scaledToFit().frame(width: 64)
                .foregroundColor(.xuraPink)
            Text("Camera Access Denied")
                .font(.xuraScreenTitle).foregroundColor(.xuraTextPrimary)
            Text("Enable camera access in Settings → Privacy → Camera to scan QR codes.")
                .font(.xuraBody).foregroundColor(.xuraTextTertiary)
                .multilineTextAlignment(.center).padding(.horizontal, 32)
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("OPEN SETTINGS")
                    .font(.xuraCardTitle).foregroundColor(.xuraBlack)
                    .frame(height: 56).frame(maxWidth: .infinity)
                    .background(Color.xuraCyan)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }

    private func viewfinderCorners(side: CGFloat) -> some View {
        let arm: CGFloat = 24
        let thick: CGFloat = 3
        return ZStack {
            ForEach([(0, 0), (1, 0), (0, 1), (1, 1)], id: \.0) { h, v in
                Path { path in
                    let x: CGFloat = h == 0 ? -side/2 : side/2 - arm
                    let y: CGFloat = v == 0 ? -side/2 : side/2 - arm
                    path.move(to: CGPoint(x: x, y: y + (v == 0 ? 0 : arm)))
                    path.addLine(to: CGPoint(x: x, y: y))
                    path.addLine(to: CGPoint(x: x + arm, y: y))
                }
                .stroke(Color.xuraCyan, style: StrokeStyle(lineWidth: thick, lineCap: .round))
            }
        }
    }

    private func requestAccess() {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
                authStatus = granted ? .authorized : .denied
            }
        }
    }
}

// MARK: - UIViewRepresentable camera preview

private struct QRCameraPreview: UIViewRepresentable {
    let onScan: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onScan: onScan) }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .black

        guard let device = AVCaptureDevice.default(for: .video),
              let input  = try? AVCaptureDeviceInput(device: device) else { return view }

        let session = AVCaptureSession()
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        session.addOutput(output)
        output.setMetadataObjectsDelegate(context.coordinator, queue: .main)
        output.metadataObjectTypes = [.qr]

        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)
        context.coordinator.preview = preview
        context.coordinator.session = session

        Task.detached { session.startRunning() }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.preview?.frame = uiView.bounds
    }

    final class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        let onScan: (String) -> Void
        var session: AVCaptureSession?
        var preview: AVCaptureVideoPreviewLayer?
        private var fired = false

        init(onScan: @escaping (String) -> Void) { self.onScan = onScan }

        func metadataOutput(_ output: AVCaptureMetadataOutput,
                             didOutput objects: [AVMetadataObject],
                             from connection: AVCaptureConnection) {
            guard !fired,
                  let obj = objects.first as? AVMetadataMachineReadableCodeObject,
                  let str = obj.stringValue else { return }
            fired = true
            session?.stopRunning()
            onScan(str)
        }
    }
}

#Preview {
    NavigationStack { ScanQRView().environment(AppCoordinator()) }
}
