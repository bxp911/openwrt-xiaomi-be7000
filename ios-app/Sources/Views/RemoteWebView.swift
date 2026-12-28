import SwiftUI

enum RemoteWebMode: String, CaseIterable, Identifiable {
    case cloudflare = "cloudflare"
    case tailscale = "tailscale"
    case ddnsHttps = "ddns_https"
    case off = "off"

    var id: String { rawValue }

    func title(vi: Bool) -> String {
        switch self {
        case .cloudflare: return vi ? "Cloudflare Tunnel (Xuyên CGNAT)" : "Cloudflare Tunnel (Zero-Port)"
        case .tailscale: return vi ? "Tailscale HTTPS (Riêng tư)" : "Tailscale HTTPS (Private)"
        case .ddnsHttps: return vi ? "DDNS + HTTPS Cổng Riêng" : "DDNS + Custom HTTPS Port"
        case .off: return vi ? "Tắt truy cập ngoài (Chỉ LAN)" : "Disabled (LAN Only)"
        }
    }

    func subtitle(vi: Bool) -> String {
        switch self {
        case .cloudflare:
            return vi
                ? "Truy cập từ mọi trình duyệt qua tên miền riêng HTTPS. Không cần IP tĩnh, không mở cổng WAN."
                : "Access from any browser via custom HTTPS domain. No static IP or WAN port forwarding needed."
        case .tailscale:
            return vi
                ? "Tự cấp SSL MagicDNS (*.ts.net). Chỉ thiết bị trong tài khoản Tailscale của bạn mới vào được."
                : "Automatic MagicDNS SSL (*.ts.net). Only devices signed into your Tailscale account can access."
        case .ddnsHttps:
            return vi
                ? "Mở cổng HTTPS tùy chỉnh (mặc định 8443) trên IP Public + tường lửa BanIP bảo vệ."
                : "Opens a custom HTTPS port (default 8443) on public IP protected by BanIP."
        case .off:
            return vi ? "Đóng toàn bộ cổng WAN, chỉ quản trị trong mạng nội bộ." : "Closes external web access; local LAN only."
        }
    }

    var icon: String {
        switch self {
        case .cloudflare: return "cloud.fill"
        case .tailscale: return "lock.shield.fill"
        case .ddnsHttps: return "globe"
        case .off: return "hand.raised.fill"
        }
    }
}

