import SwiftUI

enum UniversalMeshMode: String, CaseIterable, Identifiable {
    case universalRoaming = "universal_roaming"
    case wirelessBridge = "wireless_bridge"
    case mesh80211s = "mesh_80211s"

    var id: String { rawValue }

    func title(vi: Bool) -> String {
        switch self {
        case .universalRoaming: return vi ? "Mesh Có Dây Đa Hãng (Mọi Firmware)" : "Wired Universal Mesh (Any Brand)"
        case .wirelessBridge: return vi ? "Mesh Không Dây Với Cục Hãng Khác" : "Wireless Bridge (Any Stock Router)"
        case .mesh80211s: return vi ? "Mesh 802.11s + BATMAN (OpenWrt)" : "802.11s + BATMAN Mesh (OpenWrt)"
        }
    }

    func description(vi: Bool) -> String {
        switch self {
        case .universalRoaming:
            return vi
                ? "Bật chuẩn 802.11k/v/r + DAWN Roaming. Cắm dây LAN sang bất kỳ router nào (Asus, TP-Link, Huawei, Xiaomi, modem nhà mạng) đặt AP Mode cùng tên/mật khẩu Wi-Fi để chuyển vùng siêu mượt."
                : "Enables 802.11k/v/r + DAWN Roaming. Connect via LAN to any vendor router (Asus, TP-Link, Huawei, Xiaomi) in AP Mode with matching SSID/password."
        case .wirelessBridge:
            return vi
                ? "Kết nối không dây (WDS / Relayd) trực tiếp vào sóng Wi-Fi của bất kỳ router chạy firmware gốc nào mà không cần kéo dây LAN hay đổi firmware cục kia."
                : "Wireless WDS/Relayd bridge to any stock vendor router without running Ethernet cable or flashing the other router."
        case .mesh80211s:
            return vi
                ? "Tạo mạng lưới Mesh 802.11s + BATMAN-adv chuẩn mở tốc độ cao với các node OpenWrt khác."
                : "High-speed open-standard 802.11s + BATMAN-adv wireless backhaul with other OpenWrt mesh nodes."
        }
    }

    var icon: String {
        switch self {
        case .universalRoaming: return "cable.connector.horizontal"
        case .wirelessBridge: return "point.3.connected.trianglepath.dotted"
        case .mesh80211s: return "hexagon.fill"
        }
    }
}

struct UniversalMeshView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var selectedMode: UniversalMeshMode = .universalRoaming
    @State private var meshID: String = "BE7000_Universal_Mesh"
    @State private var upstreamSSID: String = ""
    @State private var meshPassword: String = ""
    @State private var isApplying: Bool = false

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Mode Selector Cards
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("Mesh Đa Hãng (Không Phân Biệt Firmware)", "Universal Cross-Vendor Mesh"),
                            systemImage: "point.3.connected.trianglepath.dotted"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        ForEach(UniversalMeshMode.allCases) { mode in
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

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(mode.title(vi: l10n.language == .vi))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        Text(mode.description(vi: l10n.language == .vi))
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
                    VStack(alignment: .leading, spacing: 12) {
                        if selectedMode == .wirelessBridge {
                            TextField(l10n.t("Tên Wi-Fi cục router hãng khác (SSID)", "Other Brand Router Wi-Fi Name (SSID)"), text: $upstreamSSID)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .padding(12)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            SecureField(l10n.t("Mật khẩu Wi-Fi cục router đó", "Other Router Wi-Fi Password"), text: $meshPassword)
                                .padding(12)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else if selectedMode == .mesh80211s {
                            TextField(l10n.t("Tên mạng Mesh 802.11s (Mesh ID)", "802.11s Mesh ID"), text: $meshID)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .padding(12)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            SecureField(l10n.t("Khóa bảo mật SAE Mesh (tối thiểu 8 ký tự)", "SAE Mesh Key (min 8 chars)"), text: $meshPassword)
                                .padding(12)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            Text(l10n.t(
                                "Sẵn sàng bật 802.11k/v/r + DAWN Smart Roaming (Mobility Domain: 4f57). Trên cục Wi-Fi hãng khác, chỉ cần đặt chế độ AP Mode và đặt trùng tên + mật khẩu Wi-Fi với BE7000.",
                                "Ready to enable 802.11k/v/r + DAWN Smart Roaming (Mobility Domain: 4f57). Set any other brand router to AP Mode with the same SSID and password."
                            ))
                            .font(.caption)
                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                        }

                        Button {
                            Task {
                                isApplying = true
                                await client.applyUniversalMesh(
                                    mode: selectedMode,
                                    meshID: meshID,
                                    key: meshPassword,
                                    upstreamSSID: upstreamSSID
                                )
                                isApplying = false
                            }
                        } label: {
                            HStack {
                                if isApplying { ProgressView().tint(.white) }
                                Image(systemName: "checkmark.seal.fill")
                                Text(l10n.t("Kích hoạt Mesh Đa Hãng", "Activate Universal Mesh"))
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
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Mesh Đa Hãng", "Universal Mesh"))
        .onAppear {
            selectedMode = client.meshMode
        }
    }
}
