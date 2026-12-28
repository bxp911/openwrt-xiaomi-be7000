import Foundation

enum OpenWrtError: LocalizedError {
    case invalidURL
    case authFailed
    case rpcFailed(String)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid router address / Địa chỉ router không hợp lệ"
        case .authFailed: return "Login failed. Check router IP or password / Đăng nhập thất bại"
        case .rpcFailed(let msg): return "Router RPC error: \(msg)"
        case .networkError(let err): return err.localizedDescription
        }
    }
}

/// Manages OpenWrt ubus JSON-RPC 2.0 calls (or Demo Mode) for Xiaomi BE7000.
@MainActor
final class OpenWrtClient: ObservableObject {
    @Published var config = RouterConnectionConfig()
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var toastMessage: String?
    @Published var shouldOpenQuickSetup = false
    @Published var autoDetectedWifiBanner: String?

    private var lastPromptedWifiSession: String = ""

    @Published var status = RouterStatus()
    @Published var wifiNetworks: [WifiNetwork] = []
    @Published var devices: [ConnectedDevice] = []
    @Published var services: [RouterService] = []
    @Published var wifiUsers: [WifiEnterpriseUser] = []
    @Published var activeRouteLabel: String = "Demo"
    @Published var turboProfile: TurboProfile = .maxSpeed
    @Published var turboTcpCC: String = "bbr"
    @Published var wifiBandMode: WifiBandMode = .split
    @Published var meshMode: UniversalMeshMode = .universalRoaming
    @Published var muMimoEnabled: Bool = true
    @Published var iptvEnabled: Bool = true
    @Published var iptvISP: IPTVISP = .viettel
    @Published var remoteWebMode: RemoteWebMode = .cloudflare
    @Published var agentWatchdogEnabled: Bool = true
    @Published var nfcEnabled: Bool = true
    @Published var adBlockProfile: AdBlockProfile = .ultimate