struct RemoteWebView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var selectedMode: RemoteWebMode = .cloudflare
    @State private var domain: String = "be7000.yourdomain.com"
    @State private var tunnelToken: String = ""
    @State private var customPort: String = "8443"
    @State private var openWANSSH: Bool = false
    @State private var sshPort: String = "2222"
    @State private var openWANWG: Bool = true
    @State private var wgPort: String = "51820"
    @State private var openedPortURL: String?
    @State private var isApplying: Bool = false

    private var computedPortalURL: String {
        let clean = domain.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return "" }
        switch selectedMode {
        case .cloudflare, .tailscale:
            return "https://\(clean)/remote/"
        case .ddnsHttps:
            return "https://\(clean):\(customPort)/remote/"
        case .off:
            return ""
        }
    }

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // 0. Quick WAN Remote Port Opening Card (HTTPS 8443 / SSH 2222 / WG 51820)
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("Mở Port WAN truy cập Router từ xa", "Open WAN Ports for Remote Access"),
                            systemImage: "network.badge.shield.half.filled"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Text(l10n.t(
                            "Mở cổng HTTPS (8443) trên Firewall OpenWrt + uhttpd CORS + bảo vệ BanIP để App iOS & Web truy cập thẳng từ Internet.",
                            "Opens HTTPS (8443) on OpenWrt Firewall + uhttpd CORS + BanIP shield so iOS App & Web connect directly over the Internet."
                        ))
                        .font(.caption)
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("HTTPS Web/App").font(.caption2.bold()).foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("8443", text: $customPort)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("SSH Port").font(.caption2.bold()).foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("2222", text: $sshPort)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("WireGuard UDP").font(.caption2.bold()).foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("51820", text: $wgPort)
                                    .keyboardType(.numberPad)
                                    .padding(10)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }

                        Toggle(l10n.t("Mở thêm cổng SSH từ xa (:\(sshPort) → 22)", "Also open remote SSH (:\(sshPort) → 22)"), isOn: $openWANSSH)
                            .font(.caption.bold()).tint(CafeTheme.latte)
                        Toggle(l10n.t("Mở cổng WireGuard VPN (:\(wgPort)/udp)", "Open WireGuard VPN (:\(wgPort)/udp)"), isOn: $openWANWG)
                            .font(.caption.bold()).tint(CafeTheme.latte)

                        HStack(spacing: 10) {
                            Button {
                                Task {
                                    openedPortURL = await client.openRemoteWANPorts(
                                        httpsPort: customPort,
                                        openSSH: openWANSSH,
                                        sshPort: sshPort,
                                        openWG: openWANWG,
                                        wgPort: wgPort
                                    )
                                }
                            } label: {
                                Label(l10n.t("Mở Port ngay", "Open Ports Now"), systemImage: "lock.open.fill")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(CafeTheme.heroGradient)
                                    .foregroundStyle(Color(hex: 0xFFF8F0))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }

                            Button {
                                Task {
                                    await client.closeRemoteWANPorts()
                                    openedPortURL = nil
                                }
                            } label: {
                                Text(l10n.t("Đóng Port", "Close"))
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(CafeTheme.dangerRed.opacity(0.16))
                                    .foregroundStyle(CafeTheme.dangerRed)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        if let liveUrl = openedPortURL {
                            Text(l10n.t("Địa chỉ truy cập từ xa: \(liveUrl)", "Remote URL: \(liveUrl)"))
                                .font(.caption2.monospaced())
                                .foregroundStyle(CafeTheme.onlineGreen)
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Platform Mode Selector
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("Nền tảng truy cập Web từ xa", "Remote Web Access Platform"),
                            systemImage: "globe.badge.chevron.backward"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        ForEach(RemoteWebMode.allCases) { mode in
                            let active = (selectedMode == mode)
                            Button {
                                selectedMode = mode
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: mode.icon)
                                        .font(.title3)
                                        .foregroundStyle(active ? .white : CafeTheme.latte)
                                        .frame(width: 38, height: 38)
                                        .background(active ? CafeTheme.latte : CafeTheme.crema.opacity(0.2))
                                        .clipShape(Circle())

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(mode.title(vi: l10n.language == .vi))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        Text(mode.subtitle(vi: l10n.language == .vi))
                                            .font(.caption2)
                                            .multilineTextAlignment(.leading)
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }
                                    Spacer()
                                }
                                .padding(12)
                                .background(active ? CafeTheme.crema.opacity(isDarkMode ? 0.16 : 0.12) : CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(active ? CafeTheme.latte : CafeTheme.border(isDarkMode), lineWidth: active ? 1.5 : 1)
                                )
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Configuration Form
                    if selectedMode != .off {
                        VStack(alignment: .leading, spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(selectedMode == .tailscale
                                     ? l10n.t("Tên miền Tailscale MagicDNS", "Tailscale MagicDNS Hostname")
                                     : l10n.t("Tên miền truy cập từ xa (Domain / DDNS)", "Remote Domain / DDNS"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField(selectedMode == .tailscale ? "xiaomi-be7000.tailnet.ts.net" : "be7000.yourdomain.com", text: $domain)
                                    .keyboardType(.URL)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            if selectedMode == .cloudflare {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Cloudflare Tunnel Token")
                                        .font(.caption.bold())
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    SecureField("eyJhIjoi...", text: $tunnelToken)
                                        .padding(12)
                                        .background(CafeTheme.background(isDarkMode))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            } else if selectedMode == .ddnsHttps {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(l10n.t("Cổng HTTPS bảo mật", "Custom HTTPS Port"))
                                        .font(.caption.bold())
                                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    TextField("8443", text: $customPort)
                                        .keyboardType(.numberPad)
                                        .padding(12)
                                        .background(CafeTheme.background(isDarkMode))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }

                            Button {
                                Task {
                                    isApplying = true
                                    await client.applyRemoteWeb(
                                        mode: selectedMode,
                                        domain: domain,
                                        token: tunnelToken,
                                        port: customPort
                                    )
                                    isApplying = false
                                }
                            } label: {
                                HStack {
                                    if isApplying { ProgressView().tint(.white) }
                                    Image(systemName: "checkmark.shield.fill")
                                    Text(l10n.t("Kích hoạt truy cập Web từ xa", "Activate Remote Web Access"))
                                        .font(.subheadline.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(CafeTheme.heroGradient)
                                .foregroundStyle(Color(hex: 0xFFF8F0))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .disabled(isApplying)
                        }
                        .cafeCard(isDark: isDarkMode)
                    } else {
                        Button {
                            Task {
                                await client.applyRemoteWeb(mode: .off, domain: "", token: "", port: customPort)
                            }
                        } label: {
                            Text(l10n.t("Đóng truy cập từ xa (Chỉ LAN)", "Disable External Access"))
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(CafeTheme.dangerRed)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // Active Remote Web Portal Link Card
                    if !computedPortalURL.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label(l10n.t("Link Cổng Web Từ Xa (Cafe Sữa Portal)", "Remote Web Portal URL"), systemImage: "safari.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                            Text(computedPortalURL)
                                .font(.caption.monospaced())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            HStack(spacing: 10) {
                                Button {
                                    UIPasteboard.general.string = computedPortalURL
                                    client.showToast(l10n.t("Đã sao chép link Web từ xa!", "Copied Remote Web URL!"))
                                } label: {
                                    Label(l10n.t("Sao chép", "Copy"), systemImage: "doc.on.doc")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(CafeTheme.background(isDarkMode))
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                                }

                                if let url = URL(string: computedPortalURL) {
                                    Link(destination: url) {
                                        Label(l10n.t("Mở trên Safari", "Open in Safari"), systemImage: "arrow.up.right.square")
                                            .font(.caption.bold())
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(CafeTheme.latte)
                                            .foregroundStyle(.white)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                            }
                        }
                        .cafeCard(isDark: isDarkMode)
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Truy cập Web từ xa", "Remote Web Access"))
        .onAppear {
            selectedMode = client.remoteWebMode
            if !client.config.remoteHost.isEmpty {
                domain = client.config.remoteHost
            }
        }
    }
}
