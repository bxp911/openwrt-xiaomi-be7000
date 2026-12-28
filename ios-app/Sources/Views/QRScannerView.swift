import SwiftUI
import AVFoundation
import CoreImage.CIFilterBuiltins
import UIKit

// MARK: - Smart Router QR Payload & Parser
struct RouterQRPayload {
    var host: String?
    var remoteHost: String?
    var username: String?
    var routerPassword: String?
    var ssid: String?
    var ssid5G: String?
    var wifiPassword: String?
    var wanProto: String?
    var pppoeUser: String?
    var pppoePass: String?
    var bandMode: WifiBandMode?
    var iptvEnabled: Bool?
    var iptvISP: IPTVISP?
    var rawText: String
}

enum RouterQRParser {
    static func parse(_ raw: String) -> RouterQRPayload {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var result = RouterQRPayload(rawText: trimmed)

        // 1. Standard Wi-Fi QR (e.g. Router sticker: WIFI:T:WPA;S:Xiaomi_BE7000;P:12345678;;)
        if trimmed.uppercased().hasPrefix("WIFI:") {
            let body = String(trimmed.dropFirst(5))
            let fields = body.split(separator: ";")
            for f in fields {
                if f.hasPrefix("S:") {
                    result.ssid = String(f.dropFirst(2))
                } else if f.hasPrefix("P:") {
                    result.wifiPassword = String(f.dropFirst(2))
                }
            }
            return result
        }

        // 2. BE7000 Deep Link (be7000://setup?host=192.168.1.1&ssid=BE7000&wifipass=...&wan=pppoe...)
        if let url = URL(string: trimmed),
           let scheme = url.scheme?.lowercased(),
           (scheme == "be7000" || scheme == "http" || scheme == "https") {
            if scheme == "http" || scheme == "https" {
                if let host = url.host, !host.isEmpty {
                    if host.hasPrefix("192.168.") || host.hasPrefix("10.") || host.hasPrefix("172.") {
                        result.host = host
                    } else {
                        result.remoteHost = trimmed
                    }
                }
            }
            if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let items = comps.queryItems {
                for item in items {
                    let val = item.value ?? ""
                    guard !val.isEmpty else { continue }
                    switch item.name.lowercased() {
                    case "host", "ip": result.host = val
                    case "remote", "url": result.remoteHost = val
                    case "user", "username": result.username = val
                    case "pass", "password": result.routerPassword = val
                    case "ssid", "ssid2g": result.ssid = val
                    case "ssid5g": result.ssid5G = val
                    case "wifipass", "key", "psk": result.wifiPassword = val
                    case "wan": result.wanProto = val.lowercased()
                    case "pppoe_user": result.pppoeUser = val
                    case "pppoe_pass": result.pppoePass = val
                    case "mode": result.bandMode = (val.lowercased() == "split") ? .split : .merged
                    case "iptv": result.iptvEnabled = (val == "1" || val.lowercased() == "true")
                    case "isp":
                        if val.lowercased() == "vnpt" { result.iptvISP = .vnpt }
                        else if val.lowercased() == "fpt" { result.iptvISP = .fpt }
                        else { result.iptvISP = .viettel }
                    default: break
                    }
                }
            }
            return result
        }

        // 3. JSON Payload ({"host":"192.168.1.1","ssid":"BE7000_Cafe","wifipass":"12345678",...})
        if trimmed.hasPrefix("{"),
           let data = trimmed.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            result.host = json["host"] as? String
            result.remoteHost = json["remote"] as? String
            result.username = json["user"] as? String ?? json["username"] as? String
            result.routerPassword = json["pass"] as? String ?? json["password"] as? String
            result.ssid = json["ssid"] as? String
            result.ssid5G = json["ssid5g"] as? String
            result.wifiPassword = json["wifipass"] as? String ?? json["key"] as? String
            result.wanProto = (json["wan"] as? String)?.lowercased()
            result.pppoeUser = json["pppoe_user"] as? String
            result.pppoePass = json["pppoe_pass"] as? String
            if let m = json["mode"] as? String {
                result.bandMode = (m.lowercased() == "split") ? .split : .merged
            }
            if let iptv = json["iptv"] as? Bool {
                result.iptvEnabled = iptv
            }
            return result
        }

