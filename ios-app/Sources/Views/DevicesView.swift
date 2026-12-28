import SwiftUI

struct DevicesView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool
    @State private var searchText = ""

    private var filteredDevices: [ConnectedDevice] {
        guard !searchText.isEmpty else { return client.devices }
        return client.devices.filter {
            $0.hostname.localizedCaseInsensitiveContains(searchText) ||
            $0.ipAddress.localizedCaseInsensitiveContains(searchText) ||
            $0.macAddress.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CafeTheme.background(isDarkMode).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 12) {
                        // Unified Security & IPTV Quick Access (Matches Web & macOS)
                        HStack(spacing: 10) {
                            NavigationLink {
                                AdBlockView(isDarkMode: $isDarkMode)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Image(systemName: "shield.checkered")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                    Text(l10n.t("Chặn Ads TikTok/FB", "AdBlock TikTok/FB"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text("DNS + QUIC 443")
                                        .font(.caption2)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .cafeCard(isDark: isDarkMode)
                            }

                            NavigationLink {
                                IPTVView(isDarkMode: $isDarkMode)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Image(systemName: "tv.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.crema)
                                    Text(l10n.t("Truyền hình IPTV", "IPTV Multicast"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text("Viettel • VNPT • FPT")
                                        .font(.caption2)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .cafeCard(isDark: isDarkMode)
                            }
                        }

                        // Sync Devices & Credentials from Old Wi-Fi Router
                        NavigationLink {
                            WifiSyncView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.22))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Đồng bộ thiết bị từ Wi-Fi cũ", "Sync Devices from Old Wi-Fi"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Nhân bản SSID/Mật khẩu & Giữ nguyên IP tĩnh cũ", "Clone Old SSID/Pass & Preserve Static IPs"))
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

                        ForEach(filteredDevices) { dev in
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.2))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: iconForDevice(dev.hostname))
                                        .foregroundStyle(CafeTheme.latte)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(dev.hostname)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(dev.ipAddress)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    Text("\(dev.macAddress) • \(dev.interfaceName)")
                                        .font(.caption2)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode).opacity(0.8))
                                }

                                Spacer()

                                Button {
                                    client.showToast(l10n.t("Đã gửi Wake-on-LAN tới \(dev.hostname)", "Sent Wake-on-LAN to \(dev.hostname)"))
                                } label: {
                                    Image(systemName: "bolt.fill")
                                        .font(.caption)
                                        .padding(8)
                                        .background(CafeTheme.background(isDarkMode))
                                        .foregroundStyle(CafeTheme.crema)
                                        .clipShape(Circle())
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
            .searchable(text: $searchText, prompt: l10n.t("Tìm tên, IP hoặc MAC...", "Search name, IP, or MAC..."))
            .navigationTitle(l10n.t("Thiết bị (\(filteredDevices.count))", "Devices (\(filteredDevices.count))"))
        }
    }

    private func iconForDevice(_ name: String) -> String {
        let lower = name.lowercased()
        if lower.contains("iphone") || lower.contains("phone") { return "iphone" }
        if lower.contains("mac") || lower.contains("laptop") { return "laptopcomputer" }
        if lower.contains("tv") { return "tv" }
        if lower.contains("pc") || lower.contains("gaming") { return "desktopcomputer" }
        return "wifi"
    }
}
