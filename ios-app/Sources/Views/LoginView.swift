import SwiftUI

struct LoginView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @Binding var isDarkMode: Bool

    @State private var showQRScanner: Bool = false

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    // Top bar: Language & Theme quick toggle
                    HStack {
                        Button {
                            l10n.toggle()
                        } label: {
                            Label(l10n.language.shortBadge, systemImage: "globe")
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(CafeTheme.card(isDarkMode))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                        }
                        Spacer()
                        Button {
                            isDarkMode.toggle()
                        } label: {
                            Image(systemName: isDarkMode ? "sun.max.fill" : "moon.fill")
                                .padding(8)
                                .background(CafeTheme.card(isDarkMode))
                                .clipShape(Circle())
                                .overlay(Circle().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                        }
                    }

                    // Hero Header with Custom Cafe Wi-Fi Logo
                    VStack(spacing: 12) {
                        Image("CafeWifiLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 92, height: 92)
                            .shadow(color: Color.black.opacity(0.28), radius: 10, y: 5)
                        Text("Xiaomi BE7000")
                            .font(.title.bold())
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                        Text(l10n.t("OpenWrt • Giao diện Cà Phê Sữa", "OpenWrt • Cafe Sữa Edition"))
                            .font(.subheadline)
                            .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.88))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                    .background(CafeTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: CafeTheme.espresso.opacity(0.22), radius: 14, y: 8)

                    // Connection Form Card
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: $client.config.demoMode) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Chế độ xem thử (Demo Mode)", "Demo Mode"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Trải nghiệm giao diện mà không cần router thật", "Preview dashboard without a live router"))
                                    .font(.caption)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        if !client.config.demoMode {
                            Divider()

                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Chế độ điều khiển (Online / Offline)", "Control Mode (Online / Offline)"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                Picker("", selection: $client.config.connectionMode) {
                                    ForEach(ConnectionMode.allCases) { mode in
                                        Text(mode.label(vi: l10n.language == .vi)).tag(mode)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("IP nội bộ LAN (Điều khiển Offline)", "Local LAN IP (Offline Control)"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("192.168.1.1", text: $client.config.host)
                                    .keyboardType(.URL)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Địa chỉ từ xa DDNS / Tailscale (Điều khiển Online)", "Remote DDNS / Tailscale (Online Control)"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("be7000.tailnet.ts.net", text: $client.config.remoteHost)
                                    .keyboardType(.URL)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Tài khoản", "Username"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("root", text: $client.config.username)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Mật khẩu", "Password"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                SecureField("••••••••", text: $client.config.password)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Toggle(l10n.t("Kết nối bảo mật HTTPS", "Use HTTPS"), isOn: $client.config.useHTTPS)
                                .font(.subheadline)
                                .tint(CafeTheme.latte)

                            Toggle(l10n.t("Tự động kết nối khi mở app (Wi-Fi & 4G/5G)", "Auto-connect on launch (Wi-Fi & 4G/5G)"), isOn: $client.config.autoConnect)
                                .font(.subheadline)
                                .tint(CafeTheme.latte)

                            Button {
                                showQRScanner = true
                            } label: {
                                HStack {
                                    Image(systemName: "qrcode.viewfinder")
                                    Text(l10n.t("Quét mã QR Router để điền nhanh", "Scan Router QR to Auto-Fill"))
                                        .font(.subheadline.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(CafeTheme.background(isDarkMode))
                                .foregroundStyle(CafeTheme.latte)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                                .overlay(RoundedRectangle(cornerRadius: 11).stroke(CafeTheme.latte.opacity(0.6), lineWidth: 1))
                            }
                        }

                        Button {
                            Task { await client.connect(phoneNetwork: networkMonitor.networkType) }
                        } label: {
                            HStack {
                                if client.isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                    Text(client.config.demoMode
                                         ? l10n.t("Vào chế độ Demo", "Enter Demo Mode")
                                         : l10n.t("Kết nối tới BE7000", "Connect to BE7000"))
                                        .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(CafeTheme.heroGradient)
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .disabled(client.isLoading)
                        .padding(.top, 6)
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(20)
            }
        }
        .sheet(isPresented: $showQRScanner) {
            QRScannerSheet { p in
                client.config.demoMode = false
                if let h = p.host, !h.isEmpty { client.config.host = h }
                if let r = p.remoteHost, !r.isEmpty { client.config.remoteHost = r }
                if let u = p.username, !u.isEmpty { client.config.username = u }
                if let pw = p.routerPassword, !pw.isEmpty { client.config.password = pw }
                client.saveConfig()
                client.showToast(l10n.t("Đã quét QR & tự điền thông tin Router!", "Router info filled from QR!"))
            }
            .environmentObject(l10n)
        }
    }
}
