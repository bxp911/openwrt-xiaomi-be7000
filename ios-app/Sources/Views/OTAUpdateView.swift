import SwiftUI

struct OTAUpdateView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @EnvironmentObject var ota: OTAUpdateManager
    @Binding var isDarkMode: Bool
    @State private var keepSettings = true
    @State private var showConfirmUpgrade = false

    var body: some View {
        ZStack {
            CafeTheme.background(isDarkMode).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // 0. Instant Zero-Repackage OTA Hub (Vercel + Router Hot-Patch + iOS Hot-Config)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label(l10n.t("OTA Tức Thì (Không Cần Đóng Gói Lại)", "Instant Zero-Repackage OTA"), systemImage: "bolt.circle.fill")
                                .font(.headline)
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            Spacer()
                            Text("v\(ota.installedHotConfigVersion)")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(CafeTheme.onlineGreen.opacity(0.18))
                                .foregroundStyle(CafeTheme.onlineGreen)
                                .clipShape(Capsule())
                        }

                        Text(l10n.t(
                            "App iPhone tự đồng bộ Hot-Config từ Vercel; Web tự cập nhật tức thì; Router cập nhật Hot-Patch 2 giây không cần khởi động lại!",
                            "iOS auto-syncs Hot-Config from Vercel; Web auto-updates instantly; Router applies 2s Hot-Patch with zero reboot!"
                        ))
                        .font(.caption)
                        .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                        HStack(spacing: 10) {
                            Button {
                                Task { await ota.applyRouterHotPatch(client: client) }
                            } label: {
                                Text(l10n.t("Hot-Patch Router (2 giây)", "Router Hot-Patch (2s)"))
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.heroGradient)
                                    .foregroundStyle(Color(hex: 0xFFF8F0))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            Button {
                                Task {
                                    await ota.checkVercelHotConfig()
                                    client.showToast(l10n.t("Đã đồng bộ Hot-Config v\(ota.installedHotConfigVersion)!", "Synced Hot-Config v\(ota.installedHotConfigVersion)!"))
                                }
                            } label: {
                                Text(l10n.t("Đồng bộ App OTA", "Sync App OTA"))
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.background(isDarkMode))
                                    .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 0b. Unified GitHub OTA Source Config (syncs to both Router & iPhone)
                    VStack(alignment: .leading, spacing: 10) {
                        Label(l10n.t("Nguồn cập nhật OTA chung (GitHub Repo)", "Unified OTA Source (GitHub Repo)"), systemImage: "shippingbox.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))

                        HStack(spacing: 8) {
                            TextField("user/openwrt-xiaomi-be7000", text: $ota.githubRepo)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .padding(10)
                                .background(CafeTheme.background(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            Button {
                                Task { await ota.saveRepoAndSyncRouter(client: client) }
                            } label: {
                                Text(l10n.t("Lưu & Đồng bộ", "Sync"))
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(CafeTheme.latte)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 1. Router OpenWrt Firmware OTA Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(l10n.t("Cập nhật OTA Firmware BE7000", "BE7000 Firmware OTA"), systemImage: "arrow.down.circle.fill")
                                .font(.headline)
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            Spacer()
                            if ota.firmwareOTA.updateAvailable {
                                Text(l10n.t("Có bản mới", "Update Ready"))
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(CafeTheme.onlineGreen.opacity(0.18))
                                    .foregroundStyle(CafeTheme.onlineGreen)
                                    .clipShape(Capsule())
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(l10n.t("Hiện tại", "Current")): \(ota.firmwareOTA.currentVersion)")
                                .font(.caption.monospaced())
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                            Text("\(l10n.t("Mới nhất", "Latest")): \(ota.firmwareOTA.latestVersion)")
                                .font(.caption.monospaced().bold())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            if !ota.firmwareOTA.notes.isEmpty {
                                Text(ota.firmwareOTA.notes)
                                    .font(.caption)
                                    .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                                    .padding(.top, 4)
                            }
                        }

                        Toggle(l10n.t("Giữ nguyên cấu hình khi nâng cấp", "Keep router settings"), isOn: $keepSettings)
                            .font(.subheadline)
                            .tint(CafeTheme.latte)

                        HStack(spacing: 10) {
                            Button {
                                Task { await ota.checkFirmwareOTA(client: client) }
                            } label: {
                                HStack {
                                    if ota.isCheckingFirmware { ProgressView() }
                                    Text(l10n.t("Kiểm tra", "Check"))
                                        .font(.subheadline.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CafeTheme.background(isDarkMode))
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                            }

                            Button {
                                showConfirmUpgrade = true
                            } label: {
                                HStack {
                                    if ota.isUpgradingFirmware { ProgressView().tint(.white) }
                                    Text(l10n.t("Cập nhật OTA", "Upgrade OTA"))
                                        .font(.subheadline.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(ota.firmwareOTA.updateAvailable ? CafeTheme.heroGradient : LinearGradient(colors: [CafeTheme.border(isDarkMode)], startPoint: .leading, endPoint: .trailing))
                                .foregroundStyle(ota.firmwareOTA.updateAvailable ? Color(hex: 0xFFF8F0) : CafeTheme.secondaryText(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .disabled(!ota.firmwareOTA.updateAvailable || ota.isUpgradingFirmware)
                        }
                    }
                    .cafeCard(isDark: isDarkMode)

                    // 2. iPhone App OTA Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(l10n.t("Cập nhật OTA App iPhone", "iPhone App OTA Update"), systemImage: "iphone.and.arrow.forward")
                                .font(.headline)
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            Spacer()
                            if ota.isAppUpdateAvailable {
                                Text("v\(ota.appOTA?.version ?? "")")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(CafeTheme.crema.opacity(0.22))
                                    .foregroundStyle(CafeTheme.roasted)
                                    .clipShape(Capsule())
                            }
                        }

                        Text("\(l10n.t("Phiên bản app hiện tại", "Installed app version")): v\(ota.currentAppVersion)")
                            .font(.caption.monospaced())
                            .foregroundStyle(CafeTheme.secondaryText(isDarkMode))

                        if let appInfo = ota.appOTA {
                            Text(l10n.t(appInfo.notesVI, appInfo.notesEN))
                                .font(.caption)
                                .foregroundStyle(CafeTheme.secondaryText(isDarkMode))
                        }

                        Button {
                            Task { await ota.checkAppOTA(demoMode: client.config.demoMode) }
                        } label: {
                            HStack {
                                if ota.isCheckingApp { ProgressView() }
                                Text(l10n.t("Kiểm tra bản App mới", "Check for App Update"))
                                    .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(CafeTheme.background(isDarkMode))
                            .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                        }

                        if ota.isAppUpdateAvailable {
                            HStack(spacing: 10) {
                                Button {
                                    ota.openAppOTAInstall(preferAltStore: true)
                                } label: {
                                    Text(l10n.t("Cập nhật AltStore / SideStore", "Update via SideStore"))
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(CafeTheme.heroGradient)
                                        .foregroundStyle(Color(hex: 0xFFF8F0))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }

                                Button {
                                    ota.openAppOTAInstall(preferAltStore: false)
                                } label: {
                                    Text(l10n.t("Cài OTA trực tiếp", "Direct iOS OTA"))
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
                .padding(16)
            }
        }
        .navigationTitle(l10n.t("Cập nhật OTA", "OTA Updates"))
        .task {
            await ota.checkFirmwareOTA(client: client)
            await ota.checkAppOTA(demoMode: client.config.demoMode)
        }
        .alert(l10n.t("Nâng cấp Firmware OTA?", "Install Firmware OTA?"), isPresented: $showConfirmUpgrade) {
            Button(l10n.t("Hủy", "Cancel"), role: .cancel) {}
            Button(l10n.t("Cài ngay", "Install Now"), role: .destructive) {
                Task { await ota.installFirmwareOTA(client: client, keepSettings: keepSettings) }
            }
        } message: {
            Text(l10n.t("Router sẽ tự tải bản mới, kiểm tra SHA-256 và khởi động lại. Không ngắt nguồn điện.", "Router will download, verify SHA-256, and reboot automatically. Do not unplug power."))
        }
    }
}
