import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @EnvironmentObject var ota: OTAUpdateManager
    @AppStorage("tet_mode_enabled") private var isTetMode: Bool = true
    @Binding var isDarkMode: Bool
    @State private var showRebootAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                CafeTheme.background(isDarkMode).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        if isTetMode {
                            TetGreetingBanner(vi: l10n.language == .vi)
                        }

                        // Hero Status Banner
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                Image("CafeWifiLogo")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 48, height: 48)
                                    .shadow(color: Color.black.opacity(0.22), radius: 6, y: 3)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(client.status.model)
                                        .font(.title2.bold())
                                        .foregroundStyle(Color(hex: 0xFFF8F0))
                                    Text(client.status.firmware)
                                        .font(.caption)
                                        .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.85))
                                }
                                Spacer()
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(client.status.isOnline ? Color.green : Color.red)
                                        .frame(width: 8, height: 8)
                                    Text(client.status.isOnline ? "Online" : "Offline")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.18))
                                .clipShape(Capsule())
                            }

                            Divider().overlay(Color.white.opacity(0.25))

                            HStack {
                                Label(client.status.uptimeFormatted, systemImage: "clock")
                                Spacer()
                                Label(networkMonitor.networkType.label(vi: l10n.language == .vi) + " • " + client.activeRouteLabel, systemImage: networkMonitor.networkType.icon)
                                    .lineLimit(1)
                            }
                            .font(.caption)
                            .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.9))
                        }
                        .padding(20)
                        .background(CafeTheme.heroGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: CafeTheme.espresso.opacity(0.2), radius: 12, y: 6)

                        // Live Dual-OTA Update Notification Banner (Firmware + iOS App)
                        if ota.hasAnyUpdate {
                            NavigationLink {
                                OTAUpdateView(isDarkMode: $isDarkMode)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "arrow.down.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(CafeTheme.onlineGreen)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(l10n.t("Có bản cập nhật OTA mới!", "New OTA Update Available!"))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        Text(l10n.t("Nhấn để cập nhật Firmware BE7000 & App iPhone", "Tap to update BE7000 Firmware & iPhone App"))
                                            .font(.caption)
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }
                                    Spacer()
                                    Text("OTA")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(CafeTheme.onlineGreen.opacity(0.18))
                                        .foregroundStyle(CafeTheme.onlineGreen)
                                        .clipShape(Capsule())
                                }
                                .cafeCard(isDark: isDarkMode)
                            }
                        }

                        // 1-Click Quick Setup Wizard Card
                        NavigationLink {
                            QuickSetupView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.latte)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "wand.and.stars")
                                        .font(.title3)
                                        .foregroundStyle(Color(hex: 0xFFF8F0))
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Setup nhanh Router (4 bước)", "Quick Router Setup (4 Steps)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("Cấu hình WAN, Wi-Fi 7, MU-MIMO, TurboNet & IPTV trong 30 giây", "Configure WAN, Wi-Fi 7, MU-MIMO, TurboNet & IPTV in 30s"))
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

                        // Hardware Metrics Grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            MetricCard(
                                title: l10n.t("Tải CPU (1p)", "CPU Load (1m)"),
                                value: String(format: "%.2f", client.status.cpuLoad1m),
                                subtitle: "IPQ9554 • 4 Core",
                                icon: "cpu",
                                isDark: isDarkMode
                            )

                            MetricCard(
                                title: l10n.t("Thiết bị kết nối", "Connected"),
                                value: "\(client.devices.count)",
                                subtitle: l10n.t("Đang hoạt động", "Active clients"),
                                icon: "laptopcomputer.and.iphone",
                                isDark: isDarkMode
                            )
                        }

                        // BE7000 Full Hardware Unleashing Card
                        NavigationLink {
                            HardwareMaxView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.heroGradient)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "cpu.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color(hex: 0xFFF8F0))
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Khai thác tối đa Phần cứng BE7000", "BE7000 Full Hardware Max"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t("IPQ9554 1.5GHz • 4×2.5G Dual-WAN/LACP • Wi-Fi 7 MLO • USB 3.0 NAS", "IPQ9554 1.5GHz • 4×2.5G Dual-WAN/LACP • Wi-Fi 7 MLO • USB 3.0 NAS"))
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

                        // TurboNet Maximum Acceleration Shortcut Card
                        NavigationLink {
                            TurboBoostView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.24))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "bolt.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Tăng tốc mạng tối đa (TurboNet)", "TurboNet Max Acceleration"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text("\(client.turboProfile.title(vi: l10n.language == .vi)) • TCP \(client.turboTcpCC.uppercased()) • 4-Core RPS")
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

                        // Premium Multi-Platform Ad-Blocking Card
                        NavigationLink {
                            AdBlockView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.24))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "shield.checkered")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Chặn quảng cáo Cao Cấp (Mọi App & TV)", "Premium AdBlock (All Apps & TVs)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text("\(client.adBlockProfile.title(vi: l10n.language == .vi)) • HaGeZi + OISD + ABPVN")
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

                        // IPTV Shortcut Card
                        NavigationLink {
                            IPTVView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.24))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "tv.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Truyền hình IPTV (Viettel / VNPT / FPT)", "IPTV Streaming (IGMP & UDPXY)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text("\(client.iptvISP.displayName) • UDPXY & IGMP Snooping • \(client.iptvEnabled ? "ON" : "OFF")")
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

                        // Remote Web Access Platform Card
                        NavigationLink {
                            RemoteWebView(isDarkMode: $isDarkMode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(CafeTheme.crema.opacity(0.24))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "safari.fill")
                                        .font(.title3)
                                        .foregroundStyle(CafeTheme.latte)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(l10n.t("Truy cập Web từ xa (Cloudflare / Tailscale)", "Remote Web Portal (Cloudflare / Tailscale)"))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(client.remoteWebMode.title(vi: l10n.language == .vi))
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

                        // RAM Usage Bar Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label(l10n.t("Bộ nhớ RAM (1GB DDR4)", "RAM Usage (1GB DDR4)"), systemImage: "memorychip")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Spacer()
                                Text("\(Int(client.status.memoryPercent * 100))%")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.latte)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(CafeTheme.border(isDarkMode))
                                    Capsule()
                                        .fill(CafeTheme.progressGradient)
                                        .frame(width: geo.size.width * client.status.memoryPercent)
                                }
                            }
                            .frame(height: 10)

                            Text("\(Int(client.status.memoryUsedMB)) MB / \(Int(client.status.memoryTotalMB)) MB")
                                .font(.caption)
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                        }
                        .cafeCard(isDark: isDarkMode)

                        // Quick Actions Card
                        VStack(alignment: .leading, spacing: 12) {
                            Text(l10n.t("Điều khiển nhanh", "Quick Controls"))
                                .font(.headline)
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                QuickActionButton(
                                    title: l10n.t("Tải lại Mạng", "Restart Network"),
                                    icon: "arrow.triangle.2.circlepath",
                                    isDark: isDarkMode
                                ) {
                                    Task { await client.restartService("network") }
                                }

                                QuickActionButton(
                                    title: l10n.t("Tải lại DNS", "Restart DNS"),
                                    icon: "network.badge.shield.half.filled",
                                    isDark: isDarkMode
                                ) {
                                    Task { await client.restartService("dnsmasq") }
                                }

                                QuickActionButton(
                                    title: l10n.t("Đồng bộ EN/VI", "Sync LuCI EN/VI"),
                                    icon: "globe.asia.australia.fill",
                                    isDark: isDarkMode
                                ) {
                                    l10n.toggle()
                                    Task { await client.syncRouterLanguage(l10n.language) }
                                }

                                QuickActionButton(
                                    title: l10n.t("Khởi động lại", "Reboot Router"),
                                    icon: "power",
                                    tint: CafeTheme.dangerRed,
                                    isDark: isDarkMode
                                ) {
                                    showRebootAlert = true
                                }
                            }
                        }
                        .cafeCard(isDark: isDarkMode)
                    }
                    .padding(16)
                }
                .refreshable {
                    await client.refreshAll()
                }
            }
            .navigationTitle(l10n.t("Tổng quan", "Dashboard"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        l10n.toggle()
                    } label: {
                        Text(l10n.language.shortBadge)
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(CafeTheme.card(isDarkMode))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                    }
                }
            }
            .alert(l10n.t("Khởi động lại Xiaomi BE7000?", "Reboot Xiaomi BE7000?"), isPresented: $showRebootAlert) {
                Button(l10n.t("Hủy", "Cancel"), role: .cancel) {}
                Button(l10n.t("Khởi động lại", "Reboot"), role: .destructive) {
                    Task { await client.rebootRouter() }
                }
            } message: {
                Text(l10n.t("Kết nối Wi-Fi sẽ tạm gián đoạn khoảng 60 giây.", "Wi-Fi will disconnect for about 60 seconds."))
            }
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let isDark: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(CafeTheme.crema)
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(CafeTheme.primaryText(isDark))
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(CafeTheme.secondaryText(isDark))
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(CafeTheme.secondaryText(isDark).opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cafeCard(isDark: isDark)
    }
}

private struct QuickActionButton: View {
    let title: String
    let icon: String
    var tint: Color = CafeTheme.roasted
    let isDark: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(isDark && tint == CafeTheme.roasted ? CafeTheme.crema : tint)
                Text(title)
                    .font(.caption.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(CafeTheme.primaryText(isDark))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(CafeTheme.background(isDark))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CafeTheme.border(isDark), lineWidth: 1)
            )
        }
    }
}
