import SwiftUI

struct HardwareMaxView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var cpuMode: String = "performance"
    @State private var portsMode: String = "standard"
    @State private var wifi7MLO: Bool = true
    @State private var wifi7TWT: Bool = true
    @State private var wifi7BW160: Bool = true
    @State private var usbSamba: Bool = true
    @State private var usbTimeMachine: Bool = true
    @State private var usbDLNA: Bool = true
    @State private var usbAria2: Bool = false

    @State private var cpuMhz: Int = 1500
    @State private var cpuTemp: Int = 48
    @State private var usbStatus: String = "USB 3.0 5Gbps Ready"

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Hero Silicon Banner
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "cpu.fill")
                                .font(.title)
                                .foregroundStyle(Color(hex: 0xFFE0B2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Khai thác tối đa Phần cứng BE7000", "BE7000 Full Silicon Unleashed"))
                                    .font(.title3.bold())
                                    .foregroundStyle(Color(hex: 0xFFF8F0))
                                Text("IPQ9554 4×A73 • 1GB DDR4 • 4×2.5G • Wi-Fi 7 • USB 3.0")
                                    .font(.caption)
                                    .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.88))
                            }
                            Spacer()
                        }
                        Divider().overlay(Color.white.opacity(0.22))
                        HStack {
                            Label("\(cpuMhz) MHz", systemImage: "speedometer")
                            Spacer()
                            Label("\(cpuTemp)°C", systemImage: "thermometer.medium")
                            Spacer()
                            Label("1024 MB DDR4", systemImage: "memorychip")
                        }
                        .font(.caption.bold())
                        .foregroundStyle(Color(hex: 0xFFF8F0))
                    }
                    .padding(18)
                    .background(CafeTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    // v3.0 1-Tap Full Silicon Unleashed Card
                    VStack(alignment: .leading, spacing: 12) {
                        Label(l10n.t("Công nghệ Mới nhất v3.0 (Mở khóa toàn bộ Silicon)", "Next-Gen v3.0 Stack (Unleash Full Silicon)"), systemImage: "sparkles")
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Button {
                            Task {
                                await client.applyHardwareV3Action(
                                    method: "boost_all",
                                    label: l10n.t("Toàn bộ v3.0 Max Silicon (PPE 10G + BBR + DoQ + Wi-Fi 7 MLO + ZRAM)", "Full v3.0 Max Silicon Active")
                                )
                            }
                        } label: {
                            HStack {
                                Image(systemName: "bolt.shield.fill")
                                Text(l10n.t("Kích hoạt Toàn bộ v3.0 Max Silicon (1 Chạm)", "Activate All v3.0 Max Silicon (1 Tap)"))
                                    .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(CafeTheme.heroGradient)
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            v3MiniButton(icon: "network", title: "PPE 10G + BBR", sub: "131K Conntrack", method: "nextgen_net")
                            v3MiniButton(icon: "lock.shield.fill", title: "DNS DoQ / DoH3", sub: "DNSSEC + 10K Cache", method: "encrypted_dns")
                            v3MiniButton(icon: "globe.badge.chevron.backward", title: "WireGuard 2.5G", sub: "+ Tailscale Exit", method: "vpn_turbo")
                            v3MiniButton(icon: "memorychip.fill", title: "ZRAM LZ4 1.5G", sub: "+ USB 3.0 Docker", method: "zram_docker")
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 1. Qualcomm IPQ9554 CPU Governor & 1GB DDR4 Tuning
                    VStack(alignment: .leading, spacing: 12) {
                        Label(l10n.t("CPU IPQ9554 (4 nhân Cortex-A73 @ 1.5GHz)", "IPQ9554 CPU (Quad A73 @ 1.5GHz)"), systemImage: "cpu")
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Picker("", selection: $cpuMode) {
                            Text(l10n.t("Max 1.5GHz", "Max 1.5GHz")).tag("performance")
                            Text(l10n.t("Cân bằng", "Balanced")).tag("balanced")
                            Text(l10n.t("Mát máy", "Cool")).tag("eco")
                        }
                        .pickerStyle(.segmented)

                        Button {
                            Task { await client.applyHardwareCPU(mode: cpuMode) }
                        } label: {
                            Text(l10n.t("Áp dụng Xung nhịp CPU & Tối ưu 1GB DDR4", "Apply CPU Governor & 1GB DDR4 Tuning"))
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(CafeTheme.latte)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 2. 4x 2.5Gbps Ethernet Port Matrix
                    VStack(alignment: .leading, spacing: 12) {
                        Label(l10n.t("Ma trận 4 Cổng 2.5Gbps (Tổng 10Gbps)", "4× 2.5Gbps Ethernet Matrix"), systemImage: "cable.connector.horizontal")
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        portOption("standard", title: l10n.t("Tiêu chuẩn (1 WAN + 3 LAN 2.5G)", "Standard (1 WAN + 3 LAN 2.5G)"), sub: l10n.t("Cân bằng cho gia đình & văn phòng", "Balanced for home & office"))
                        portOption("dual_wan", title: l10n.t("Gộp 2 Đường Truyền Dual-WAN (5Gbps)", "Dual-WAN Load Balance & Failover (5Gbps)"), sub: l10n.t("Cộng gộp băng thông 2 nhà mạng + tự chuyển dự phòng mwan3", "Combine 2 ISP lines + automatic failover via mwan3"))
                        portOption("lacp_5g", title: l10n.t("Gộp 2 Cổng LAN LACP 802.3ad (5Gbps NAS)", "Dual-LAN LACP 802.3ad Bonding (5Gbps NAS)"), sub: l10n.t("Tăng gấp đôi tốc độ truyền file tới NAS / PC 5Gbps", "Double throughput to 5Gbps NAS / Switch"))
                        portOption("gaming_port", title: l10n.t("Cổng LAN1 2.5G Chuyên Game (DSCP CS4)", "Dedicated 2.5G Gaming Port (DSCP CS4)"), sub: l10n.t("Ưu tiên tuyệt đối gói tin Game/Voice giảm giật lag", "Hardware priority queue for ultra-low ping"))

                        Button {
                            Task { await client.applyHardwarePorts(mode: portsMode) }
                        } label: {
                            Text(l10n.t("Áp dụng Chế độ 4 Cổng 2.5G", "Apply 4× 2.5G Port Mode"))
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(CafeTheme.heroGradient)
                                .foregroundStyle(Color(hex: 0xFFF8F0))
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 3. Wi-Fi 7 Full Silicon (4K-QAM, 160MHz, MLO, OFDMA, TWT)
                    VStack(alignment: .leading, spacing: 12) {
                        Label(l10n.t("Mở khóa Full Sóng Wi-Fi 7 (4096-QAM)", "Unlock Full Wi-Fi 7 Silicon (4096-QAM)"), systemImage: "wifi.router.fill")
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Toggle(l10n.t("MLO (Multi-Link Operation) + 4×4 MU-MIMO", "MLO (Multi-Link Operation) + 4×4 MU-MIMO"), isOn: $wifi7MLO)
                            .font(.subheadline).tint(CafeTheme.latte)
                        Toggle(l10n.t("Băng thông rộng 160 MHz (Max tốc độ Wi-Fi 7)", "160 MHz Wide Channel (Max Wi-Fi 7 Speed)"), isOn: $wifi7BW160)
                            .font(.subheadline).tint(CafeTheme.latte)
                        Toggle(l10n.t("TWT (Tiết kiệm pin cho iPhone 16 Pro Max)", "TWT (Battery Saver for iPhone 16 Pro Max)"), isOn: $wifi7TWT)
                            .font(.subheadline).tint(CafeTheme.latte)

                        Button {
                            Task { await client.applyHardwareWifi7(mlo: wifi7MLO, twt: wifi7TWT, bw160: wifi7BW160) }
                        } label: {
                            Text(l10n.t("Kích hoạt Wi-Fi 7 Full Silicon", "Activate Wi-Fi 7 Full Silicon"))
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(CafeTheme.latte)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 4. USB 3.0 5Gbps Private Cloud & NAS
                    VStack(alignment: .leading, spacing: 12) {
                        Label(l10n.t("Cổng USB 3.0 (5Gbps) — Đám mây & NAS cá nhân", "USB 3.0 (5Gbps) — Private Cloud & NAS"), systemImage: "externaldrive.fill")
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Text(usbStatus)
                            .font(.caption)
                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                        Toggle(l10n.t("Samba4 SMB3 (Chia sẻ ổ cứng tốc độ cao)", "Samba4 SMB3 High-Speed File Share"), isOn: $usbSamba)
                            .font(.subheadline).tint(CafeTheme.latte)
                        Toggle(l10n.t("Apple Time Machine (Sao lưu Mac tự động)", "Apple Time Machine (Auto Mac Backup)"), isOn: $usbTimeMachine)
                            .font(.subheadline).tint(CafeTheme.latte)
                        Toggle(l10n.t("MiniDLNA (Phát phim 4K ra Smart TV)", "MiniDLNA (4K Smart TV Media Server)"), isOn: $usbDLNA)
                            .font(.subheadline).tint(CafeTheme.latte)
                        Toggle(l10n.t("Aria2 Downloader (Tải file nền 24/7)", "Aria2 Downloader (24/7 Background Fetch)"), isOn: $usbAria2)
                            .font(.subheadline).tint(CafeTheme.latte)

                        Button {
                            Task { await client.applyHardwareUSBNas(samba: usbSamba, timeMachine: usbTimeMachine, dlna: usbDLNA, aria2: usbAria2) }
                        } label: {
                            Text(l10n.t("Bật Hệ thống USB 3.0 NAS", "Apply USB 3.0 NAS Services"))
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(CafeTheme.heroGradient)
                                .foregroundStyle(Color(hex: 0xFFF8F0))
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                        }
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Phần cứng BE7000", "BE7000 Hardware"))
        .task {
            if let info = await client.fetchHardwareStatus() {
                cpuMhz = info.cpuMhz
                cpuTemp = info.cpuTemp
                portsMode = info.portsMode
                usbStatus = info.usbStatus
            }
        }
    }

    private func v3MiniButton(icon: String, title: String, sub: String, method: String) -> some View {
        Button {
            Task { await client.applyHardwareV3Action(method: method, label: "\(title) (\(sub))") }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundStyle(CafeTheme.latte)
                Text(title)
                    .font(.caption.bold())
                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                Text(sub)
                    .font(.caption2)
                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(11)
            .background(CafeTheme.background(isDarkMode))
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
        }
    }

    private func portOption(_ id: String, title: String, sub: String) -> some View {
        let active = (portsMode == id)
        return Button {
            portsMode = id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                    Text(sub)
                        .font(.caption2)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                }
                Spacer()
                if active {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(CafeTheme.onlineGreen)
                }
            }
            .padding(11)
            .background(active ? CafeTheme.crema.opacity(isDarkMode ? 0.18 : 0.14) : CafeTheme.background(isDarkMode))
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(active ? CafeTheme.latte : CafeTheme.border(isDarkMode), lineWidth: active ? 1.5 : 1))
        }
    }
}