        return result
    }
}

// MARK: - QR Code Image Generator (Share Setup QR)
enum QRCodeGenerator {
    static func makeImage(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImg)
    }
}

// MARK: - SwiftUI QR Scanner Sheet
struct QRScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var l10n: LocalizationManager
    @State private var torchOn: Bool = false
    @State private var cameraDenied: Bool = false

    let onScanned: (RouterQRPayload) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if cameraDenied {
                VStack(spacing: 16) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(CafeTheme.crema)
                    Text(l10n.t("Cần quyền Camera để quét mã QR Router", "Camera Permission Required"))
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(l10n.t("Hãy bật quyền Camera cho BE7000 Cafe trong Cài đặt iPhone.", "Enable Camera access for BE7000 Cafe in iPhone Settings."))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                    Button(l10n.t("Đóng", "Close")) { dismiss() }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(CafeTheme.latte)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .padding(24)
            } else {
                CameraQRPreview(torchOn: $torchOn, onDenied: {
                    cameraDenied = true
                }, onCode: { raw in
                    let payload = RouterQRParser.parse(raw)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    onScanned(payload)
                    dismiss()
                })
                .ignoresSafeArea()

                // Scanning Overlay UI
                VStack {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        Spacer()
                        Button { torchOn.toggle() } label: {
                            Image(systemName: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                .font(.title2)
                                .foregroundStyle(torchOn ? .yellow : .white)
                                .padding(10)
                                .background(.black.opacity(0.45))
                                .clipShape(Circle())
                        }
                    }
                    .padding(20)

                    Spacer()

                    // Cafe Sữa QR Reticle Frame
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(CafeTheme.crema, lineWidth: 3.5)
                        .frame(width: 240, height: 240)
                        .shadow(color: CafeTheme.crema.opacity(0.6), radius: 12)

                    Spacer()

                    VStack(spacing: 6) {
                        Text(l10n.t("Quét mã QR dưới đáy Router hoặc QR Setup", "Scan Router Sticker or Setup QR"))
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text(l10n.t("Hỗ trợ mã QR Wi-Fi (WIFI:T:WPA;...), BE7000 Setup Link & JSON", "Supports Wi-Fi QR, BE7000 Setup Link & JSON"))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.black.opacity(0.55))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.bottom, 36)
                }
            }
        }
    }
}

// MARK: - AVFoundation Camera Representable
private struct CameraQRPreview: UIViewControllerRepresentable {
    @Binding var torchOn: Bool
    let onDenied: () -> Void
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerController {
        let vc = QRScannerController()
        vc.onDenied = onDenied
        vc.onCode = onCode
        return vc
    }

    func updateUIViewController(_ uiViewController: QRScannerController, context: Context) {
        uiViewController.setTorch(on: torchOn)
    }
}

private final class QRScannerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onDenied: (() -> Void)?
    var onCode: ((String) -> Void)?

    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var hasScanned = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        checkAndStartCamera()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.stopRunning()
            }
        }
    }

    func setTorch(on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        try? device.lockForConfiguration()
        device.torchMode = on ? .on : .off
        device.unlockForConfiguration()
    }

    private func checkAndStartCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.configureSession()
                    } else {
                        self?.onDenied?()
                    }
                }
            }
        default:
            DispatchQueue.main.async { [weak self] in self?.onDenied?() }
        }
    }

    private func configureSession() {
        guard let videoDevice = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: videoDevice),
              session.canAddInput(input) else {
            onDenied?()
            return
        }
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            output.metadataObjectTypes = [.qr]
        }

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        self.previewLayer = layer

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !hasScanned,
              let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = obj.stringValue, !value.isEmpty else { return }
        hasScanned = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.stopRunning()
        }
        onCode?(value)
    }
}
