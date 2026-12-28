import SwiftUI
import CoreImage.CIFilterBuiltins

struct WifiNFCView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var nfcEnabled: Bool = true
    @State private var selectedSSID: String = "BE7000_Cafe_5G_WiFi7"
    @State private var wifiPassword: String = "cafesua2026"
    @State private var isSyncing: Bool = false

    private let context = CIContext()
    private let qrFilter = CIFilter.qrCodeGenerator()

    private var nfcPayloadString: String {
        "WIFI:T:WPA;S:\(selectedSSID);P:\(wifiPassword);;"
    }

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Hero NFC Touch Card
                    VStack(spacing: 10) {
                        Image(systemName: "wave.3.right.circle.fill")
                            .font(.system(size: 46))
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                        Text(l10n.t("Chạm NFC kết nối Wi-Fi BE7000", "NFC Touch-to-Connect Wi-Fi"))
                            .font(.title3.bold())
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                        Text(l10n.t(
                            "Chạm điện thoại lên nóc router Xiaomi BE7000 hoặc thẻ NFC để tự động vào Wi-Fi không cần gõ mật khẩu.",
                            "Tap phone on top of Xiaomi BE7000 or an NFC tag to join Wi-Fi instantly without typing passwords."
                        ))
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.88))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(20)
                    .background(CafeTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    // Router NFC Configuration Card
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: $nfcEnabled) {
                            Label(l10n.t("Bật NFC Touch-to-Connect trên BE7000", "Enable BE7000 Router NFC"), systemImage: "sensor.tag.radiowaves.forward.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                        }
                        .tint(CafeTheme.latte)

                        if !client.wifiNetworks.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Chọn mạng Wi-Fi gắn vào NFC", "Select Wi-Fi Network for NFC"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(client.wifiNetworks) { net in
                                            Button {
                                                selectedSSID = net.ssid
                                                wifiPassword = net.password
                                            } label: {
                                                Text(net.ssid)
                                                    .font(.caption.bold())
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 6)
                                                    .background(selectedSSID == net.ssid ? CafeTheme.latte : CafeTheme.background(isDarkMode))
                                                    .foregroundStyle(selectedSSID == net.ssid ? .white : CafeTheme.primaryText(isDarkMode))
                                                    .clipShape(Capsule())
                                                    .overlay(Capsule().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        TextField("SSID", text: $selectedSSID)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .padding(11)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        SecureField(l10n.t("Mật khẩu Wi-Fi", "Wi-Fi Password"), text: $wifiPassword)
                            .padding(11)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        Button {
                            Task {
                                isSyncing = true
                                await client.syncRouterNFC(enabled: nfcEnabled, ssid: selectedSSID, password: wifiPassword)
                                isSyncing = false
                            }
                        } label: {
                            HStack {
                                if isSyncing { ProgressView().tint(.white) }
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text(l10n.t("Đồng bộ lên chip NFC của Router", "Sync to Router NFC Tag"))
                                    .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(CafeTheme.heroGradient)
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(isSyncing)
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Write to External NTAG Sticker / Instant QR Share Card
                    VStack(alignment: .leading, spacing: 12) {
                        Label(l10n.t("Ghi ra thẻ NFC rời (NTAG213/215) & Quét nhanh", "Write External NFC Tag & Instant QR"), systemImage: "qrcode.viewfinder")
                            .font(.subheadline.bold())
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Text(nfcPayloadString)
                            .font(.caption.monospaced())
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        HStack(spacing: 10) {
                            Button {
                                UIPasteboard.general.string = nfcPayloadString
                                client.showToast(l10n.t("Đã sao chép chuỗi Wi-Fi NFC!", "Copied Wi-Fi NFC payload!"))
                            } label: {
                                Label(l10n.t("Chép mã NFC", "Copy NFC Data"), systemImage: "doc.on.doc")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.background(isDarkMode))
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                            }

                            ShareLink(item: nfcPayloadString) {
                                Label(l10n.t("Chia sẻ", "Share"), systemImage: "square.and.arrow.up")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.latte)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }

                        if let qrImg = generateQR(from: nfcPayloadString) {
                            HStack {
                                Spacer()
                                Image(uiImage: qrImg)
                                    .interpolation(.none)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 160, height: 160)
                                    .padding(10)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                Spacer()
                            }
                            .padding(.top, 4)
                        }

                        Text(l10n.t(
                            "Mẹo: Dùng chuỗi trên dán vào ứng dụng 'NFC Tools' để ghi lên bất kỳ thẻ NFC dán tường nào — khách đến nhà chỉ cần chạm điện thoại là tự vào Wi-Fi!",
                            "Tip: Paste this payload into 'NFC Tools' to write onto any NTAG213/215 sticker so guests can tap-to-join Wi-Fi!"
                        ))
                        .font(.caption2)
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Kết nối Wi-Fi NFC", "NFC Wi-Fi Connect"))
        .onAppear {
            if let first = client.wifiNetworks.first {
                selectedSSID = first.ssid
                wifiPassword = first.password
            }
            nfcEnabled = client.nfcEnabled
        }
    }

    private func generateQR(from text: String) -> UIImage? {
        qrFilter.message = Data(text.utf8)
        guard let output = qrFilter.outputImage,
              let cg = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
