import SwiftUI

struct WifiEnterpriseView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    // Connect profile state
    @State private var ssid: String = "BE7000_Cafe_5G_WiFi7"
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var eapMethod: EAPMethod = .peap
    @State private var showPassword: Bool = false
    @State private var generatedProfileURL: URL?

    // Smart User + Bandwidth form state
    @State private var newUser: String = ""
    @State private var newPass: String = ""
    @State private var downMbps: Double = 50
    @State private var upMbps: Double = 30
    @State private var isUnlimited: Bool = false
    @State private var maxDevices: Int = 3
    @State private var userNote: String = "Smart Wi-Fi 802.1X"

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // 1. Smart Wi-Fi User & Bandwidth Creation / Editor Card
                    VStack(alignment: .leading, spacing: 14) {
                        Label(
                            l10n.t("Quản lý User Wi-Fi & Băng thông thông minh", "Smart Wi-Fi Users & Bandwidth QoS"),
                            systemImage: "person.2.badge.key.fill"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Text(l10n.t(
                            "Cấp tài khoản đăng nhập Wi-Fi riêng (WPA2/WPA3-Enterprise + FreeRADIUS WISPr + tc QoS) và giới hạn tốc độ tải xuống/tải lên cho từng người.",
                            "Issue individual Wi-Fi login accounts (802.1X FreeRADIUS WISPr + tc QoS) with per-user Download/Upload bandwidth limits."
                        ))
                        .font(.caption)
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                        HStack(spacing: 10) {
                            TextField(l10n.t("Tên User (vd: phong_101)", "Username (e.g. guest1)"), text: $newUser)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .padding(11)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            SecureField(l10n.t("Mật khẩu", "Password"), text: $newPass)
                                .padding(11)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        // Bandwidth Tier Presets
                        VStack(alignment: .leading, spacing: 6) {
                            Text(l10n.t("Gói băng thông nhanh", "Quick Bandwidth Presets"))
                                .font(.caption.bold())
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    presetChip(title: l10n.t("Khách 15/10M", "Guest 15/10M"), down: 15, up: 10, unlimited: false, dev: 2, note: "Gói Khách • 15M")
                                    presetChip(title: l10n.t("Chuẩn 50/30M", "Std 50/30M"), down: 50, up: 30, unlimited: false, dev: 3, note: "Gói Tiêu chuẩn • 50M")
                                    presetChip(title: l10n.t("VIP 200/100M", "VIP 200/100M"), down: 200, up: 100, unlimited: false, dev: 5, note: "Gói VIP • 200M")
                                    presetChip(title: l10n.t("Max 2.5G", "Unlimited"), down: 0, up: 0, unlimited: true, dev: 10, note: "Không giới hạn • Max 2.5G")
                                }
                            }
                        }

                        Toggle(isOn: $isUnlimited) {
                            Text(l10n.t("Không giới hạn băng thông (Max 2.5G)", "Unlimited Bandwidth (Max 2.5G)"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                        }
                        .tint(CafeTheme.latte)

                        if !isUnlimited {
                            VStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Label(l10n.t("Tải xuống (Download)", "Download Limit"), systemImage: "arrow.down.circle.fill")
                                            .font(.caption.bold())
                                            .foregroundStyle(CafeTheme.onlineGreen)
                                        Spacer()
                                        Text("\(Int(downMbps)) Mbps")
                                            .font(.caption.bold().monospacedDigit())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    }
                                    Slider(value: $downMbps, in: 5...1000, step: 5)
                                        .tint(CafeTheme.onlineGreen)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Label(l10n.t("Tải lên (Upload)", "Upload Limit"), systemImage: "arrow.up.circle.fill")
                                            .font(.caption.bold())
                                            .foregroundStyle(CafeTheme.latte)
                                        Spacer()
                                        Text("\(Int(upMbps)) Mbps")
                                            .font(.caption.bold().monospacedDigit())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    }
                                    Slider(value: $upMbps, in: 5...500, step: 5)
                                        .tint(CafeTheme.latte)
                                }
                            }
                            .padding(12)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        Stepper(value: $maxDevices, in: 1...20) {
                            HStack {
                                Text(l10n.t("Số thiết bị tối đa / User", "Max Devices / User"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                Spacer()
                                Text("\(maxDevices)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }
                        }

                        Button {
                            let u = newUser.trimmingCharacters(in: .whitespaces)
                            guard !u.isEmpty else { return }
                            Task {
                                await client.saveWifiEnterpriseUser(
                                    username: u,
                                    password: newPass,
                                    downMbps: isUnlimited ? 0 : Int(downMbps),
                                    upMbps: isUnlimited ? 0 : Int(upMbps),
                                    maxDevices: maxDevices,
                                    enabled: true,
                                    note: userNote
                                )
                                newUser = ""
                                newPass = ""
                            }
                        } label: {
                            HStack {
                                Image(systemName: "checkmark.shield.fill")
                                Text(l10n.t("Lưu User & Áp dụng Băng thông", "Save User & Apply Bandwidth"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(newUser.trimmingCharacters(in: .whitespaces).isEmpty
                                        ? LinearGradient(colors: [CafeTheme.border(isDarkMode)], startPoint: .leading, endPoint: .trailing)
                                        : CafeTheme.heroGradient)
                            .foregroundStyle(newUser.trimmingCharacters(in: .whitespaces).isEmpty ? CafeTheme.secondaryText(isDarkMode) : Color(hex: 0xFFF8F0))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(newUser.trimmingCharacters(in: .whitespaces).isEmpty)

                        Divider().padding(.vertical, 4)

                        // User list with live bandwidth badge, pause/resume & quick edit
                        ForEach(client.wifiUsers) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(item.username)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                            Text(item.speedBadge(vi: l10n.t("vi", "en") == "vi"))
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(item.isEnabled ? CafeTheme.onlineGreen.opacity(0.16) : CafeTheme.dangerRed.opacity(0.16))
                                                .foregroundStyle(item.isEnabled ? CafeTheme.onlineGreen : CafeTheme.dangerRed)
                                                .clipShape(Capsule())
                                        }
                                        Text("\(item.note) • Max \(item.maxDevices) \(l10n.t("thiết bị", "devices")) • \(item.isEnabled ? l10n.t("Đang hoạt động", "Active") : l10n.t("Đang tạm khóa", "Paused"))")
                                            .font(.caption2)
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }
                                    Spacer()
                                }

                                HStack(spacing: 8) {
                                    Button {
                                        newUser = item.username
                                        newPass = ""
                                        isUnlimited = (item.downMbps == 0 && item.upMbps == 0)
                                        downMbps = Double(max(5, item.downMbps == 0 ? 50 : item.downMbps))
                                        upMbps = Double(max(5, item.upMbps == 0 ? 30 : item.upMbps))
                                        maxDevices = item.maxDevices
                                        userNote = item.note
                                        client.showToast(l10n.t("Đang sửa băng thông cho \(item.username)", "Editing \(item.username)"))
                                    } label: {
                                        Label(l10n.t("Sửa tốc độ", "Edit Speed"), systemImage: "slider.horizontal.3")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(CafeTheme.background(isDarkMode))
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                            .clipShape(Capsule())
                                    }

                                    Button {
                                        Task { await client.toggleWifiEnterpriseUser(item) }
                                    } label: {
                                        Text(item.isEnabled ? l10n.t("Tạm khóa", "Pause") : l10n.t("Mở lại", "Resume"))
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(item.isEnabled ? CafeTheme.crema.opacity(0.25) : CafeTheme.onlineGreen.opacity(0.2))
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                            .clipShape(Capsule())
                                    }

                                    Button {
                                        username = item.username
                                        client.showToast(l10n.t("Đã điền user \(item.username) vào hồ sơ kết nối", "Filled \(item.username)"))
                                    } label: {
                                        Text(l10n.t("Kết nối", "Use"))
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(CafeTheme.latte)
                                            .foregroundStyle(.white)
                                            .clipShape(Capsule())
                                    }

                                    Spacer()

                                    Button {
                                        Task { await client.deleteWifiEnterpriseUser(username: item.username) }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(CafeTheme.dangerRed)
                                            .padding(6)
                                    }
                                }
                            }
                            .padding(.vertical, 4)

                            if item.id != client.wifiUsers.last?.id {
                                Divider()
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 2. Connect to Wi-Fi with Username & Password (.mobileconfig)
                    VStack(alignment: .leading, spacing: 14) {
                        Label(
                            l10n.t("Kết nối iPhone vào Wi-Fi (User & Mật khẩu)", "Connect iPhone (User & Password)"),
                            systemImage: "wifi.circle.fill"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        if !client.wifiNetworks.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(client.wifiNetworks) { net in
                                        Button {
                                            ssid = net.ssid
                                        } label: {
                                            Text(net.ssid)
                                                .font(.caption.bold())
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(ssid == net.ssid ? CafeTheme.latte : CafeTheme.background(isDarkMode))
                                                .foregroundStyle(ssid == net.ssid ? .white : CafeTheme.primaryText(isDarkMode))
                                                .clipShape(Capsule())
                                                .overlay(Capsule().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                                        }
                                    }
                                }
                            }
                        }

                        TextField(l10n.t("Tên mạng Wi-Fi (SSID)", "Wi-Fi SSID"), text: $ssid)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .padding(11)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        TextField(l10n.t("Tên đăng nhập (User)", "Username"), text: $username)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .padding(11)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        HStack {
                            Group {
                                if showPassword {
                                    TextField("••••••••", text: $password)
                                } else {
                                    SecureField("••••••••", text: $password)
                                }
                            }
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)

                            Button { showPassword.toggle() } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .padding(11)
                        .background(CafeTheme.background(isDarkMode))
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                        HStack {
                            Text(l10n.t("Giao thức 802.1X", "802.1X Protocol"))
                                .font(.caption.bold())
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            Spacer()
                            Picker("", selection: $eapMethod) {
                                ForEach(EAPMethod.allCases) { m in
                                    Text(m.rawValue).tag(m)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 150)
                        }

                        Button {
                            buildProfile()
                        } label: {
                            HStack {
                                Image(systemName: "person.badge.key.fill")
                                Text(l10n.t("Tạo hồ sơ tự động đăng nhập Wi-Fi", "Create Auto-Login Wi-Fi Profile"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(canConnect ? CafeTheme.heroGradient : LinearGradient(colors: [CafeTheme.border(isDarkMode)], startPoint: .leading, endPoint: .trailing))
                            .foregroundStyle(canConnect ? Color(hex: 0xFFF8F0) : CafeTheme.secondaryText(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(!canConnect)

                        if let url = generatedProfileURL {
                            ShareLink(item: url) {
                                HStack {
                                    Image(systemName: "square.and.arrow.down.fill")
                                    Text(l10n.t("Cài hồ sơ Wi-Fi (.mobileconfig)", "Install Wi-Fi Profile (.mobileconfig)"))
                                        .font(.subheadline.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(CafeTheme.onlineGreen)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Wi-Fi User & Băng thông", "Wi-Fi Users & QoS"))
        .onAppear {
            if let first = client.wifiNetworks.first {
                ssid = first.ssid
            }
            Task { await client.fetchWifiEnterpriseUsers() }
        }
    }

    private func presetChip(title: String, down: Double, up: Double, unlimited: Bool, dev: Int, note: String) -> some View {
        Button {
            isUnlimited = unlimited
            if !unlimited {
                downMbps = down
                upMbps = up
            }
            maxDevices = dev
            userNote = note
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(CafeTheme.background(isDarkMode))
                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(CafeTheme.latte.opacity(0.6), lineWidth: 1))
        }
    }

    private var canConnect: Bool {
        !ssid.trimmingCharacters(in: .whitespaces).isEmpty &&
        !username.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty
    }

    private func buildProfile() {
        do {
            let url = try WifiProfileGenerator.createEnterpriseProfileURL(
                ssid: ssid.trimmingCharacters(in: .whitespaces),
                username: username.trimmingCharacters(in: .whitespaces),
                password: password,
                eapMethod: eapMethod
            )
            generatedProfileURL = url
            client.showToast(l10n.t("Đã tạo hồ sơ Wi-Fi cho \(username)", "Wi-Fi profile ready for \(username)"))
        } catch {
            client.showToast(error.localizedDescription)
        }
    }
}
