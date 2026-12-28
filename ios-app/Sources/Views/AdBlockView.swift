import SwiftUI

enum AdBlockProfile: String, CaseIterable, Identifiable {
    case ultimate = "ultimate"
    case standard = "standard"
    case family = "family"
    case off = "off"

    var id: String { rawValue }

    func title(vi: Bool) -> String {
        switch self {
        case .ultimate: return vi ? "Tối đa — TikTok, Facebook, App & Smart TV" : "Ultimate — TikTok, Facebook, Apps & TV"
        case .standard: return vi ? "Cân bằng (Khuyên dùng)" : "Standard Balanced"
        case .family: return vi ? "Gia đình & Trẻ em (An toàn)" : "Family & Kids Safe"
        case .off: return vi ? "Tạm tắt chặn quảng cáo" : "Ad-Blocking Off"
        }
    }

    func subtitle(vi: Bool) -> String {
        switch self {
        case .ultimate: return vi ? "TikTok/Pangle + Facebook/Meta Ads + HaGeZi PRO + OISD Big + ABPVN + Chặn QUIC" : "TikTok/Pangle + Facebook/Meta Ads + HaGeZi PRO + OISD + ABPVN + Anti-QUIC"
        case .standard: return vi ? "AdGuard DNS + OISD + ABPVN (chặn ~95% quảng cáo, không lỗi app ngân hàng)" : "AdGuard DNS + OISD + ABPVN (~95% blocked, banking-friendly)"
        case .family: return vi ? "Chặn tối đa quảng cáo + Chặn web độc hại, lừa đảo & nội dung 18+" : "Maximum ad-block + Malware, Phishing & Adult content shield"
        case .off: return vi ? "Cho phép toàn bộ quảng cáo tạm thời" : "Temporarily allow all ad domains"
        }
    }

    var icon: String {
        switch self {
        case .ultimate: return "shield.checkered"
        case .standard: return "shield.lefthalf.filled"
        case .family: return "figure.2.and.child.holdinghands"
        case .off: return "shield.slash"
        }
    }
}

