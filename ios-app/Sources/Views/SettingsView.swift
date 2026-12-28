import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @AppStorage("tet_mode_enabled") private var isTetMode: Bool = true
    @AppStorage("auto_open_quick_setup_on_wifi") private var autoOpenQuickSetupOnWifi: Bool = true
    @Binding var isDarkMode: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                CafeTheme.background(isDarkMode).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Appearance & Bilingual Section
                        VStack(alignment: .leading, spacing: 14) {
                            Text(l10n.t("Giao diện & Ngôn ngữ", "Appearance & Language"))
                                .font(.headline)
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                            Toggle(isOn: $isDarkMode) {
                                Label(
                                    isDarkMode
                                        ? l10n.t("Chế độ Espresso Tối", "Espresso Dark Mode")
                                        : l10n.t("Chế độ Cà Phê Sữa Sáng", "Cafe Sữa Light Mode"),
                                    systemImage: isDarkMode ? "moon.stars.fill" : "cup.and.saucer.fill"
                                )
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }
                            .tint(CafeTheme.latte)

                            Toggle(isOn: $isTetMode) {
                                Label(
                                    l10n.t("Trang trí Tết (Hoa Đào & Hoa Mai)", "Tết Decorations (Peach & Apricot)"),
                                    systemImage: "sparkles"
                                )
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }
                            .tint(Color(hex: 0xC62828))

                            Toggle(isOn: $autoOpenQuickSetupOnWifi) {
                                Label(
                                    l10n.t("Tự mở Setup Nhanh khi vào Wi-Fi", "Auto-Open Quick Setup on Wi-Fi"),
                                    systemImage: "wifi.circle.fill"
                                )
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }
                            .tint(CafeTheme.latte)

                            Button {
                                Task {
                                    await networkMonitor.rescanCurrentWifi()
                                    client.handleWifiConnectedForQuickSetup(
                                        gatewayIP: networkMonitor.detectedGatewayIP,
                                        ssid: networkMonitor.detectedSSID,
                                        wifiSessionID: networkMonitor.wifiSessionID,
                                        autoOpenEnabled: true,
                                        force: true
                                    )
                                }
                            } label: {
                                Label(
                                    l10n.t("Nhận diện Wi-Fi & Mở Setup Nhanh ngay", "Detect Wi-Fi & Open Quick Setup Now"),
                                    systemImage: "bolt.horizontal.circle.fill"
                                )
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CafeTheme.latte.opacity(0.14))
                                .foregroundStyle(CafeTheme.latte)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Divider()

                            HStack {
                                Label(l10n.t("Ngôn ngữ ứng dụng", "App Language"), systemImage: "globe")
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Spacer()
                                Picker("", selection: $l10n.languageRaw) {
                                    ForEach(AppLanguage.allCases) { lang in
                                        Text(lang.displayName).tag(lang.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 170)
                            }

                            Button {
                                Task { await client.syncRouterLanguage(l10n.language) }
                            } label: {
                                Label(
                                    l10n.t("Đồng bộ ngôn ngữ sang Web LuCI", "Sync Language to LuCI Web"),
                                    systemImage: "arrow.triangle.2.circlepath.circle"
                                )
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CafeTheme.background(isDarkMode))
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                            }
                        }
                        .cafeCard(isDark: isDarkMode)

                        // Remote WAN Port Opening Card (Unified with Web & macOS)
                        NavigationLink {
                            RemoteWebView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "network.badge.shield.half.filled")
                                    .font(.title2)
                                    .foregroundStyle(CafeTheme.latte)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(l10n.t("Mở Port WAN & Truy cập Từ xa", "WAN Port Opening & Remote Access"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("HTTPS :8443 • SSH :2222 • WireGuard :51820 + BanIP", "HTTPS :8443 • SSH :2222 • WireGuard :51820 + BanIP"))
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

                        // OTA Updates Card (Firmware + iPhone App)
                        NavigationLink {
                            OTAUpdateView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(CafeTheme.crema)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(l10n.t("Cập nhật OTA (Firmware & App)", "OTA Updates (Firmware & App)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Tự động kiểm tra và nâng cấp không dây", "Check and install wireless updates"))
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

                        // Router Services Management
                        VStack(alignment: .leading, spacing: 12) {
                            Text(l10n.t("Dịch vụ trên BE7000", "BE7000 Services"))
                                .font(.headline)
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                            ForEach(client.services) { svc in
                                HStack(spacing: 12) {
                                    Image(systemName: svc.icon)
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.crema)
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(l10n.t(svc.titleVI, svc.titleEN))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        Text(l10n.t(svc.subtitleVI, svc.subtitleEN))
                                            .font(.caption)
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }

                                    Spacer()

                                    Button {
                                        Task { await client.restartService(svc.id) }
                                    } label: {
                                        Text(l10n.t("Khởi động lại", "Restart"))
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(CafeTheme.latte)
                                            .foregroundStyle(.white)
                                            .clipShape(Capsule())
                                    }
                                }
                                if svc.id != client.services.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .cafeCard(isDark: isDarkMode)

                        // Connection Info & Auto-Connect Settings
                        VStack(alignment: .leading, spacing: 10) {
                            Toggle(isOn: Binding(
                                get: { client.config.autoConnect },
                                set: { val in
                                    client.config.autoConnect = val
                                    client.saveConfig()
                                }
                            )) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(l10n.t("Tự động kết nối khi mở app", "Auto-Connect on Launch"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Tự chuyển LAN (ở nhà) ↔ 4G/5G từ xa (ra ngoài)", "Auto-switch LAN (home) ↔ 4G/5G Remote (away)"))
                                        .font(.caption2)
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                            }
                            .tint(CafeTheme.latte)

                            Divider()

                            HStack {
                                Text(l10n.t("Đường kết nối hiện tại", "Active Route"))
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                Spacer()
                                Text(client.activeRouteLabel)
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }

                            HStack {
                                Text(l10n.t("Máy chủ Router", "Router Host"))
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                Spacer()
                                Text(client.config.demoMode ? "Demo Mode" : client.config.host)
                                    .font(.subheadline.monospaced())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }

                            Button(role: .destructive) {
                                client.disconnect()
                            } label: {
                                Text(l10n.t("Ngắt kết nối", "Disconnect"))
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(CafeTheme.dangerRed.opacity(0.14))
                                    .foregroundStyle(CafeTheme.dangerRed)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .cafeCard(isDark: isDarkMode)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(l10n.t("Cài đặt", "Settings"))
        }
    }
}
