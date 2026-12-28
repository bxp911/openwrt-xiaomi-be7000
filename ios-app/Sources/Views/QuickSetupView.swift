import SwiftUI

struct QuickSetupView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool
    var autoDetectedBanner: String? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var step: Int = 1

    // Step 1: WAN + IPTV
    @State private var wanProto: String = "dhcp" // "dhcp" or "pppoe"
    @State private var pppoeUser: String = ""
    @State private var pppoePass: String = ""
    @State private var enableIPTV: Bool = false
    @State private var iptvISP: IPTVISP = .viettel

    // Step 2: Wi-Fi 7 (Merged or Split)
    @State private var bandMode: WifiBandMode = .merged
    @State private var ssid2G: String = "BE7000_Cafe"
    @State private var ssid5G: String = "BE7000_Cafe_5G"
    @State private var wifiPass: String = ""
    @State private var showWifiPass: Bool = false

    // Step 3: TurboNet & Language
    @State private var turboProfile: TurboProfile = .maxSpeed
    @State private var luciLang: AppLanguage = .vi

    @State private var isApplying: Bool = false
    @State private var finished: Bool = false
    @State private var showQRScanner: Bool = false
    @State private var showShareQR: Bool = false
    @State private var lastScannedSummary: String?

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            VStack(spacing: 0) {
                // Step Progress Header
                HStack(spacing: 8) {
                    ForEach(1...4, id: \.self) { idx in
                        Capsule()
                            .fill(idx <= step ? CafeTheme.latte : CafeTheme.border(isDarkMode))
                            .frame(height: 6)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)

                ScrollView {
                    VStack(spacing: 16) {
                        if let banner = autoDetectedBanner, !banner.isEmpty, !finished {
                            HStack(spacing: 10) {
                                Image(systemName: "wifi.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(Color(hex: 0x2E7D32))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(l10n.t("Tự động nhận diện Wi-Fi thành công", "Wi-Fi Auto-Detected"))
                                        .font(.caption.bold())
                                        .foregroundStyle(Color(hex: 0x2E7D32))
                                    Text(banner)
                                        .font(.caption2)
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(Color(hex: 0x2E7D32).opacity(0.12))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x2E7D32).opacity(0.35), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        if !finished {
                            // 1-Tap QR Scan Banner for Instant Router Setup
                            Button {
                                showQRScanner = true
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "qrcode.viewfinder")
                                        .font(.title2)
                                        .foregroundStyle(Color(hex: 0xFFE0B2))
                                        .frame(width: 44, height: 44)
                                        .background(Color.white.opacity(0.16))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(l10n.t("Quét mã QR để Setup nhanh", "Scan QR Code for Instant Setup"))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(Color(hex: 0xFFF8F0))
                                        Text(lastScannedSummary ?? l10n.t("Quét QR dưới đáy Router hoặc QR cấu hình BE7000 để tự điền", "Scan router sticker QR or BE7000 setup QR to auto-fill"))
                                            .font(.caption2)
                                            .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.86))
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.bold())
                                        .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.8))
                                }
                                .padding(14)
                                .background(CafeTheme.heroGradient)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }

                        if finished {
                            completedCard
                        } else {
                            switch step {
                            case 1: step1WAN
                            case 2: step2WiFi
                            case 3: step3Performance
                            default: step4Review
                            }
                        }
                    }
                    .padding(16)
                }

                // Bottom Navigation Buttons
                if !finished {
                    HStack(spacing: 12) {
                        if step > 1 {
                            Button {
                                withAnimation { step -= 1 }
                            } label: {
                                Text(l10n.t("Quay lại", "Back"))
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(CafeTheme.card(isDarkMode))
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                            }
                        }

                        Button {
                            if step < 4 {
                                withAnimation { step += 1 }
                            } else {
                                runSetup()
                            }
                        } label: {
                            HStack {
                                if isApplying { ProgressView().tint(.white) }
                                Text(step < 4
                                     ? l10n.t("Tiếp tục", "Next")
                                     : l10n.t("Áp dụng Setup nhanh", "Apply Quick Setup"))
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
                    .padding(16)
                    .background(CafeTheme.background(isDarkMode))
                }
            }
        }
        .navigationTitle(l10n.t("Setup nhanh (\(step)/4)", "Quick Setup (\(step)/4)"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showQRScanner = true
                } label: {
                    Image(systemName: "qrcode.viewfinder")
                        .foregroundStyle(CafeTheme.latte)
                }
            }
        }
        .sheet(isPresented: $showQRScanner) {
            QRScannerSheet { payload in
                applyScannedPayload(payload)
            }
            .environmentObject(l10n)
        }
        .sheet(isPresented: $showShareQR) {
            shareSetupQRSheet
        }
    }

    // MARK: - Step 1: WAN & IPTV
    private var step1WAN: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(l10n.t("Bước 1: Kết nối Internet (WAN)", "Step 1: Internet Connection (WAN)"), systemImage: "globe")
                .font(.headline)
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

            Picker("", selection: $wanProto) {
                Text(l10n.t("DHCP Tự động", "Auto DHCP")).tag("dhcp")
                Text("PPPoE (Cáp quang)").tag("pppoe")
            }
            .pickerStyle(.segmented)

            if wanProto == "pppoe" {
                TextField(l10n.t("Tài khoản PPPoE (nhà mạng cấp)", "PPPoE Username"), text: $pppoeUser)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(CafeTheme.background(isDarkMode))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                SecureField(l10n.t("Mật khẩu PPPoE", "PPPoE Password"), text: $pppoePass)
                    .padding(12)
                    .background(CafeTheme.background(isDarkMode))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                Text(l10n.t("Phù hợp khi cắm dây LAN từ modem nhà mạng vào cổng WAN của BE7000.", "Best when plugging LAN cable from your ISP modem into BE7000 WAN."))
                    .font(.caption)
                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
            }

            Divider()

            Toggle(l10n.t("Bật luôn truyền hình IPTV (UDPXY + IGMP)", "Enable IPTV (UDPXY + IGMP)"), isOn: $enableIPTV)
                .font(.subheadline.bold())
                .tint(CafeTheme.latte)

            if enableIPTV {
                Picker("", selection: $iptvISP) {
                    ForEach(IPTVISP.allCases) { isp in
                        Text(isp.displayName).tag(isp)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .cafeCard(isDark: isDarkMode)
    }

    // MARK: - Step 2: Wi-Fi 7
    private var step2WiFi: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(l10n.t("Bước 2: Thiết lập Wi-Fi 7 (2.4G & 5G)", "Step 2: Wi-Fi 7 Setup (2.4G & 5G)"), systemImage: "wifi")
                .font(.headline)
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

            Picker("", selection: $bandMode) {
                ForEach(WifiBandMode.allCases) { m in
                    Text(m.title(vi: l10n.language == .vi)).tag(m)
                }
            }
            .pickerStyle(.segmented)

            TextField(bandMode == .merged ? l10n.t("Tên Wi-Fi chung", "Unified Wi-Fi SSID") : "SSID 2.4GHz", text: $ssid2G)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(12)
                .background(CafeTheme.background(isDarkMode))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            if bandMode == .split {
                TextField("SSID 5GHz (Wi-Fi 7)", text: $ssid5G)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(CafeTheme.background(isDarkMode))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            HStack {
                Group {
                    if showWifiPass {
                        TextField(l10n.t("Mật khẩu Wi-Fi (tối thiểu 8 ký tự)", "Wi-Fi Password (min 8 chars)"), text: $wifiPass)
                    } else {
                        SecureField(l10n.t("Mật khẩu Wi-Fi (tối thiểu 8 ký tự)", "Wi-Fi Password (min 8 chars)"), text: $wifiPass)
                    }
                }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

                Button { showWifiPass.toggle() } label: {
                    Image(systemName: showWifiPass ? "eye.slash" : "eye")
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                }
            }
            .padding(12)
            .background(CafeTheme.background(isDarkMode))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Label(l10n.t("Tự động bật 4×4 MU-MIMO & Beamforming", "Auto-enables 4×4 MU-MIMO & Beamforming"), systemImage: "checkmark.seal.fill")
                .font(.caption)
                .foregroundStyle(CafeTheme.onlineGreen)
        }
        .cafeCard(isDark: isDarkMode)
    }

    // MARK: - Step 3: TurboNet & Language
    private var step3Performance: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(l10n.t("Bước 3: Tốc độ mạng & Giao diện", "Step 3: Speed Boost & Language"), systemImage: "bolt.fill")
                .font(.headline)
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

            ForEach([TurboProfile.maxSpeed, .gaming, .balanced]) { profile in
                let active = (turboProfile == profile)
                Button {
                    turboProfile = profile
                } label: {
                    HStack {
                        Image(systemName: profile.icon)
                            .foregroundStyle(active ? CafeTheme.latte : CafeTheme.secondaryText(isDarkMode))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(profile.title(vi: l10n.language == .vi))
                                .font(.subheadline.bold())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            Text(profile.subtitle(vi: l10n.language == .vi))
                                .font(.caption2)
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                        }
                        Spacer()
                        if active {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(CafeTheme.onlineGreen)
                        }
                    }
                    .padding(10)
                    .background(CafeTheme.background(isDarkMode))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? CafeTheme.latte : CafeTheme.border(isDarkMode), lineWidth: active ? 1.5 : 1))
                }
            }

            Divider()

            HStack {
                Text(l10n.t("Ngôn ngữ Web LuCI", "Web LuCI Language"))
                    .font(.subheadline.bold())
                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                Spacer()
                Picker("", selection: $luciLang) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 170)
            }
        }
        .cafeCard(isDark: isDarkMode)
    }

    // MARK: - Step 4: Review & Apply
    private var step4Review: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(l10n.t("Bước 4: Xác nhận cấu hình", "Step 4: Confirm Setup"), systemImage: "checkmark.shield.fill")
                .font(.headline)
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))

            summaryRow(l10n.t("Internet WAN", "WAN Mode"), wanProto.uppercased())
            summaryRow(l10n.t("Chế độ sóng", "Band Mode"), bandMode.title(vi: l10n.language == .vi))
            summaryRow("Wi-Fi SSID", bandMode == .merged ? ssid2G : "\(ssid2G) / \(ssid5G)")
            summaryRow("TurboNet v2.0", turboProfile.title(vi: l10n.language == .vi))
            summaryRow("4×4 MU-MIMO", "ON")
            summaryRow("IPTV", enableIPTV ? iptvISP.displayName : "OFF")
            summaryRow(l10n.t("Ngôn ngữ LuCI", "LuCI Language"), luciLang.displayName)

            Button {
                showShareQR = true
            } label: {
                HStack {
                    Image(systemName: "qrcode")
                    Text(l10n.t("Hiện mã QR cấu hình để chia sẻ", "Show Setup QR Code to Share"))
                        .font(.caption.bold())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(CafeTheme.background(isDarkMode))
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
            }
            .padding(.top, 4)
        }
        .cafeCard(isDark: isDarkMode)
    }

    private var shareSetupQRSheet: some View {
        let setupLink = "be7000://setup?host=\(client.config.host)&ssid=\(ssid2G)&ssid5g=\(ssid5G)&wifipass=\(wifiPass)&wan=\(wanProto)&mode=\(bandMode.rawValue)&iptv=\(enableIPTV ? "1" : "0")&isp=\(iptvISP.rawValue)"
        return VStack(spacing: 16) {
            Text(l10n.t("Mã QR Setup Xiaomi BE7000", "Xiaomi BE7000 Setup QR"))
                .font(.headline)
            if let img = QRCodeGenerator.makeImage(from: setupLink) {
                Image(uiImage: img)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220, height: 220)
                    .padding(14)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Text(l10n.t("Dùng iPhone khác quét mã này để đồng bộ nhanh cấu hình Router.", "Scan with another iPhone to instantly import this router setup."))
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button(l10n.t("Đóng", "Close")) { showShareQR = false }
                .padding(.horizontal, 28)
                .padding(.vertical, 10)
                .background(CafeTheme.latte)
                .foregroundStyle(.white)
                .clipShape(Capsule())
        }
        .padding(24)
        .presentationDetents([.medium])
    }

    private func applyScannedPayload(_ p: RouterQRPayload) {
        if let h = p.host, !h.isEmpty { client.config.host = h; client.saveConfig() }
        if let r = p.remoteHost, !r.isEmpty { client.config.remoteHost = r; client.saveConfig() }
        if let u = p.username, !u.isEmpty { client.config.username = u; client.saveConfig() }
        if let pw = p.routerPassword, !pw.isEmpty { client.config.password = pw; client.saveConfig() }
        if let s = p.ssid, !s.isEmpty { ssid2G = s }
        if let s5 = p.ssid5G, !s5.isEmpty { ssid5G = s5 }
        if let wp = p.wifiPassword, !wp.isEmpty { wifiPass = wp }
        if let w = p.wanProto, (w == "dhcp" || w == "pppoe") { wanProto = w }
        if let pu = p.pppoeUser, !pu.isEmpty { pppoeUser = pu }
        if let pp = p.pppoePass, !pp.isEmpty { pppoePass = pp }
        if let m = p.bandMode { bandMode = m }
        if let iptv = p.iptvEnabled { enableIPTV = iptv }
        if let isp = p.iptvISP { iptvISP = isp }

        let label = p.ssid ?? p.host ?? p.remoteHost ?? "QR Setup"
        lastScannedSummary = l10n.t("Đã nhập từ QR: \(label) • Kiểm tra & bấm Áp dụng!", "Imported from QR: \(label)")
        client.showToast(l10n.t("Đã quét QR & tự động điền cấu hình (\(label))!", "Scanned QR & auto-filled (\(label))!"))
        withAnimation { step = 4 }
    }

    private var completedCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 54))
                .foregroundStyle(CafeTheme.onlineGreen)
            Text(l10n.t("Setup nhanh hoàn tất!", "Quick Setup Complete!"))
                .font(.title3.bold())
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
            Text(l10n.t("Xiaomi BE7000 đã áp dụng toàn bộ cấu hình WAN, Wi-Fi 7, MU-MIMO và TurboNet v2.0.", "Xiaomi BE7000 has applied WAN, Wi-Fi 7, MU-MIMO, and TurboNet v2.0."))
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

            Button {
                dismiss()
            } label: {
                Text(l10n.t("Về màn hình chính", "Back to Dashboard"))
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(CafeTheme.heroGradient)
                    .foregroundStyle(Color(hex: 0xFFF8F0))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.top, 6)
        }
        .cafeCard(isDark: isDarkMode)
    }

    private func summaryRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.caption)
                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
            Spacer()
            Text(v)
                .font(.caption.bold())
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
        }
    }

    private func runSetup() {
        Task {
            isApplying = true
            await client.applyQuickSetup(
                wanProto: wanProto,
                pppoeUser: pppoeUser,
                pppoePass: pppoePass,
                bandMode: bandMode,
                ssid2G: ssid2G,
                ssid5G: ssid5G,
                wifiPass: wifiPass,
                turboProfile: turboProfile,
                luciLang: luciLang,
                iptvEnabled: enableIPTV,
                iptvISP: iptvISP
            )
            isApplying = false
            withAnimation { finished = true }
        }
    }
}
