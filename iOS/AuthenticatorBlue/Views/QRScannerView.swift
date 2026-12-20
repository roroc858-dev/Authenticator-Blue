@preconcurrency import AVFoundation
import CoreImage
import PhotosUI
import SwiftUI

struct QRScannerView: View {
    @Environment(\.dismiss) private var dismiss
    let onScannedURI: (String) -> Void

    @State private var isTorchOn = false
    @State private var cameraPermissionDenied = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if cameraPermissionDenied {
                permissionDeniedView
            } else {
                CameraPreviewRepresentable(
                    isTorchOn: $isTorchOn,
                    onCodeDetected: { code in
                        HapticManager.notification(.success)
                        onScannedURI(code)
                        dismiss()
                    },
                    onPermissionDenied: {
                        cameraPermissionDenied = true
                    }
                )
                .ignoresSafeArea()
            }

            overlayUI
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                await decodeQRFromPhoto(newItem)
            }
        }
        .alert("QR Scan Error", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var overlayUI: some View {
        VStack {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(.ultraThinMaterial, in: Circle())
                }

                Spacer()

                Button {
                    isTorchOn.toggle()
                    HapticManager.impact(.light)
                } label: {
                    Image(systemName: isTorchOn ? "bolt.fill" : "bolt.slash.fill")
                        .font(.headline)
                        .foregroundStyle(isTorchOn ? BlueTheme.secondaryBlue : .white)
                        .frame(width: 42, height: 42)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer()

            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(BlueTheme.secondaryBlue, lineWidth: 3)
                .frame(width: 240, height: 240)
                .shadow(color: BlueTheme.primaryBlue.opacity(0.6), radius: 12)

            VStack(spacing: 6) {
                Text("Scan QR Code")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Align the QR code within the frame to add account.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)

            Spacer()

            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label("Choose from Photos", systemImage: "photo.on.rectangle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(BlueTheme.primaryBlue, in: Capsule())
            }
            .padding(.bottom, 36)
        }
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 44))
                .foregroundStyle(BlueTheme.secondaryBlue)
            Text("Camera Access Needed")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            Text("Enable Camera access in Settings to scan QR codes, or choose a QR image from Photos below.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    private func decodeQRFromPhoto(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let ciImage = CIImage(data: data) else {
            errorMessage = "Could not load the selected image."
            return
        }

        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        let features = detector?.features(in: ciImage) as? [CIQRCodeFeature] ?? []
        if let message = features.first?.messageString {
            HapticManager.notification(.success)
            onScannedURI(message)
            dismiss()
        } else {
            errorMessage = "No QR code was found in the selected image."
        }
    }
}

private struct CameraPreviewRepresentable: UIViewControllerRepresentable {
    @Binding var isTorchOn: Bool
    let onCodeDetected: (String) -> Void
    let onPermissionDenied: () -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let vc = ScannerViewController()
        vc.onCodeDetected = onCodeDetected
        vc.onPermissionDenied = onPermissionDenied
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {
        uiViewController.setTorch(enabled: isTorchOn)
    }
}

private final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCodeDetected: ((String) -> Void)?
    var onPermissionDenied: (() -> Void)?

    private let captureSession = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var hasDetected = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        checkPermissionAndSetup()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setTorch(enabled: false)
        if captureSession.isRunning {
            let session = captureSession
            DispatchQueue.global(qos: .userInitiated).async {
                session.stopRunning()
            }
        }
    }

    func setTorch(enabled: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        try? device.lockForConfiguration()
        device.torchMode = enabled ? .on : .off
        device.unlockForConfiguration()
    }

    private func checkPermissionAndSetup() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    if granted {
                        self?.configureSession()
                    } else {
                        self?.onPermissionDenied?()
                    }
                }
            }
        default:
            onPermissionDenied?()
        }
    }

    private func configureSession() {
        guard let videoDevice = AVCaptureDevice.default(for: .video),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              captureSession.canAddInput(videoInput) else {
            return
        }

        captureSession.addInput(videoInput)

        let metadataOutput = AVCaptureMetadataOutput()
        guard captureSession.canAddOutput(metadataOutput) else { return }
        captureSession.addOutput(metadataOutput)

        metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
        metadataOutput.metadataObjectTypes = [.qr]

        let preview = AVCaptureVideoPreviewLayer(session: captureSession)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        view.layer.addSublayer(preview)
        previewLayer = preview

        let session = captureSession
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
    }

    nonisolated func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let stringValue = object.stringValue else { return }

        Task { @MainActor [weak self] in
            guard let self, !self.hasDetected else { return }
            self.hasDetected = true
            self.captureSession.stopRunning()
            self.onCodeDetected?(stringValue)
        }
    }
}
