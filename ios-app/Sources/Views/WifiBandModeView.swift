import SwiftUI

enum WifiBandMode: String, CaseIterable, Identifiable {
    case merged = "merged"
    case split = "split"

    var id: String { rawValue }
    func title(vi: Bool) -> String {
        switch self {
        case .merged: return vi ? "Gộp sóng (Smart Connect)" : "Merged (Smart Connect)"
        case .split: return vi ? "Chạy độc lập (2.4G & 5G)" : "Split (2.4G & 5G Independent)"
        }
    }
}

struct WifiBandModeView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var selectedMode: WifiBandMode = .split
    @State private var mergedSSID: String = "BE7000_Cafe_WiFi7"
    @State private var ssid2G: String = "BE7000_Cafe_2.4G"
    @State private var ssid5G: String = "BE7000_Cafe_5G_WiFi7"
    @State private var password: String = ""
    @State private var enable2G: Bool = true
    @State private var enable5G: Bool = true
    @State private var isApplying: Bool = false

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Mode Picker Card
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("Chế độ phát sóng 2.4GHz & 5GHz", "2.4GHz & 5GHz Band Mode"),
                            systemImage: "dot.radiowaves.left.and.right"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Picker("", selection: $selectedMode) {
                            ForEach(WifiBandMode.allCases) { m in
                                Text(m.title(vi: l10n.language == .vi)).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)

                        Text(selectedMode == .merged
                             ? l10n.t(
                                "Gộp 2.4G & 5G thành 1 tên Wi-Fi duy nhất. Bật 802.11k/v/r Band Steering để tự chuyển 5G tốc độ cao khi gần và 2.4G xuyên tường khi xa.",
                                "Merges 2.4G & 5G into one SSID with 802.11k/v/r Band Steering for seamless high-speed 5G and long-range 2.4G."
                             )
                             : l10n.t(
                                "Tách riêng 2.4GHz (xuyên tường, Camera, IoT) và 5GHz (Wi-Fi 7 tốc độ tối đa). Có thể bật/tắt độc lập từng băng tần.",
                                "Splits 2.4GHz (long-range/IoT) and 5GHz (max-speed Wi-Fi 7) into independent SSIDs with separate on/off toggles."
                             ))
                            .font(.caption)
                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Configuration Card
                    VStack(alignment: .leading, spacing: 14) {
                        if selectedMode == .merged {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n.t("Tên Wi-Fi gộp chung (2.4G + 5G)", "Unified Wi-Fi Name (2.4G + 5G)"))
                                    .font(.caption.bold())
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                TextField("BE7000_Cafe_WiFi7", text: $mergedSSID)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "checkmark.shield.fill")
                                    .foregroundStyle(CafeTheme.onlineGreen)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(l10n.t("Tự động tương thích thiết bị 2.4G đời cũ", "Auto Legacy 2.4G Device Compatibility"))
                                        .font(.caption.bold())
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    Text(l10n.t(
                                        "Băng tần 2.4G tự dùng WPA2-PSK (tắt PMF/802.11r, bật legacy rates 20MHz) cho Camera/IoT/máy cũ; 5G vẫn chạy WPA2/WPA3 Wi-Fi 7 tốc độ tối đa.",
                                        "2.4G auto-uses WPA2-PSK (PMF off, 20MHz, legacy rates on) for old devices/IoT while 5G runs full-speed WPA2/WPA3 Wi-Fi 7."
                                    ))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                }
                            }
                            .padding(10)
                            .background(CafeTheme.onlineGreen.opacity(0.09))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            // 2.4GHz independent controls
                            Toggle(isOn: $enable2G) {
                                Label(l10n.t("Bật băng tần 2.4GHz (Xuyên tường / IoT)", "Enable 2.4GHz Band (Long-range / IoT)"), systemImage: "antenna.radiowaves.left.and.right")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }
                            .tint(CafeTheme.latte)

                            if enable2G {
                                TextField("BE7000_Cafe_2.4G", text: $ssid2G)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Divider()

                            // 5GHz independent controls
                            Toggle(isOn: $enable5G) {
                                Label(l10n.t("Bật băng tần 5GHz (Wi-Fi 7 tốc độ cao)", "Enable 5GHz Band (High-speed Wi-Fi 7)"), systemImage: "bolt.horizontal.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            }
                            .tint(CafeTheme.latte)

                            if enable5G {
                                TextField("BE7000_Cafe_5G_WiFi7", text: $ssid5G)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(12)
                                    .background(CafeTheme.background(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(l10n.t("Mật khẩu Wi-Fi (để trống nếu giữ nguyên)", "Wi-Fi Password (leave empty to keep current)"))
                                .font(.caption.bold())
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            SecureField("••••••••", text: $password)
                                .padding(12)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        Button {
                            Task {
                                isApplying = true
                                await client.applyBandMode(
                                    mode: selectedMode,
                                    ssid2G: selectedMode == .merged ? mergedSSID : ssid2G,
                                    ssid5G: selectedMode == .merged ? mergedSSID : ssid5G,
                                    password: password,
                                    enable2G: selectedMode == .merged ? true : enable2G,
                                    enable5G: selectedMode == .merged ? true : enable5G
                                )
                                isApplying = false
                            }
                        } label: {
                            HStack {
                                if isApplying { ProgressView().tint(.white) }
                                Image(systemName: "checkmark.circle.fill")
                                Text(selectedMode == .merged
                                     ? l10n.t("Áp dụng Gộp sóng (2.4G + 5G)", "Apply Merged Smart Connect")
                                     : l10n.t("Áp dụng Chạy độc lập (2.4G / 5G)", "Apply Split 2.4G / 5G Mode"))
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
        .navigationTitle(l10n.t("Băng tần 2.4G & 5G", "2.4G & 5G Bands"))
        .onAppear {
            selectedMode = client.wifiBandMode
        }
    }
}
