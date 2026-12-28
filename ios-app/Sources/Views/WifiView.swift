import SwiftUI
import CoreImage.CIFilterBuiltins

struct WifiView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool
    @State private var selectedForQR: WifiNetwork?

    var body: some View {
        NavigationStack {
            ZStack {
                CafeTheme.background(isDarkMode).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        // Master Wi-Fi Online / Offline Switch + Control Route Badge
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Trạng thái Wi-Fi tổng", "Master Wi-Fi Status"))
                                        .font(.headline)
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text("\(l10n.t("Chế độ điều khiển", "Control Route")): \(client.activeRouteLabel)")
                                        .font(.caption)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                Spacer()
                                Text(client.isAnyWifiOnline ? "ONLINE" : "OFFLINE")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(client.isAnyWifiOnline ? CafeTheme.onlineGreen.opacity(0.18) : CafeTheme.latte.opacity(0.2))
                                    .foregroundStyle(client.isAnyWifiOnline ? CafeTheme.onlineGreen : CafeTheme.roasted)
                                    .clipShape(Capsule())
                            }

                            HStack(spacing: 10) {
                                Button {
                                    Task { await client.setAllWifi(enabled: true) }
                                } label: {
                                    Label(l10n.t("Bật tất cả (Online)", "All Online"), systemImage: "wifi")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(CafeTheme.heroGradient)
                                        .foregroundStyle(Color(hex: 0xFFF8F0))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }

                                Button {
                                    Task { await client.setAllWifi(enabled: false) }
                                } label: {
                                    Label(l10n.t("Tắt tất cả (Offline)", "All Offline"), systemImage: "wifi.slash")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(CafeTheme.background(isDarkMode))
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                                }
                            }
                        }
                        .cafeCard(isDark: isDarkMode)

                        // 2.4G & 5G Split / Merged Band Mode Card
                        NavigationLink {
                            WifiBandModeView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.22))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "dot.radiowaves.left.and.right")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Chế độ 2.4G & 5G (Độc lập / Gộp sóng)", "2.4G & 5G Mode (Split / Merged)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(client.wifiBandMode.title(vi: l10n.language == .vi))
                                        .font(.caption)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                            .cafeCard(isDark: isDarkMode)
                        }

                        // Universal Multi-Vendor Mesh Card
                        NavigationLink {
                            UniversalMeshView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.22))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "point.3.connected.trianglepath.dotted")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Mesh Đa Hãng (Mọi Firmware)", "Universal Mesh (Any Brand)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(client.meshMode.title(vi: l10n.language == .vi))
                                        .font(.caption)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                            .cafeCard(isDark: isDarkMode)
                        }

                        // NFC Touch-to-Connect Wi-Fi Card
                        NavigationLink {
                            WifiNFCView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.22))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "wave.3.right.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Chạm NFC kết nối Wi-Fi", "NFC Touch-to-Connect Wi-Fi"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Đồng bộ chip NFC trên BE7000 & thẻ NFC dán tường", "Sync BE7000 onboard NFC & external NFC tags"))
                                        .font(.caption)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                            .cafeCard(isDark: isDarkMode)
                        }

                        // Connect Wi-Fi with Username & Password (802.1X Enterprise)
                        NavigationLink {
                            WifiEnterpriseView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.22))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "person.badge.key.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Kết nối Wi-Fi bằng User & Mật khẩu", "Connect Wi-Fi (User & Password)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Xác thực 802.1X • Quản lý tài khoản Wi-Fi BE7000", "802.1X Auth • Manage BE7000 Wi-Fi Users"))
                                        .font(.caption)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                            .cafeCard(isDark: isDarkMode)
                        }

                        ForEach(client.wifiNetworks) { net in
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 8) {
                                            Text(net.ssid)
                                                .font(.headline)
                                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                            Text(net.isEnabled ? "ONLINE" : "OFFLINE")
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(net.isEnabled ? CafeTheme.onlineGreen.opacity(0.18) : CafeTheme.latte.opacity(0.18))
                                                .foregroundStyle(net.isEnabled ? CafeTheme.onlineGreen : CafeTheme.secondaryText(isDarkMode))
                                                .clipShape(Capsule())
                                        }
                                        Text("\(net.band) • CH \(net.channel)")
                                            .font(.caption)
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { net.isEnabled },
                                        set: { _ in Task { await client.toggleWifi(net) } }
                                    ))
                                    .labelsHidden()
                                    .tint(CafeTheme.latte)
                                }

                                Divider()

                                HStack {
                                    Label(
                                        l10n.t("\(net.connectedClients) thiết bị", "\(net.connectedClients) clients"),
                                        systemImage: "person.2.fill"
                                    )
                                    .font(.caption)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                                    Spacer()

                                    Button {
                                        selectedForQR = net
                                    } label: {
                                        Label(l10n.t("Chia sẻ QR", "Share QR"), systemImage: "qrcode")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(CafeTheme.background(isDarkMode))
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                            .clipShape(Capsule())
                                            .overlay(Capsule().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                                    }
                                }
                            }
                            .cafeCard(isDark: isDarkMode)
                        }
                    }
                    .padding(16)
                }
                .refreshable {
                    await client.refreshAll()
                }
            }
            .navigationTitle(l10n.t("Mạng Wi-Fi 7", "Wi-Fi 7 Networks"))
            .sheet(item: $selectedForQR) { net in
                WifiQRSheet(network: net, isDarkMode: isDarkMode)
                    .presentationDetents([.medium])
            }
        }
    }
}

private struct WifiQRSheet: View {
    @EnvironmentObject var l10n: LocalizationManager
    let network: WifiNetwork
    let isDarkMode: Bool

    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(network.ssid)
                    .font(.title3.bold())
                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                Text(l10n.t("Quét mã QR bằng Camera để kết nối Wi-Fi", "Scan with Camera to join Wi-Fi"))
                    .font(.caption)
                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                if let image = generateQR(from: "WIFI:T:WPA;S:\(network.ssid);P:\(network.password);;") {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 210, height: 210)
                        .padding(14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(radius: 6)
                }

                Text(network.band)
                    .font(.caption.bold())
                    .foregroundStyle(CafeTheme.latte)
            }
            .padding(24)
        }
    }

    private func generateQR(from string: String) -> UIImage? {
        filter.message = Data(string.utf8)
        guard let output = filter.outputImage,
              let cgImage = context.createCGImage(output, from: output.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
