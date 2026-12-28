import SwiftUI

struct WifiSyncView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var oldSSID: String = ""
    @State private var oldPassword: String = ""
    @State private var legacyCompatMode: Bool = true
    @State private var showPass: Bool = false
    @State private var selectedMACs: Set<String> = []
    @State private var isSyncing: Bool = false

    // Manual static device entry
    @State private var manualName: String = ""
    @State private var manualMAC: String = ""
    @State private var manualIP: String = "192.168.1."

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // 1. Clone Old Wi-Fi SSID & Password (Auto-reconnect all devices)
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("1. Nhân bản Wi-Fi cũ (Tự kết nối lại thiết bị)", "1. Clone Old Wi-Fi (Auto-Reconnect Devices)"),
                            systemImage: "wifi.circle.fill"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Text(l10n.t(
                            "Nhập đúng Tên Wi-Fi và Mật khẩu của router cũ. Mọi điện thoại, TV, camera, nhà thông minh sẽ tự động kết nối sang BE7000 mà không cần nhập lại mật khẩu.",
                            "Enter your old router's SSID and password. All phones, TVs, cameras, and smart home devices will auto-reconnect to BE7000."
                        ))
                        .font(.caption)
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                        TextField(l10n.t("Tên Wi-Fi cũ (SSID)", "Old Wi-Fi Name (SSID)"), text: $oldSSID)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .padding(12)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        HStack {
                            Group {
                                if showPass {
                                    TextField(l10n.t("Mật khẩu Wi-Fi cũ", "Old Wi-Fi Password"), text: $oldPassword)
                                } else {
                                    SecureField(l10n.t("Mật khẩu Wi-Fi cũ", "Old Wi-Fi Password"), text: $oldPassword)
                                }
                            }
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)

                            Button { showPass.toggle() } label: {
                                Image(systemName: showPass ? "eye.slash" : "eye")
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .padding(12)
                        .background(CafeTheme.background(isDarkMode))
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                        Toggle(isOn: $legacyCompatMode) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Tương thích thiết bị cũ / Camera / IoT", "Legacy IoT / Camera Compatibility"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("2.4GHz dùng WPA2-PSK • 5GHz dùng WPA2/WPA3 Mixed", "2.4GHz WPA2-PSK • 5GHz WPA2/WPA3 Mixed"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Button {
                            Task {
                                isSyncing = true
                                await client.cloneOldWifi(ssid: oldSSID, password: oldPassword, compatMode: legacyCompatMode)
                                isSyncing = false
                            }
                        } label: {
                            HStack {
                                if isSyncing { ProgressView().tint(.white) }
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text(l10n.t("Đồng bộ tên & mật khẩu Wi-Fi cũ lên BE7000", "Sync Old Wi-Fi to BE7000"))
                                    .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(canClone ? CafeTheme.heroGradient : LinearGradient(colors: [CafeTheme.border(isDarkMode)], startPoint: .leading, endPoint: .trailing))
                            .foregroundStyle(canClone ? Color(hex: 0xFFF8F0) : CafeTheme.secondaryText(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(!canClone || isSyncing)
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 2. Sync Device List & Static IP Leases
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(
                                l10n.t("2. Giữ nguyên IP tĩnh cho thiết bị cũ", "2. Preserve Static IPs for Old Devices"),
                                systemImage: "macmini.fill"
                            )
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            Spacer()
                        }

                        ForEach(client.devices) { dev in
                            let selected = selectedMACs.contains(dev.macAddress)
                            Button {
                                if selected {
                                    selectedMACs.remove(dev.macAddress)
                                } else {
                                    selectedMACs.insert(dev.macAddress)
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selected ? CafeTheme.onlineGreen : CafeTheme.secondaryText(isDarkMode))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(dev.hostname)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        Text("\(dev.ipAddress) • \(dev.macAddress)")
                                            .font(.caption2.monospaced())
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                            if dev.id != client.devices.last?.id { Divider() }
                        }

                        Button {
                            Task {
                                isSyncing = true
                                let targets = client.devices.filter { selectedMACs.contains($0.macAddress) }
                                await client.syncStaticLeases(targets)
                                isSyncing = false
                            }
                        } label: {
                            HStack {
                                Image(systemName: "externaldrive.badge.checkmark")
                                Text(l10n.t(
                                    "Đồng bộ \(selectedMACs.count) thiết bị (IP tĩnh) sang BE7000",
                                    "Sync \(selectedMACs.count) Static Device IPs to BE7000"
                                ))
                                .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(!selectedMACs.isEmpty ? CafeTheme.latte : CafeTheme.border(isDarkMode))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(selectedMACs.isEmpty || isSyncing)
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 3. Add a custom device from old router manually
                    VStack(alignment: .leading, spacing: 10) {
                        Text(l10n.t("Thêm thủ công thiết bị từ Wi-Fi cũ", "Add Device from Old Router Manually"))
                            .font(.subheadline.bold())
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        TextField(l10n.t("Tên thiết bị (VD: Camera-Cong)", "Device name (e.g. Front-Camera)"), text: $manualName)
                            .padding(10)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        HStack(spacing: 8) {
                            TextField("AA:BB:CC:DD:EE:FF", text: $manualMAC)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                                .padding(10)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            TextField("192.168.1.50", text: $manualIP)
                                .keyboardType(.numbersAndPunctuation)
                                .padding(10)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        Button {
                            let dev = ConnectedDevice(
                                id: manualMAC.uppercased(),
                                hostname: manualName.isEmpty ? "Old-Device" : manualName,
                                ipAddress: manualIP,
                                macAddress: manualMAC.uppercased(),
                                interfaceName: "Synced Static IP",
                                leaseRemainingSec: 86400
                            )
                            Task {
                                await client.syncStaticLeases([dev])
                                if !client.devices.contains(where: { $0.macAddress == dev.macAddress }) {
                                    client.devices.append(dev)
                                }
                                manualName = ""
                                manualMAC = ""
                            }
                        } label: {
                            Text(l10n.t("Lưu thiết bị & Cố định IP", "Save Device & Pin IP"))
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CafeTheme.background(isDarkMode))
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                        }
                        .disabled(manualMAC.count < 11 || manualIP.count < 7)
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Đồng bộ Wi-Fi cũ", "Sync Old Wi-Fi"))
        .onAppear {
            selectedMACs = Set(client.devices.map(\.macAddress))
        }
    }

    private var canClone: Bool {
        !oldSSID.trimmingCharacters(in: .whitespaces).isEmpty && oldPassword.count >= 8
    }
}