struct AdBlockView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @Binding var isDarkMode: Bool

    @State private var selectedProfile: AdBlockProfile = .ultimate
    @State private var blockTikTokAds: Bool = true
    @State private var blockFacebookAds: Bool = true
    @State private var blockQUIC443: Bool = true
    @State private var forceDNS53: Bool = true
    @State private var blockDoT853: Bool = true
    @State private var customDomain: String = ""
    @State private var isApplying: Bool = false

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Hero Shield Banner
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "shield.checkered")
                                .font(.title)
                                .foregroundStyle(Color(hex: 0xFFE0B2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Bộ Lọc & Chặn Quảng Cáo Cao Cấp", "Premium Ad & Social Tracker Shield"))
                                    .font(.title3.bold())
                                    .foregroundStyle(Color(hex: 0xFFF8F0))
                                Text(l10n.t("Chuyên biệt TikTok • Facebook/Meta • Smart TV • iOS/Android", "Specialized TikTok • Facebook/Meta • Smart TV • iOS/Android"))
                                    .font(.caption)
                                    .foregroundStyle(Color(hex: 0xFFF8F0).opacity(0.88))
                            }
                            Spacer()
                        }
                        Divider().overlay(Color.white.opacity(0.22))
                        HStack {
                            Label("TikTok & Pangle", systemImage: "checkmark.seal.fill")
                            Spacer()
                            Label("Facebook/Meta", systemImage: "checkmark.seal.fill")
                            Spacer()
                            Label("ABPVN & HaGeZi", systemImage: "checkmark.seal.fill")
                        }
                        .font(.caption2.bold())
                        .foregroundStyle(Color(hex: 0xFFF8F0))
                    }
                    .padding(18)
                    .background(CafeTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // Dedicated Social Ad-Blockers (TikTok & Facebook)
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            l10n.t("Bộ lọc chuyên sâu TikTok & Facebook", "TikTok & Facebook Deep Ad Filters"),
                            systemImage: "sparkles.rectangle.stack.fill"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Toggle(isOn: $blockTikTokAds) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Chặn quảng cáo & theo dõi TikTok", "Block TikTok Ads & Telemetry"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Chặn ads.tiktok.com, Pangle SDK, ByteOversea log — vẫn xem video & bình luận bình thường", "Blocks ads.tiktok.com, Pangle SDK & ByteOversea telemetry while keeping video playback"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Divider()

                        Toggle(isOn: $blockFacebookAds) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Chặn quảng cáo Facebook / Meta & Instagram", "Block Facebook / Meta & Instagram Ads"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Chặn Audience Network (an.facebook.com), Pixel, ads.facebook.com — giữ nguyên Newsfeed & Messenger", "Blocks Audience Network, Pixel & ad trackers without breaking Newsfeed or Messenger"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Divider()

                        Toggle(isOn: $blockQUIC443) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Chặn QUIC (UDP 443) chống app lách quảng cáo", "Block QUIC (UDP 443) Anti-Ad-Bypass"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Ép TikTok/Facebook/YouTube chạy TCP chuẩn để bộ lọc router chặn triệt để hơn", "Forces TikTok/Facebook/YouTube onto standard TCP for stronger router-level filtering"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Profiles Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.t("Chọn mức độ lọc tổng thể", "Select Overall Protection Level"))
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        ForEach(AdBlockProfile.allCases) { profile in
                            let active = (selectedProfile == profile)
                            Button {
                                selectedProfile = profile
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: profile.icon)
                                        .font(.title3)
                                        .foregroundStyle(active ? .white : CafeTheme.latte)
                                        .frame(width: 40, height: 40)
                                        .background(active ? CafeTheme.latte : CafeTheme.crema.opacity(0.2))
                                        .clipShape(Circle())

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
                                    if active {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(CafeTheme.onlineGreen)
                                    }
                                }
                                .padding(12)
                                .background(active ? CafeTheme.crema.opacity(isDarkMode ? 0.16 : 0.12) : CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? CafeTheme.latte : CafeTheme.border(isDarkMode), lineWidth: active ? 1.5 : 1))
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // Anti-Bypass Firewall Protection Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.t("Lớp chống vượt rào DNS (App & Smart TV)", "Anti-Bypass DNS Shield (Apps & Smart TVs)"))
                            .font(.headline)
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        Toggle(isOn: $forceDNS53) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Ép toàn bộ DNS cổng 53 qua BE7000", "Force All LAN Port 53 DNS to BE7000"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Chặn TV/App tự dùng 8.8.8.8 để lách quảng cáo", "Stops TVs/Apps from bypassing via hardcoded 8.8.8.8"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Toggle(isOn: $blockDoT853) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l10n.t("Chặn vượt rào DoT (cổng 853)", "Block Bypass DoT (Port 853)"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                Text(l10n.t("Đảm bảo 100% thiết bị lọc qua AdGuard Home trên router", "Ensures 100% devices filter through router AdGuard Home"))
                                    .font(.caption2)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            }
                        }
                        .tint(CafeTheme.latte)

                        Button {
                            Task {
                                isApplying = true
                                await client.applyAdBlock(
                                    profile: selectedProfile,
                                    forceDNS: forceDNS53,
                                    blockDoT: blockDoT853,
                                    tiktokAds: blockTikTokAds,
                                    facebookAds: blockFacebookAds,
                                    blockQUIC: blockQUIC443
                                )
                                isApplying = false
                            }
                        } label: {
                            HStack {
                                if isApplying { ProgressView().tint(.white) }
                                Image(systemName: "shield.lefthalf.filled")
                                Text(l10n.t("Áp dụng Bộ Lọc Quảng Cáo Cao Cấp", "Apply Premium Ad-Blocking"))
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

                    // Custom Domain Rule (Block or Whitelist)
                    VStack(alignment: .leading, spacing: 10) {
                        Label(
                            l10n.t("Chặn / Mở khóa tên miền tùy chỉnh", "Custom Domain Block / Whitelist"),
                            systemImage: "list.bullet.rectangle.portrait.fill"
                        )
                        .font(.headline)
                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        TextField(l10n.t("Nhập tên miền (vd: ads.tiktok.com)", "Enter domain (e.g. ads.tiktok.com)"), text: $customDomain)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .padding(11)
                            .background(CafeTheme.background(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        HStack(spacing: 10) {
                            Button {
                                let d = customDomain
                                Task {
                                    await client.addCustomAdBlockRule(domain: d, block: true)
                                    customDomain = ""
                                }
                            } label: {
                                Text(l10n.t("Chặn ngay", "Block Domain"))
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.dangerRed)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Button {
                                let d = customDomain
                                Task {
                                    await client.addCustomAdBlockRule(domain: d, block: false)
                                    customDomain = ""
                                }
                            } label: {
                                Text(l10n.t("Cho phép (Whitelist)", "Allow (Whitelist)"))
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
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
        .navigationTitle(l10n.t("Chặn quảng cáo", "Premium AdBlock"))
        .onAppear {
            selectedProfile = client.adBlockProfile
        }
    }
}
