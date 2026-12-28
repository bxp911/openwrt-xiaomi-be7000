import SwiftUI

enum IPTVISP: String, CaseIterable, Identifiable {
    case viettel = "viettel"
    case vnpt = "vnpt"
    case fpt = "fpt"
    case custom = "custom"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .viettel: return "Viettel TV"
        case .vnpt: return "VNPT MyTV"
        case .fpt: return "FPT IPTV"
        case .custom: return "Custom VLAN"
        }
    }

    var defaultVLAN: String {
        switch self {
        case .viettel: return "2501"
        case .vnpt: return "12"
        case .fpt: return "0"
        case .custom: return "100"
        }
    }
}

struct IPTVView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var enabled: Bool = true
    @State private var selectedISP: IPTVISP = .viettel
    @State private var vlanID: String = "2501"
    @State private var udpxyPort: String = "4022"
    @State private var igmpSnooping: Bool = true
    @State private var isApplying: Bool = false

    private var udpxyBaseURL: String {
        "http://\(client.config.host):\(udpxyPort)/udp/"
    }

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Main IPTV Toggle & ISP Selector
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: $enabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                Label(l10n.t("Kích hoạt IPTV & UDPXY", "Enable IPTV & UDPXY"), systemImage: "tv.fill")
                                    .font(.headline)
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Chuyển Multicast sang HTTP xem mượt trên Wi-Fi / iPhone / Smart TV", "Convert Multicast to HTTP for smooth Wi-Fi / iPhone / Smart TV playback"))
                                    .font(.caption)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Divider()

                        VStack(alignment: .leading, spacing: 8) {
                            Text(l10n.t("Nhà mạng (ISP Preset)", "ISP Preset"))
                                .font(.caption.bold())
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                            Picker("", selection: $selectedISP) {
                                ForEach(IPTVISP.allCases) { isp in
                                    Text(isp.displayName).tag(isp)
                                }
                            }
                            .pickerStyle(.segmented)
                            .onChange(of: selectedISP) { newISP in
                                vlanID = newISP.defaultVLAN
                            }
                        }

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("IPTV VLAN ID")
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("2501", text: $vlanID)
                                    .keyboardType(.numberPad)
                                    .padding(11)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Cổng UDPXY", "UDPXY Port"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("4022", text: $udpxyPort)
                                    .keyboardType(.numberPad)
                                    .padding(11)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }

                        Toggle(isOn: $igmpSnooping) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("IGMP Snooping (Chống nghẽn Wi-Fi)", "IGMP Snooping (Anti-Wi-Fi Flood)"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Ngăn gói tin TV làm lag các thiết bị khác trên Wi-Fi 7", "Prevents multicast TV traffic from slowing down Wi-Fi 7 clients"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Button {
                            Task {
                                isApplying = true
                                await client.applyIPTV(
                                    enabled: enabled,
                                    isp: selectedISP,
                                    vlanID: vlanID,
                                    udpxyPort: udpxyPort,
                                    igmpSnooping: igmpSnooping
                                )
                                isApplying = false
                            }
                        } label: {
                            HStack {
                                if isApplying { ProgressView().tint(.white) }
                                Image(systemName: "checkmark.circle.fill")
                                Text(l10n.t("Áp dụng cấu hình IPTV", "Apply IPTV Settings"))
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

                    // UDPXY Stream URL Helper Card
                    VStack(alignment: .leading, spacing: 10) {
                        Label(l10n.t("Đường dẫn xem IPTV trên iPhone / TV (VLC / Kodi)", "IPTV Stream Prefix (VLC / Kodi / Apple TV)"), systemImage: "play.tv.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Text("\(udpxyBaseURL)<multicast_ip>:<port>")
                            .font(.caption.monospaced())
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        Button {
                            UIPasteboard.general.string = udpxyBaseURL
                            client.showToast(l10n.t("Đã chép link UDPXY!", "Copied UDPXY prefix!"))
                        } label: {
                            Label(l10n.t("Sao chép link UDPXY", "Copy UDPXY URL"), systemImage: "doc.on.doc")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CafeTheme.background(isDarkMode))
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                        }
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(16)
            }
        }
        .navigationTitle("IPTV (Viettel / VNPT / FPT)")
        .onAppear {
            enabled = client.iptvEnabled
            selectedISP = client.iptvISP
            vlanID = selectedISP.defaultVLAN
        }
    }
}
