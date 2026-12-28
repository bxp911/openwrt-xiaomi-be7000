import Foundation
import SwiftUI

struct FirmwareOTAInfo: Equatable {
    var currentVersion: String = "be7000-20261227"
    var latestVersion: String = "be7000-20261227"
    var updateAvailable: Bool = false
    var notes: String = ""
    var sha256: String = ""
}

struct AppOTAInfo: Codable, Equatable {
    var version: String
    var build: Int
    var notesVI: String
    var notesEN: String
    var itmsManifestURL: String
    var altstoreSourceURL: String
    var downloadURL: String
}

/// Handles OTA update checks & installation triggers for BOTH:
/// 1) OpenWrt Firmware on Xiaomi BE7000 (via ubus `be7000.ota`)
/// 2) BE7000 Cafe iOS App (via GitHub Releases manifest + AltStore/SideStore or itms-services OTA)
struct DynamicOTAConfig: Codable, Equatable {
    var ota_hub_version: String
    var updated_at: String
    var web_version: String
    var router_hotpatch_version: String
    var ios_hotconfig_version: String
    var notes_vi: String
    var notes_en: String
}

@MainActor
final class OTAUpdateManager: ObservableObject {
    @AppStorage("ota_github_repo") var githubRepo: String = "bxp911/openwrt-xiaomi-be7000" {
        didSet { objectWillChange.send() }
    }
    @AppStorage("ota_hotconfig_version") var installedHotConfigVersion: String = "2.0.0"

    let vercelOTAHubURL = "https://be7000-cafe-web.vercel.app/ota-config.json"

    var appManifestURL: String {
        "https://github.com/\(githubRepo)/releases/latest/download/ios-ota.json"
    }

    var firmwareManifestURL: String {
        "https://github.com/\(githubRepo)/releases/latest/download/ota-manifest.json"
    }

    @Published var firmwareOTA = FirmwareOTAInfo()
    @Published var appOTA: AppOTAInfo?
    @Published var hotConfig: DynamicOTAConfig?
    @Published var isCheckingFirmware = false
    @Published var isUpgradingFirmware = false
    @Published var isCheckingApp = false
    @Published var statusMessage: String?

    var hasAnyUpdate: Bool {
        firmwareOTA.updateAvailable || isAppUpdateAvailable || isHotConfigUpdateAvailable
    }

    var isHotConfigUpdateAvailable: Bool {
        guard let latest = hotConfig?.ios_hotconfig_version else { return false }
        return latest.compare(installedHotConfigVersion, options: .numeric) == .orderedDescending
    }

    func checkAll(client: OpenWrtClient) async {
        async let fw: Void = checkFirmwareOTA(client: client)
        async let app: Void = checkAppOTA(demoMode: client.config.demoMode)
        async let hot: Void = checkVercelHotConfig()
        _ = await (fw, app, hot)
    }

    func checkVercelHotConfig() async {
        guard let url = URL(string: "\(vercelOTAHubURL)?t=\(Int(Date().timeIntervalSince1970))") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(DynamicOTAConfig.self, from: data)
            self.hotConfig = decoded
            // Auto-apply hot-config silently without repackaging or reinstalling the iOS app!
            if decoded.ios_hotconfig_version.compare(installedHotConfigVersion, options: .numeric) == .orderedDescending {
                self.installedHotConfigVersion = decoded.ios_hotconfig_version
            }
        } catch {
            // Silent fallback when offline
        }
    }

    func applyRouterHotPatch(client: OpenWrtClient) async {
        isUpgradingFirmware = true
        defer { isUpgradingFirmware = false }
        if client.config.demoMode {
            try? await Task.sleep(nanoseconds: 500_000_000)
            client.showToast("Demo: Router Hot-Patch OTA applied in 2s (No Reboot)!")
            return
        }
        await client.triggerRouterHotPatch()
    }

    func saveRepoAndSyncRouter(client: OpenWrtClient) async {
        let trimmed = githubRepo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        githubRepo = trimmed
        if !client.config.demoMode {
            await client.setRouterOTAManifestURL(firmwareManifestURL)
        } else {
            client.showToast("Saved OTA Repo: \(trimmed)")
        }
        await checkAll(client: client)
    }

    var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var isAppUpdateAvailable: Bool {
        guard let latest = appOTA?.version else { return false }
        return latest.compare(currentAppVersion, options: .numeric) == .orderedDescending
    }

    // MARK: - 1. OpenWrt Firmware OTA
    func checkFirmwareOTA(client: OpenWrtClient) async {
        isCheckingFirmware = true
        defer { isCheckingFirmware = false }

        if client.config.demoMode {
            try? await Task.sleep(nanoseconds: 450_000_000)
            firmwareOTA = FirmwareOTAInfo(
                currentVersion: "be7000-20261220",
                latestVersion: "be7000-20261227",
                updateAvailable: true,
                notes: "Cafe Sữa Theme + Wi-Fi 7 stability + AdGuard Home update",
                sha256: "e3b0c44298fc1c149afbf4c8996fb924..."
            )
            return
        }

        if let res = await client.checkFirmwareOTA() {
            firmwareOTA = res
        } else {
            statusMessage = "Cannot reach router OTA service (be7000.ota)"
        }
    }

    func installFirmwareOTA(client: OpenWrtClient, keepSettings: Bool = true) async {
        isUpgradingFirmware = true
        defer { isUpgradingFirmware = false }

        if client.config.demoMode {
            client.showToast("Demo: Downloading & verifying SHA-256 sysupgrade.bin...")
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            firmwareOTA.currentVersion = firmwareOTA.latestVersion
            firmwareOTA.updateAvailable = false
            client.showToast("Demo: Firmware OTA updated to \(firmwareOTA.latestVersion)")
            return
        }

        await client.triggerFirmwareOTA(keepSettings: keepSettings)
    }

    // MARK: - 2. iOS App OTA
    func checkAppOTA(demoMode: Bool) async {
        isCheckingApp = true
        defer { isCheckingApp = false }

        if demoMode {
            try? await Task.sleep(nanoseconds: 450_000_000)
            appOTA = AppOTAInfo(
                version: "1.1.0",
                build: 2,
                notesVI: "Hỗ trợ cập nhật OTA không dây cho cả Firmware BE7000 và App iPhone.",
                notesEN: "Added wireless OTA updates for both BE7000 Firmware and iPhone App.",
                itmsManifestURL: "https://github.com/bxp911/openwrt-xiaomi-be7000/releases/latest/download/ios-manifest.plist",
                altstoreSourceURL: "https://raw.githubusercontent.com/bxp911/openwrt-xiaomi-be7000/main/ota/altstore-source.json",
                downloadURL: "https://github.com/bxp911/openwrt-xiaomi-be7000/releases/latest/download/BE7000Cafe.ipa"
            )
            return
        }

        guard let url = URL(string: appManifestURL) else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            appOTA = try JSONDecoder().decode(AppOTAInfo.self, from: data)
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    /// Triggers native iOS wireless OTA installation via `itms-services://` (for Enterprise/Ad-Hoc signed builds)
    /// or opens AltStore/SideStore source link for free Apple ID auto-updates.
    func openAppOTAInstall(preferAltStore: Bool) {
        guard let info = appOTA else { return }
        let targetURLString: String
        if preferAltStore {
            targetURLString = "altstore://source?url=\(info.altstoreSourceURL)"
        } else {
            targetURLString = "itms-services://?action=download-manifest&url=\(info.itmsManifestURL)"
        }
        if let url = URL(string: targetURLString) {
            UIApplication.shared.open(url)
        }
    }
}
