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

                        // Coffee Shop Wi-Fi Captive Portal (Banner & Video)
                        NavigationLink {
                            CafePortalView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(Color(hex: 0xC62828).opacity(0.16))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "play.rectangle.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color(hex: 0xC62828))
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Trang Chào Wi-Fi Quán Cafe (Banner & Video)", "Coffee Shop Wi-Fi Portal (Banner & Video)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Tự phát Video quảng cáo, Banner & Đếm ngược khi vào Wi-Fi", "Auto-play promo video, banner & countdown on Wi-Fi join"))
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

struct CafePortalView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool
    @Environment(\.openURL) private var openURL

    @State private var shopName = "BE7000 Cafe & Tea"
    @State private var bannerTitle = "Chào mừng đến với BE7000 Cafe"
    @State private var videoUrl = ""
    @State private var bannerImageUrl = ""
    @State private var countdownSec = 5

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(l10n.t("☕ Cổng Chào Wi-Fi Quán Cafe", "☕ Coffee Shop Wi-Fi Portal"))
                            .font(.title3.bold())
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                        Text(l10n.t("Khi khách vào Wi-Fi sẽ tự hiện Banner thương hiệu, Video giới thiệu quán, đếm ngược và nút Kết nối Miễn phí / VIP.", "Guests automatically see your brand banner, auto-play promo video, countdown, and Free / VIP login on Wi-Fi join."))
                            .font(.caption)
                            .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.88))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(CafeTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.t("Cấu hình Banner & Video", "Banner & Video Settings"))
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        TextField(l10n.t("Tên quán / Thương hiệu", "Shop / Brand Name"), text: $shopName)
                            .textFieldStyle(.roundedBorder)
                        TextField(l10n.t("Tiêu đề Banner chào mừng", "Welcome Banner Title"), text: $bannerTitle)
                            .textFieldStyle(.roundedBorder)
                        TextField(l10n.t("Link Video MP4 (trống = Video Cafe Sữa Tết)", "MP4 Video URL (blank = Built-in Cafe Animation)"), text: $videoUrl)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        TextField(l10n.t("Link ảnh Banner nền (tùy chọn)", "Background Banner Image URL (optional)"), text: $bannerImageUrl)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)

                        Stepper(l10n.t("Đếm ngược xem quảng cáo: \(countdownSec) giây", "Watch countdown: \(countdownSec)s"), value: $countdownSec, in: 0...30)
                            .font(.subheadline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Button {
                            Task {
                                await client.applyCafePortal(
                                    enabled: true,
                                    shopName: shopName,
                                    bannerTitle: bannerTitle,
                                    videoUrl: videoUrl,
                                    bannerImageUrl: bannerImageUrl,
                                    countdownSec: countdownSec
                                )
                            }
                        } label: {
                            Label(l10n.t("Bật Trang Chào Quán Cafe", "Enable Coffee Shop Portal"), systemImage: "play.circle.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CafeTheme.heroGradient)
                                .foregroundStyle(Color(hex: 0xFFF8F0))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        HStack(spacing: 10) {
                            Button {
                                var comps = URLComponents(string: "https://be7000-cafe-web.vercel.app/portal")
                                comps?.queryItems = [
                                    URLQueryItem(name: "shop", value: shopName),
                                    URLQueryItem(name: "title", value: bannerTitle),
                                    URLQueryItem(name: "video", value: videoUrl),
                                    URLQueryItem(name: "banner", value: bannerImageUrl),
                                    URLQueryItem(name: "sec", value: "\(countdownSec)")
                                ]
                                if let u = comps?.url { openURL(u) }
                            } label: {
                                Label(l10n.t("Xem thử Banner & Video", "Live Preview"), systemImage: "eye.fill")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.latte.opacity(0.14))
                                    .foregroundStyle(CafeTheme.latte)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Button {
                                Task {
                                    await client.applyCafePortal(
                                        enabled: false,
                                        shopName: shopName,
                                        bannerTitle: bannerTitle,
                                        videoUrl: videoUrl,
                                        bannerImageUrl: bannerImageUrl,
                                        countdownSec: countdownSec
                                    )
                                }
                            } label: {
                                Text(l10n.t("Tắt Trang Chào", "Disable"))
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
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Trang Chào Quán Cafe", "Cafe Wi-Fi Portal"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
