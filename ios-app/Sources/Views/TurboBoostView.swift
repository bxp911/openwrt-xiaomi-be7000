import SwiftUI

enum TurboProfile: String, CaseIterable, Identifiable {
    case maxSpeed = "ultramax"
    case gaming = "gaming"
    case balanced = "balanced"
    case stock = "stock"

    var id: String { rawValue }

    func title(vi: Bool) -> String {
        switch self {
        case .maxSpeed: return vi ? "UltraMax 2.5G + Wi-Fi 7 (Tối đa)" : "UltraMax 2.5G + Wi-Fi 7"
        case .gaming: return vi ? "Chơi game Ping siêu thấp" : "Ultra-Low Ping Gaming"
        case .balanced: return vi ? "Cân bằng thông minh" : "Smart Balanced"
        case .stock: return vi ? "Mặc định OpenWrt" : "Default Stock"
        }
    }

    func subtitle(vi: Bool) -> String {
        switch self {
        case .maxSpeed: return vi ? "IRQ 4 nhân + NIC Ring Max + BBR 32MB + HW Offload + Wi-Fi 7 + PPPoE MSS" : "4-Core IRQ + Max NIC Ring + 32MB BBR + HW Offload + Wi-Fi 7 + PPPoE MSS"
        case .gaming: return vi ? "SQM CAKE DiffServ4 chống lag + TCP BBR + ưu tiên game" : "SQM CAKE Anti-Bufferbloat + TCP BBR + Game Priority"
        case .balanced: return vi ? "SW Offload + TCP BBR + 4-Core Packet Steering" : "SW Offload + TCP BBR + 4-Core Packet Steering"
        case .stock: return vi ? "Khôi phục cấu hình mạng nguyên bản an toàn" : "Restore safe default kernel settings"
        }
    }

    var icon: String {
        switch self {
        case .maxSpeed: return "bolt.fill"
        case .gaming: return "gamecontroller.fill"
        case .balanced: return "gauge.with.dots.needle.67percent"
        case .stock: return "arrow.uturn.backward.circle"
        }
    }
}

struct TurboBoostView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var isBenchmarking = false
    @State private var benchmarkText: String?

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Hero TurboNet Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "flame.fill")
                                .font(.title2)
                                .foregroundStyle(Color(hex: 0xFFE0B2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("BE7000 TurboNet v2.0 UltraMax")
                                    .font(.title3.bold())
                                    .foregroundStyle(Color(hex: 0xFFF8F0))
                                Text(l10n.t("5 lớp tối ưu khai thác 100% đường truyền 2.5G & Wi-Fi 7", "5-Layer Engine for 100% 2.5G & Wi-Fi 7 Line Rate"))
                                    .font(.caption)
                                    .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.86))
                            }
                            Spacer()
                        }

                        Divider().overlay(Color.white.opacity(0.22))

                        HStack {
                            Label("TCP: \(client.turboTcpCC.uppercased())", systemImage: "waveform.path.ecg")
                            Spacer()
                            Label(client.muMimoEnabled ? "4×4 MU-MIMO" : "SU-MIMO", systemImage: "antenna.radiowaves.left.and.right")
                            Spacer()
                            Label("4-Core IRQ", systemImage: "cpu")
                        }
                        .font(.caption2.bold())
                        .foregroundStyle(Color(hex: 0xFFF8F0))
                    }
                    .padding(18)
                    .background(CafeTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: CafeTheme.espresso.opacity(0.22), radius: 12, y: 6)

                    // 4x4 MU-MIMO + Beamforming + OFDMA Card
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: Binding(
                            get: { client.muMimoEnabled },
                            set: { newVal in Task { await client.setMuMimo(enabled: newVal) } }
                        )) {
                            VStack(alignment: .leading, spacing: 3) {
                                Label(
                                    l10n.t("4×4 MU-MIMO & Beamforming", "4×4 MU-MIMO & Beamforming"),
                                    systemImage: "antenna.radiowaves.left.and.right"
                                )
                                .font(.subheadline.bold())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t(
                                    "Phát song song nhiều luồng dữ liệu cho nhiều thiết bị cùng lúc (DL/UL MU-MIMO + OFDMA)",
                                    "Streams simultaneously to multiple devices at once (DL/UL MU-MIMO + OFDMA)"
                                ))
                                .font(.caption2)
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 4 Acceleration Profiles
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.t("Chọn chế độ tăng tốc", "Select Acceleration Profile"))
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        ForEach(TurboProfile.allCases) { profile in
                            let isActive = (client.turboProfile == profile)
                            Button {
                                Task { await client.applyTurboProfile(profile) }
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(isActive ? CafeTheme.latte : CafeTheme.crema.opacity(0.2))
                                            .frame(width: 42, height: 42)
                                        Image(systemName: profile.icon)
                                            .foregroundStyle(isActive ? .white : CafeTheme.latte)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(profile.title(vi: l10n.language == .vi))
                                            .font(.subheadline.bold())
                                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        Text(profile.subtitle(vi: l10n.language == .vi))
                                            .font(.caption2)
                                            .multilineTextAlignment(.leading)
                                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    }

                                    Spacer()

                                    if isActive {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.title3)
                                            .foregroundStyle(CafeTheme.onlineGreen)
                                    }
                                }
                                .padding(12)
                                .background(isActive ? CafeTheme.crema.opacity(isDarkMode ? 0.16 : 0.12) : CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isActive ? CafeTheme.latte : CafeTheme.border(isDarkMode), lineWidth: isActive ? 1.5 : 1)
                                )
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Adaptive Ping & DNS Benchmark
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("Đo độ trễ Ping & Chọn DNS nhanh nhất", "Ping & Fastest DNS Benchmark"),
                            systemImage: "speedometer"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        if let result = benchmarkText {
                            Text(result)
                                .font(.caption.monospaced())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        Button {
                            Task {
                                isBenchmarking = true
                                benchmarkText = await client.runTurboBenchmark()
                                isBenchmarking = false
                            }
                        } label: {
                            HStack {
                                if isBenchmarking { ProgressView().tint(.white) }
                                Image(systemName: "bolt.horizontal.circle.fill")
                                Text(l10n.t("Chạy đo tốc độ & tối ưu DNS", "Run Latency & DNS Benchmark"))
                                    .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(CafeTheme.heroGradient)
                            .foregroundStyle(Color(hex: 0xFFF8F0))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(isBenchmarking)
                    }
                    .cafeCard(isDark: isDarkMode)
                }
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Tăng tốc mạng", "TurboNet Boost"))
    }
}