    private var ubusSessionId: String = "00000000000000000000000000000000"
    private var rpcId: Int = 1
    private var activeBaseURL: URL?
    private let urlSession: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg, delegate: RouterSelfSignedCertDelegate(), delegateQueue: nil)
    }()

    private var localUbusURL: URL? {
        let scheme = config.useHTTPS ? "https" : "http"
        return URL(string: "\(scheme)://\(config.host)/ubus")
    }

    private var remoteUbusURL: URL? {
        let trimmed = config.remoteHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return URL(string: "\(trimmed)/ubus")
        }
        return URL(string: "https://\(trimmed)/ubus")
    }

    private var ubusURL: URL? {
        if let activeBaseURL { return activeBaseURL }
        switch config.connectionMode {
        case .offlineLAN: return localUbusURL
        case .onlineRemote: return remoteUbusURL ?? localUbusURL
        case .auto: return localUbusURL ?? remoteUbusURL
        }
    }

    init() {
        loadSavedConfig()
        loadDemoData()
    }

    // MARK: - Persistence
    private func loadSavedConfig() {
        if let data = UserDefaults.standard.data(forKey: "be7000_connection_config"),
           let decoded = try? JSONDecoder().decode(RouterConnectionConfig.self, from: data) {
            self.config = decoded
        }
    }

    func saveConfig() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: "be7000_connection_config")
        }
    }

    // MARK: - Auto-Detect Wi-Fi & Instant Quick Setup Transition
    func handleWifiConnectedForQuickSetup(
        gatewayIP: String?,
        ssid: String?,
        wifiSessionID: String,
        autoOpenEnabled: Bool,
        force: Bool = false
    ) {
        if let gw = gatewayIP, !gw.isEmpty {
            if config.host.isEmpty || config.host == "192.168.1.1" || config.host == "192.168.31.1" || gw != config.host {
                config.host = gw
                saveConfig()
            }
        }

        guard autoOpenEnabled || force else { return }
        let sessionKey = wifiSessionID.isEmpty ? "wifi@\(gatewayIP ?? config.host)" : wifiSessionID
        if !force && lastPromptedWifiSession == sessionKey {
            return
        }
        lastPromptedWifiSession = sessionKey

        let gwLabel = gatewayIP ?? config.host
        if let ssid, !ssid.isEmpty {
            autoDetectedWifiBanner = "Đã nhận diện Wi-Fi \"\(ssid)\" • Gateway \(gwLabel)"
        } else {
            autoDetectedWifiBanner = "Đã nhận diện kết nối Wi-Fi • Router \(gwLabel)"
        }
        shouldOpenQuickSetup = true
        showToast("Đã nhận diện Wi-Fi (\(gwLabel)) — Đang mở Setup Nhanh!")
    }

    // MARK: - Authentication & Smart Auto-Connect (Wi-Fi LAN <-> 4G/5G Remote)
    func autoConnectIfNeeded(phoneNetwork: PhoneNetworkType) async {
        guard config.autoConnect else { return }
        if config.demoMode {
            if !isAuthenticated {
                await connect(phoneNetwork: phoneNetwork)
            }
            return
        }
        await connect(phoneNetwork: phoneNetwork)
    }

    func connect(phoneNetwork: PhoneNetworkType = .wifi) async {
        isLoading = true
        defer { isLoading = false }
        saveConfig()

        if config.demoMode {
            loadDemoData()
            activeRouteLabel = (phoneNetwork == .cellular) ? "Demo (4G/5G Remote)" : "Demo (Wi-Fi LAN)"
            isAuthenticated = true
            return
        }

        // Build prioritized endpoints based on phone's current network (Wi-Fi vs 4G/5G)
        var candidates: [(URL, String, TimeInterval)] = []
        switch config.connectionMode {
        case .offlineLAN:
            if let u = localUbusURL { candidates.append((u, "Offline LAN", 4.0)) }
        case .onlineRemote:
            if let u = remoteUbusURL { candidates.append((u, "Online Remote", 8.0)) }
        case .auto:
            if phoneNetwork == .cellular {
                // On 4G/5G outside home: jump straight to Remote Online URL first!
                if let u = remoteUbusURL { candidates.append((u, "Online Remote (4G/5G)", 8.0)) }
                if let u = localUbusURL { candidates.append((u, "Offline LAN", 2.5)) }
            } else {
                // On Wi-Fi: try fast local LAN first (2.5s), fall back to Remote Online if on external Wi-Fi!
                if let u = localUbusURL { candidates.append((u, "Offline LAN (Wi-Fi)", 2.5)) }
                if let u = remoteUbusURL { candidates.append((u, "Online Remote (Wi-Fi)", 8.0)) }
            }
        }

        var lastError: Error = OpenWrtError.invalidURL
        for (candidateURL, label, timeout) in candidates {
            self.activeBaseURL = candidateURL
            do {
                let result = try await callUbus(
                    session: "00000000000000000000000000000000",
                    object: "session",
                    method: "login",
                    params: [
                        "username": config.username,
                        "password": config.password
                    ],
                    timeout: timeout
                )
                guard let sid = result["ubus_rpc_session"] as? String else {
                    throw OpenWrtError.authFailed
                }
                self.ubusSessionId = sid
                self.activeRouteLabel = label
                self.isAuthenticated = true
                await refreshAll()
                return
            } catch {
                lastError = error
            }
        }
        showToast(lastError.localizedDescription)
    }

    func disconnect() {
        isAuthenticated = false
        ubusSessionId = "00000000000000000000000000000000"
    }

    // MARK: - Coffee Shop Wi-Fi Captive Portal (Banner & Video)
    func applyCafePortal(
        enabled: Bool,
        shopName: String,
        bannerTitle: String,
        videoUrl: String,
        bannerImageUrl: String,
        countdownSec: Int
    ) async {
        if config.demoMode {
            showToast(enabled ? "Demo: Đã bật Trang Chào Wi-Fi Quán Cafe (\(shopName))!" : "Demo: Đã tắt Trang Chào Wi-Fi")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.portal", method: "apply", params: [
                "enabled": enabled ? 1 : 0,
                "shop_name": shopName,
                "banner_title": bannerTitle,
                "banner_subtitle": "Wi-Fi 7 Miễn phí tốc độ cao • Chúc Quý khách ngon miệng!",
                "video_url": videoUrl,
                "banner_image_url": bannerImageUrl,
                "countdown_sec": countdownSec,
                "require_login": 0,
                "free_down_mbps": 20,
                "free_up_mbps": 10,
                "redirect_url": "https://be7000-cafe-web.vercel.app"
            ])
            showToast(enabled ? "Đã bật Trang Chào Wi-Fi (\(shopName))!" : "Đã tắt Trang Chào Wi-Fi")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - Data Refresh
    func refreshAll() async {
        if config.demoMode {
            loadDemoData()
            return
        }

        isLoading = true
        defer { isLoading = false }

        async let boardTask: [String: Any]? = try? callUbus(object: "system", method: "board")
        async let infoTask: [String: Any]? = try? callUbus(object: "system", method: "info")
        async let leasesTask: [String: Any]? = try? callUbus(object: "luci-rpc", method: "getDHCPLeases")
        async let wifiTask: [String: Any]? = try? callUbus(object: "network.wireless", method: "status")

        let (board, info, leases, wifi) = await (boardTask, infoTask, leasesTask, wifiTask)

        var newStatus = status
        if let board {
            newStatus.model = (board["model"] as? String) ?? "Xiaomi BE7000"
            newStatus.kernel = (board["kernel"] as? String) ?? "-"
            if let release = board["release"] as? [String: Any] {
                newStatus.firmware = (release["description"] as? String) ?? "OpenWrt"
                newStatus.architecture = (release["target"] as? String) ?? "qualcommbe/ipq95xx"
            }
            newStatus.isOnline = true
        }
        if let info {
            newStatus.uptimeSeconds = (info["uptime"] as? Int) ?? 0
            if let loads = info["load"] as? [Int], let first = loads.first {
                newStatus.cpuLoad1m = Double(first) / 65535.0
            }
            if let mem = info["memory"] as? [String: Any] {
                let total = Double((mem["total"] as? Int) ?? 0)
                let free = Double((mem["free"] as? Int) ?? 0)
                    + Double((mem["buffered"] as? Int) ?? 0)
                    + Double((mem["cached"] as? Int) ?? 0)
                newStatus.memoryTotalMB = total / (1024 * 1024)
                newStatus.memoryUsedMB = max(0, total - free) / (1024 * 1024)
            }
        }
        self.status = newStatus

        if let leases, let leaseList = leases["dhcp_leases"] as? [[String: Any]] {
            self.devices = leaseList.compactMap { item in
                guard let mac = item["macaddr"] as? String,
                      let ip = item["ipaddr"] as? String else { return nil }
                return ConnectedDevice(
                    id: mac,
                    hostname: (item["hostname"] as? String) ?? "Unknown Device",
                    ipAddress: ip,
                    macAddress: mac.uppercased(),
                    interfaceName: "LAN / Wi-Fi",
                    leaseRemainingSec: (item["expires"] as? Int) ?? 3600
                )
            }
        }

        if let wifi {
            var parsedWifi: [WifiNetwork] = []
            for (radioName, radioVal) in wifi {
                guard let radioDict = radioVal as? [String: Any],
                      let interfaces = radioDict["interfaces"] as? [[String: Any]] else { continue }
                let cfg = radioDict["config"] as? [String: Any]
                let band = (cfg?["band"] as? String)?.uppercased() ?? radioName
                let channel = "\(cfg?["channel"] ?? "Auto")"
                for iface in interfaces {
                    let section = (iface["section"] as? String) ?? radioName
                    let ifCfg = iface["config"] as? [String: Any]
                    let ssid = (ifCfg?["ssid"] as? String) ?? "BE7000-\(radioName)"
                    let disabled = (ifCfg?["disabled"] as? Bool) ?? false
                    let key = (ifCfg?["key"] as? String) ?? ""
                    parsedWifi.append(WifiNetwork(
                        id: section,
                        ssid: ssid,
                        band: band,
                        channel: channel,
                        isEnabled: !disabled,
                        password: key,
                        connectedClients: 0
                    ))
                }
            }
            if !parsedWifi.isEmpty {
                self.wifiNetworks = parsedWifi.sorted { $0.band < $1.band }
            }
        }
    }

    // MARK: - Router Actions
    func toggleWifi(_ network: WifiNetwork) async {
        let newEnabled = !network.isEnabled
        if let idx = wifiNetworks.firstIndex(where: { $0.id == network.id }) {
            wifiNetworks[idx].isEnabled = newEnabled
        }

        if config.demoMode {
            showToast(newEnabled ? "Wi-Fi \(network.ssid) ON" : "Wi-Fi \(network.ssid) OFF")
            return
        }

        do {
            _ = try await callUbus(object: "uci", method: "set", params: [
                "config": "wireless",
                "section": network.id,
                "values": ["disabled": newEnabled ? "0" : "1"]
            ])
            _ = try await callUbus(object: "uci", method: "commit", params: ["config": "wireless"])
            _ = try await callUbus(object: "rc", method: "init", params: ["name": "network", "action": "reload"])
            showToast("Updated Wi-Fi \(network.ssid)")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    var isAnyWifiOnline: Bool {
        wifiNetworks.contains { $0.isEnabled }
    }

    func setAllWifi(enabled: Bool) async {
        for idx in wifiNetworks.indices {
            wifiNetworks[idx].isEnabled = enabled
        }

        if config.demoMode {
            showToast(enabled ? "All Wi-Fi -> ONLINE" : "All Wi-Fi -> OFFLINE")
            return
        }

        do {
            for net in wifiNetworks {
                _ = try await callUbus(object: "uci", method: "set", params: [
                    "config": "wireless",
                    "section": net.id,
                    "values": ["disabled": enabled ? "0" : "1"]
                ])
            }
            _ = try await callUbus(object: "uci", method: "commit", params: ["config": "wireless"])
            _ = try await callUbus(object: "rc", method: "init", params: ["name": "network", "action": "reload"])
            showToast(enabled ? "All Wi-Fi turned ONLINE" : "All Wi-Fi turned OFFLINE")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func syncRouterLanguage(_ lang: AppLanguage) async {
        if config.demoMode {
            showToast("Synced LuCI language -> \(lang.displayName)")
            return
        }
        do {
            _ = try await callUbus(object: "uci", method: "set", params: [
                "config": "luci",
                "section": "main",
                "values": ["lang": lang.rawValue]
            ])
            _ = try await callUbus(object: "uci", method: "commit", params: ["config": "luci"])
            showToast("LuCI language -> \(lang.displayName)")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func restartService(_ serviceName: String) async {
        if config.demoMode {
            showToast("Restarted \(serviceName)")
            return
        }
        do {
            _ = try await callUbus(object: "rc", method: "init", params: [
                "name": serviceName,
                "action": "restart"
            ])
            showToast("Restarted \(serviceName)")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func rebootRouter() async {
        if config.demoMode {
            showToast("Demo: Reboot command sent to BE7000")
            return
        }
        do {
            _ = try await callUbus(object: "system", method: "reboot")
            showToast("Xiaomi BE7000 is rebooting...")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func checkFirmwareOTA() async -> FirmwareOTAInfo? {
        do {
            let res = try await callUbus(object: "be7000.ota", method: "check")
            return FirmwareOTAInfo(
                currentVersion: (res["current_version"] as? String) ?? "-",
                latestVersion: (res["latest_version"] as? String) ?? "-",
                updateAvailable: (res["update_available"] as? Bool) ?? false,
                notes: (res["notes"] as? String) ?? "",
                sha256: (res["sha256"] as? String) ?? ""
            )
        } catch {
            showToast(error.localizedDescription)
            return nil
        }
    }

    func triggerFirmwareOTA(keepSettings: Bool) async {
        do {
            _ = try await callUbus(object: "be7000.ota", method: "upgrade", params: [
                "keep_settings": keepSettings ? 1 : 0
            ])
            showToast("OTA Firmware upgrade started! Router will reboot.")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func setRouterOTAManifestURL(_ url: String) async {
        do {
            _ = try await callUbus(object: "uci", method: "set", params: [
                "config": "bilingual",
                "section": "ota",
                "values": ["manifest_url": url]
            ])
            _ = try await callUbus(object: "uci", method: "commit", params: ["config": "bilingual"])
            showToast("Synced OTA URL to router!")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func triggerRouterHotPatch() async {
        do {
            _ = try await callUbus(object: "be7000.ota", method: "hotpatch")
            showToast("Router Hot-Patch OTA applied (No Reboot)!")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - Smart Wi-Fi User Auth & Per-User Bandwidth (FreeRADIUS + tc QoS)
    func fetchWifiEnterpriseUsers() async {
        guard !config.demoMode else { return }
        do {
            let res = try await callUbus(object: "be7000.wifiuser", method: "list")
            if let arr = res["users"] as? [[String: Any]] {
                let parsed: [WifiEnterpriseUser] = arr.compactMap { item in
                    guard let u = item["username"] as? String, !u.isEmpty else { return nil }
                    let down = (item["down_mbps"] as? Int) ?? 0
                    let up = (item["up_mbps"] as? Int) ?? 0
                    let maxd = (item["max_devices"] as? Int) ?? 3
                    let en = ((item["enabled"] as? Int) ?? 1) != 0
                    let note = (item["note"] as? String) ?? "Smart 802.1X"
                    return WifiEnterpriseUser(id: u, username: u, downMbps: down, upMbps: up, maxDevices: maxd, isEnabled: en, note: note)
                }
                self.wifiUsers = parsed
            }
        } catch {}
    }

    func saveWifiEnterpriseUser(
        username: String,
        password: String,
        downMbps: Int,
        upMbps: Int,
        maxDevices: Int,
        enabled: Bool = true,
        note: String = "Smart Wi-Fi 802.1X"
    ) async {
        let updated = WifiEnterpriseUser(
            id: username,
            username: username,
            downMbps: downMbps,
            upMbps: upMbps,
            maxDevices: maxDevices,
            isEnabled: enabled,
            note: note
        )
        if config.demoMode {
            wifiUsers.removeAll { $0.username == username }
            wifiUsers.insert(updated, at: 0)
            showToast("Đã lưu \(username) (\(updated.speedBadge(vi: true)))")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.wifiuser", method: "add", params: [
                "username": username,
                "password": password,
                "down_mbps": downMbps,
                "up_mbps": upMbps,
                "max_devices": maxDevices,
                "enabled": enabled ? 1 : 0,
                "note": note
            ])
            wifiUsers.removeAll { $0.username == username }
            wifiUsers.insert(updated, at: 0)
            showToast("Đã lưu \(username) (\(updated.speedBadge(vi: true)))")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func toggleWifiEnterpriseUser(_ user: WifiEnterpriseUser) async {
        await saveWifiEnterpriseUser(
            username: user.username,
            password: "",
            downMbps: user.downMbps,
            upMbps: user.upMbps,
            maxDevices: user.maxDevices,
            enabled: !user.isEnabled,
            note: user.note
        )
    }

    func addWifiEnterpriseUser(username: String, password: String) async {
        await saveWifiEnterpriseUser(username: username, password: password, downMbps: 0, upMbps: 0, maxDevices: 3, enabled: true)
    }

    func deleteWifiEnterpriseUser(username: String) async {
        wifiUsers.removeAll { $0.username == username }
        if config.demoMode {
            showToast("Đã xóa tài khoản Wi-Fi: \(username)")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.wifiuser", method: "delete", params: [
                "username": username
            ])
            showToast("Đã xóa tài khoản Wi-Fi: \(username)")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - TurboNet Acceleration Engine
    func applyTurboProfile(_ profile: TurboProfile) async {
        turboProfile = profile
        if config.demoMode {
            turboTcpCC = (profile == .stock) ? "cubic" : "bbr"
            showToast("TurboNet -> \(profile.title(vi: true))")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.turbo", method: "apply", params: [
                "mode": profile.rawValue
            ])
            showToast("TurboNet -> \(profile.title(vi: true))")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func setMuMimo(enabled: Bool) async {
        muMimoEnabled = enabled
        if config.demoMode {
            showToast(enabled ? "Demo: 4×4 MU-MIMO + Beamforming ON" : "Demo: MU-MIMO OFF")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.turbo", method: "mumimo", params: [
                "enabled": enabled ? 1 : 0
            ])
            showToast(enabled ? "4×4 MU-MIMO + Beamforming ON" : "MU-MIMO OFF")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func runTurboBenchmark() async -> String {
        if config.demoMode {
            try? await Task.sleep(nanoseconds: 500_000_000)
            return "Best DNS: 1.1.1.1 (8.4 ms)\nCloudflare: 8.4 ms | Google: 14.2 ms | Quad9: 21.6 ms"
        }
        do {
            let res = try await callUbus(object: "be7000.turbo", method: "benchmark")
            let best = (res["best_dns"] as? String) ?? "1.1.1.1"
            let bestMs = (res["best_ms"] as? String) ?? "-"
            let cf = (res["cloudflare_ms"] as? String) ?? "-"
            let gg = (res["google_ms"] as? String) ?? "-"
            let q9 = (res["quad9_ms"] as? String) ?? "-"
            return "Best DNS: \(best) (\(bestMs) ms)\nCloudflare: \(cf) ms | Google: \(gg) ms | Quad9: \(q9) ms"
        } catch {
            return "Benchmark error: \(error.localizedDescription)"
        }
    }

    // MARK: - Sync Old Wi-Fi & Static Device IPs
    func cloneOldWifi(ssid: String, password: String, compatMode: Bool) async {
        for idx in wifiNetworks.indices {
            wifiNetworks[idx].ssid = ssid
            wifiNetworks[idx].password = password
            wifiNetworks[idx].isEnabled = true
        }
        if config.demoMode {
            showToast("Demo: Cloned old Wi-Fi '\(ssid)' to BE7000")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.sync", method: "clone_wifi", params: [
                "ssid": ssid,
                "password": password,
                "compat_mode": compatMode ? 1 : 0
            ])
            showToast("Synced old Wi-Fi '\(ssid)' to BE7000!")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func syncStaticLeases(_ targets: [ConnectedDevice]) async {
        if config.demoMode {
            showToast("Demo: Synced \(targets.count) static device IPs")
            return
        }
        var synced = 0
        for dev in targets {
            do {
                _ = try await callUbus(object: "be7000.sync", method: "add_lease", params: [
                    "name": dev.hostname,
                    "mac": dev.macAddress,
                    "ip": dev.ipAddress
                ])
                synced += 1
            } catch {
                showToast(error.localizedDescription)
            }
        }
        showToast("Synced \(synced)/\(targets.count) static device IPs!")
    }

    // MARK: - 2.4G & 5G Split / Merged Band Mode
    func applyBandMode(
        mode: WifiBandMode,
        ssid2G: String,
        ssid5G: String,
        password: String,
        enable2G: Bool,
        enable5G: Bool
    ) async {
        wifiBandMode = mode
        if wifiNetworks.count >= 2 {
            wifiNetworks[0].ssid = ssid2G
            wifiNetworks[0].isEnabled = enable2G
            wifiNetworks[1].ssid = (mode == .merged) ? ssid2G : ssid5G
            wifiNetworks[1].isEnabled = enable5G
            if !password.isEmpty {
                wifiNetworks[0].password = password
                wifiNetworks[1].password = password
            }
        }

        if config.demoMode {
            showToast(mode == .merged ? "Demo: Merged 2.4G + 5G (\(ssid2G))" : "Demo: Split 2.4G (\(ssid2G)) & 5G (\(ssid5G))")
            return
        }

        do {
            _ = try await callUbus(object: "be7000.bandmode", method: "apply", params: [
                "mode": mode.rawValue,
                "ssid_2g": ssid2G,
                "ssid_5g": ssid5G,
                "password": password,
                "en_2g": enable2G ? 1 : 0,
                "en_5g": enable5G ? 1 : 0
            ])
            showToast(mode == .merged ? "Merged 2.4G + 5G applied!" : "Split 2.4G / 5G applied!")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - Universal Cross-Vendor Mesh
    func applyUniversalMesh(
        mode: UniversalMeshMode,
        meshID: String,
        key: String,
        upstreamSSID: String
    ) async {
        meshMode = mode
        if config.demoMode {
            showToast("Demo: \(mode.title(vi: true)) activated")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.mesh", method: "apply", params: [
                "mode": mode.rawValue,
                "mesh_id": meshID,
                "key": key,
                "upstream_ssid": upstreamSSID
            ])
            showToast("Universal Mesh active: \(mode.title(vi: true))")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - IPTV (Viettel / VNPT / FPT + IGMP + UDPXY)
    func applyIPTV(
        enabled: Bool,
        isp: IPTVISP,
        vlanID: String,
        udpxyPort: String,
        igmpSnooping: Bool
    ) async {
        iptvEnabled = enabled
        iptvISP = isp
        if config.demoMode {
            showToast(enabled ? "Demo: IPTV \(isp.displayName) (UDPXY :\(udpxyPort)) ON" : "Demo: IPTV OFF")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.iptv", method: "apply", params: [
                "enabled": enabled ? 1 : 0,
                "isp": isp.rawValue,
                "vlan_id": vlanID,
                "udpxy_port": udpxyPort,
                "igmp_snooping": igmpSnooping ? 1 : 0
            ])
            showToast(enabled ? "IPTV \(isp.displayName) ON (UDPXY :\(udpxyPort))" : "IPTV OFF")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - 1-Click Quick Setup Wizard
    func applyQuickSetup(
        wanProto: String,
        pppoeUser: String,
        pppoePass: String,
        bandMode: WifiBandMode,
        ssid2G: String,
        ssid5G: String,
        wifiPass: String,
        turboProfile: TurboProfile,
        luciLang: AppLanguage,
        iptvEnabled: Bool,
        iptvISP: IPTVISP
    ) async {
        self.wifiBandMode = bandMode
        self.turboProfile = turboProfile
        self.muMimoEnabled = true
        self.iptvEnabled = iptvEnabled
        self.iptvISP = iptvISP

        if wifiNetworks.count >= 2 {
            wifiNetworks[0].ssid = ssid2G
            wifiNetworks[1].ssid = (bandMode == .merged) ? ssid2G : ssid5G
            if !wifiPass.isEmpty {
                wifiNetworks[0].password = wifiPass
                wifiNetworks[1].password = wifiPass
            }
        }

        if config.demoMode {
            try? await Task.sleep(nanoseconds: 600_000_000)
            showToast("Demo: Quick Setup applied to BE7000!")
            return
        }

        do {
            _ = try await callUbus(object: "be7000.setup", method: "apply", params: [
                "wan_proto": wanProto,
                "pppoe_user": pppoeUser,
                "pppoe_pass": pppoePass,
                "band_mode": bandMode.rawValue,
                "ssid_2g": ssid2G,
                "ssid_5g": ssid5G,
                "wifi_pass": wifiPass,
                "turbo_mode": turboProfile.rawValue,
                "luci_lang": luciLang.rawValue,
                "iptv_en": iptvEnabled ? 1 : 0,
                "iptv_isp": iptvISP.rawValue
            ])
            showToast("Quick Setup applied to Xiaomi BE7000!")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - Remote Web Access Gateway (Cloudflare Tunnel / Tailscale / DDNS HTTPS)
    func applyRemoteWeb(
        mode: RemoteWebMode,
        domain: String,
        token: String,
        port: String
    ) async {
        remoteWebMode = mode
        if !domain.isEmpty {
            config.remoteHost = (mode == .ddnsHttps) ? "\(domain):\(port)" : domain
            saveConfig()
        }
        if config.demoMode {
            showToast("Demo: Remote Web -> \(mode.title(vi: true))")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.remote", method: "apply", params: [
                "mode": mode.rawValue,
                "domain": domain,
                "token": token,
                "port": port
            ])
            showToast("Remote Web active: \(mode.title(vi: true))")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - On-Router Autonomous Agent (`be7000.agent`)
    func agentDiagnose() async -> (score: Int, pingMs: String, ramPct: Int, cpuLoad: String) {
        if config.demoMode {
            try? await Task.sleep(nanoseconds: 350_000_000)
            return (96, "8.4", Int(status.memoryPercent * 100), String(format: "%.2f", status.cpuLoad1m))
        }
        do {
            let res = try await callUbus(object: "be7000.agent", method: "diagnose")
            let score = (res["health_score"] as? Int) ?? 90
            let ping = (res["ping_ms"] as? String) ?? "-"
            let ram = (res["ram_pct"] as? Int) ?? 0
            let cpu = (res["cpu_load"] as? String) ?? "0.00"
            return (score, ping, ram, cpu)
        } catch {
            return (70, "N/A", Int(status.memoryPercent * 100), String(format: "%.2f", status.cpuLoad1m))
        }
    }

    func agentHeal() async -> String {
        if config.demoMode {
            try? await Task.sleep(nanoseconds: 450_000_000)
            return "cleared_cache_and_refreshed_dns"
        }
        do {
            let res = try await callUbus(object: "be7000.agent", method: "heal")
            return (res["action"] as? String) ?? "healed"
        } catch {
            return error.localizedDescription
        }
    }

    func setAgentWatchdog(enabled: Bool) async {
        agentWatchdogEnabled = enabled
        if config.demoMode {
            showToast(enabled ? "Demo: 24/7 Router Agent ON" : "Demo: 24/7 Router Agent OFF")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.agent", method: "set_watchdog", params: [
                "enabled": enabled ? 1 : 0
            ])
            showToast(enabled ? "24/7 Router Agent ON" : "24/7 Router Agent OFF")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - Router NFC Wi-Fi Touch-to-Connect (`be7000.nfc`)
    func syncRouterNFC(enabled: Bool, ssid: String, password: String) async {
        nfcEnabled = enabled
        if config.demoMode {
            showToast(enabled ? "Demo: Synced NFC Wi-Fi '\(ssid)' to BE7000" : "Demo: Router NFC OFF")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.nfc", method: "sync", params: [
                "enabled": enabled ? 1 : 0,
                "ssid": ssid,
                "password": password,
                "enc": "WPA"
            ])
            showToast(enabled ? "Synced NFC Wi-Fi '\(ssid)' to BE7000!" : "Router NFC disabled")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - Premium Multi-Platform Ad-Blocking (`be7000.adblock`)
    func applyAdBlock(
        profile: AdBlockProfile,
        forceDNS: Bool,
        blockDoT: Bool,
        tiktokAds: Bool = true,
        facebookAds: Bool = true,
        blockQUIC: Bool = true
    ) async {
        adBlockProfile = profile
        if config.demoMode {
            let tags = [tiktokAds ? "TikTok" : nil, facebookAds ? "Facebook" : nil, blockQUIC ? "QUIC" : nil].compactMap { $0 }.joined(separator: "+")
            showToast("Demo: AdBlock \(profile.rawValue.uppercased()) (\(tags))")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.adblock", method: "apply", params: [
                "profile": profile.rawValue,
                "force_dns": forceDNS ? 1 : 0,
                "block_dot": blockDoT ? 1 : 0,
                "tiktok_ads": tiktokAds ? 1 : 0,
                "facebook_ads": facebookAds ? 1 : 0,
                "block_quic": blockQUIC ? 1 : 0
            ])
            showToast("AdBlock active: \(profile.title(vi: true))")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func addCustomAdBlockRule(domain: String, block: Bool) async {
        let clean = domain.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else { return }
        if config.demoMode {
            showToast(block ? "Demo: Đã chặn tên miền \(clean)" : "Demo: Đã cho phép \(clean)")
            return
        }
        do {
            _ = try await callUbus(object: "be7000.adblock", method: "add_rule", params: [
                "domain": clean,
                "action": block ? "block" : "allow"
            ])
            showToast(block ? "Đã chặn tên miền \(clean)" : "Đã thêm ngoại lệ \(clean)")
        } catch {
            showToast(error.localizedDescription)
        }
    }

    // MARK: - BE7000 Full Hardware Unleashing (`be7000.hwmax`)
    func fetchHardwareStatus() async -> (cpuMhz: Int, cpuTemp: Int, portsMode: String, usbStatus: String)? {
        if config.demoMode {
            return (1500, 47, "standard", "USB 3.0 5Gbps • 1TB NVMe (640GB trống)")
        }
        do {
            let res = try await callUbus(object: "be7000.hwmax", method: "status")
            let mhz = (res["cpu_mhz"] as? Int) ?? 1500
            let temp = (res["cpu_temp_c"] as? Int) ?? 48
            let ports = (res["ports_mode"] as? String) ?? "standard"
            let usb = (res["usb3"] as? String) ?? "USB 3.0 Ready"
            return (mhz, temp, ports, usb)
        } catch {
            return nil
        }
    }

    func applyHardwareCPU(mode: String) async {
        if config.demoMode { showToast("Demo: IPQ9554 CPU -> \(mode.uppercased())"); return }
        do {
            _ = try await callUbus(object: "be7000.hwmax", method: "cpu_mode", params: ["mode": mode])
            showToast("Đã áp dụng IPQ9554 CPU -> \(mode.uppercased())")
        } catch { showToast(error.localizedDescription) }
    }

    func applyHardwarePorts(mode: String) async {
        if config.demoMode { showToast("Demo: 4×2.5G Ports -> \(mode.uppercased())"); return }
        do {
            _ = try await callUbus(object: "be7000.hwmax", method: "ports_mode", params: ["mode": mode])
            showToast("Đã cấu hình 4×2.5G -> \(mode.uppercased())")
        } catch { showToast(error.localizedDescription) }
    }

    func applyHardwareWifi7(mlo: Bool, twt: Bool, bw160: Bool) async {
        if config.demoMode { showToast("Demo: Wi-Fi 7 Full Silicon (4K-QAM • 160MHz • MLO)"); return }
        do {
            _ = try await callUbus(object: "be7000.hwmax", method: "wifi7_pro", params: [
                "mlo": mlo ? 1 : 0, "twt": twt ? 1 : 0, "bw160": bw160 ? 1 : 0
            ])
            showToast("Đã kích hoạt Wi-Fi 7 Full Silicon!")
        } catch { showToast(error.localizedDescription) }
    }

    func applyHardwareUSBNas(samba: Bool, timeMachine: Bool, dlna: Bool, aria2: Bool) async {
        if config.demoMode { showToast("Demo: Đã bật USB 3.0 Private Cloud & NAS"); return }
        do {
            _ = try await callUbus(object: "be7000.hwmax", method: "usb_nas", params: [
                "samba": samba ? 1 : 0, "timemachine": timeMachine ? 1 : 0,
                "dlna": dlna ? 1 : 0, "aria2": aria2 ? 1 : 0
            ])
            showToast("Đã áp dụng dịch vụ USB 3.0 NAS!")
        } catch { showToast(error.localizedDescription) }
    }

    func applyHardwareV3Action(method: String, label: String) async {
        if config.demoMode { showToast("Demo v3.0: \(label)"); return }
        do {
            _ = try await callUbus(object: "be7000.hwmax", method: method)
            showToast("v3.0 Active: \(label)")
        } catch { showToast(error.localizedDescription) }
    }

    func openRemoteWANPorts(httpsPort: String, openSSH: Bool, sshPort: String, openWG: Bool, wgPort: String) async -> String? {
        if config.demoMode {
            let demoURL = "https://113.161.48.204:\(httpsPort)/remote/"
            config.remoteHost = "https://113.161.48.204:\(httpsPort)"
            saveConfig()
            showToast("Demo: Đã mở Port WAN HTTPS :\(httpsPort)" + (openSSH ? " + SSH :\(sshPort)" : "") + (openWG ? " + WG :\(wgPort)" : ""))
            return demoURL
        }
        do {
            let res = try await callUbus(object: "be7000.remote", method: "open_ports", params: [
                "https_port": httpsPort,
                "open_ssh": openSSH ? 1 : 0,
                "ssh_port": sshPort,
                "open_wg": openWG ? 1 : 0,
                "wg_port": wgPort
            ])
            let pubIP = (res["public_ip"] as? String) ?? ""
            if !pubIP.isEmpty {
                config.remoteHost = "https://\(pubIP):\(httpsPort)"
                saveConfig()
            }
            showToast("Đã mở Port WAN truy cập từ xa (:\(httpsPort))!")
            return (res["url"] as? String)
        } catch {
            showToast(error.localizedDescription)
            return nil
        }
    }

    func closeRemoteWANPorts() async {
        if config.demoMode { showToast("Demo: Đã đóng toàn bộ Port WAN"); return }
        do {
            _ = try await callUbus(object: "be7000.remote", method: "close_ports")
            showToast("Đã đóng toàn bộ Port WAN (Chỉ LAN)")
        } catch { showToast(error.localizedDescription) }
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }

    // MARK: - Low-level ubus JSON-RPC 2.0
    private func callUbus(
        session: String? = nil,
        object: String,
        method: String,
        params: [String: Any] = [:],
        timeout: TimeInterval = 8
    ) async throws -> [String: Any] {
        guard let url = ubusURL else { throw OpenWrtError.invalidURL }
        rpcId += 1

        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": rpcId,
            "method": "call",
            "params": [session ?? ubusSessionId, object, method, params]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, _) = try await urlSession.data(for: request)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let resultArr = json["result"] as? [Any],
              let code = resultArr.first as? Int else {
            throw OpenWrtError.rpcFailed("Malformed response")
        }
        guard code == 0 else {
            throw OpenWrtError.rpcFailed("ubus status code \(code)")
        }
        return (resultArr.count > 1 ? resultArr[1] as? [String: Any] : nil) ?? [:]
    }

    // MARK: - Demo Mode Data
    private func loadDemoData() {
        status = RouterStatus(
            model: "Xiaomi BE7000",
            architecture: "Qualcomm IPQ9554 (4× 2.5G)",
            firmware: "OpenWrt 24.10 • Cafe Sữa EN/VI",
            kernel: "6.12.18",
            uptimeSeconds: 412_380,
            cpuLoad1m: 0.24,
            memoryUsedMB: 286,
            memoryTotalMB: 1024,
            wanIP: "113.161.48.204",
            isOnline: true
        )

        wifiNetworks = [
            WifiNetwork(id: "default_radio0", ssid: "BE7000_Cafe_2.4G", band: "2.4 GHz", channel: "6", isEnabled: true, password: "cafesua2026", connectedClients: 5),
            WifiNetwork(id: "default_radio1", ssid: "BE7000_Cafe_5G_WiFi7", band: "5 GHz • Wi-Fi 7", channel: "36", isEnabled: true, password: "cafesua2026", connectedClients: 7),
            WifiNetwork(id: "guest_radio1", ssid: "BE7000_Guest", band: "5 GHz • Guest", channel: "36", isEnabled: false, password: "welcome123", connectedClients: 0)
        ]

        devices = [
            ConnectedDevice(id: "A4:83:E7:11:22:33", hostname: "iPhone-16-Pro", ipAddress: "192.168.1.102", macAddress: "A4:83:E7:11:22:33", interfaceName: "5 GHz Wi-Fi 7", leaseRemainingSec: 39800),
            ConnectedDevice(id: "DC:A6:32:44:55:66", hostname: "MacBook-Pro-M4", ipAddress: "192.168.1.105", macAddress: "DC:A6:32:44:55:66", interfaceName: "2.5G LAN1", leaseRemainingSec: 41200),
            ConnectedDevice(id: "70:85:C2:77:88:99", hostname: "Gaming-PC", ipAddress: "192.168.1.110", macAddress: "70:85:C2:77:88:99", interfaceName: "2.5G LAN2", leaseRemainingSec: 38100),
            ConnectedDevice(id: "B8:27:EB:AA:BB:CC", hostname: "Smart-TV-LivingRoom", ipAddress: "192.168.1.124", macAddress: "B8:27:EB:AA:BB:CC", interfaceName: "5 GHz Wi-Fi", leaseRemainingSec: 29400)
        ]

        services = [
            RouterService(id: "adguardhome", titleVI: "AdGuard Home", titleEN: "AdGuard Home", subtitleVI: "Chặn quảng cáo toàn mạng", subtitleEN: "Network-wide Ad Blocker", icon: "shield.lefthalf.filled", isRunning: true),
            RouterService(id: "tailscale", titleVI: "Tailscale VPN", titleEN: "Tailscale VPN", subtitleVI: "Mạng riêng ảo Mesh", subtitleEN: "Zero-config Mesh VPN", icon: "lock.shield", isRunning: true),
            RouterService(id: "samba4", titleVI: "Samba4 NAS", titleEN: "Samba4 NAS", subtitleVI: "Chia sẻ ổ cứng USB 3.0", subtitleEN: "USB 3.0 File Sharing", icon: "externaldrive.connected.to.line.below", isRunning: true),
            RouterService(id: "sqm", titleVI: "SQM QoS (CAKE)", titleEN: "SQM QoS (CAKE)", subtitleVI: "Giảm ping & chống lag", subtitleEN: "Anti-bufferbloat QoS", icon: "speedometer", isRunning: true),
            RouterService(id: "dnsmasq", titleVI: "DNS & DHCP", titleEN: "DNS & DHCP", subtitleVI: "Cấp phát IP nội bộ", subtitleEN: "Local IP & DNS Resolver", icon: "network", isRunning: true)
        ]

        wifiUsers = [
            WifiEnterpriseUser(id: "phibui", username: "phibui", downMbps: 0, upMbps: 0, maxDevices: 10, isEnabled: true, note: "Chủ nhà • Max 2.5G"),
            WifiEnterpriseUser(id: "khach_vip", username: "khach_vip", downMbps: 200, upMbps: 100, maxDevices: 5, isEnabled: true, note: "Gói VIP • 802.1X PEAP"),
            WifiEnterpriseUser(id: "khach_cafe", username: "khach_cafe", downMbps: 20, upMbps: 10, maxDevices: 2, isEnabled: true, note: "Khách vãng lai • QoS")
        ]
    }
}

/// Allows connecting to OpenWrt's built-in self-signed uhttpd HTTPS certificate on local LAN / DDNS.
private final class RouterSelfSignedCertDelegate: NSObject, URLSessionDelegate {
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
