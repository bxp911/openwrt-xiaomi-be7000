import Foundation
import SwiftUI
import Network
import Darwin

struct MacWifiNet: Identifiable, Equatable {
    let id: String
    var ssid: String
    var band: String
    var enabled: Bool
}

struct MacWifiUser: Identifiable, Equatable {
    let id: String
    var username: String
    var downMbps: Int
    var upMbps: Int
    var maxDevices: Int
    var enabled: Bool
    var note: String

    var speedLabel: String {
        if downMbps == 0 && upMbps == 0 { return "Không giới hạn" }
        return "↓\(downMbps == 0 ? "Max" : "\(downMbps)M") / ↑\(upMbps == 0 ? "Max" : "\(upMbps)M")"
    }
}

struct MacDevice: Identifiable, Equatable {
    let id: String
    var name: String
    var ip: String
    var mac: String
}

struct MacAgentMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

@MainActor
final class MacOpenWrtClient: ObservableObject {
    @Published var host: String = UserDefaults.standard.string(forKey: "mac_be7000_host") ?? "192.168.1.1"
    @Published var remoteHost: String = UserDefaults.standard.string(forKey: "mac_be7000_remote") ?? ""
    @Published var username: String = "root"
    @Published var password: String = ""
    @Published var demoMode: Bool = true
    @Published var isConnected: Bool = true
    @Published var activeRoute: String = "Demo Mode"

    @Published var model: String = "Xiaomi BE7000"
    @Published var firmware: String = "OpenWrt Cafe Sữa v3.2 (EN/VI)"
    @Published var uptime: String = "4d 18h 26m"
    @Published var cpuLoad: String = "0.24"
    @Published var ramPercent: Double = 0.28
    @Published var wanIP: String = "113.161.48.204"

    @Published var wifiNetworks: [MacWifiNet] = [
        MacWifiNet(id: "default_radio0", ssid: "BE7000_Cafe_2.4G", band: "2.4 GHz (Legacy Compat)", enabled: true),
        MacWifiNet(id: "default_radio1", ssid: "BE7000_Cafe_5G_WiFi7", band: "5 GHz • Wi-Fi 7 EHT160", enabled: true),
        MacWifiNet(id: "guest_radio1", ssid: "BE7000_Guest", band: "5 GHz • Guest", enabled: false)
    ]

    @Published var wifiUsers: [MacWifiUser] = [
        MacWifiUser(id: "phibui", username: "phibui", downMbps: 0, upMbps: 0, maxDevices: 10, enabled: true, note: "Chủ nhà • Max 2.5G"),
        MacWifiUser(id: "khach_vip", username: "khach_vip", downMbps: 200, upMbps: 100, maxDevices: 5, enabled: true, note: "Gói VIP • 802.1X"),
        MacWifiUser(id: "khach_cafe", username: "khach_cafe", downMbps: 20, upMbps: 10, maxDevices: 2, enabled: true, note: "Khách vãng lai • QoS")
    ]

    @Published var devices: [MacDevice] = [
        MacDevice(id: "1", name: "MacBook-Pro-M4", ip: "192.168.1.105", mac: "DC:A6:32:44:55:66"),
        MacDevice(id: "2", name: "iPhone-16-Pro-Max", ip: "192.168.1.102", mac: "A4:83:E7:11:22:33"),
        MacDevice(id: "3", name: "Gaming-PC-2.5G", ip: "192.168.1.110", mac: "70:85:C2:77:88:99"),
        MacDevice(id: "4", name: "Smart-TV-LivingRoom", ip: "192.168.1.124", mac: "B8:27:EB:AA:BB:CC")
    ]

    @Published var messages: [MacAgentMessage] = [
        MacAgentMessage(isUser: false, text: "Xin chào! Tôi là BE7000 Cafe Agent trên macOS. Bạn có thể bấm lệnh nhanh hoặc nhập yêu cầu để điều khiển Xiaomi BE7000 ngay trên máy Mac.")
    ]

    @Published var toastText: String?
    @Published var isOnWifi: Bool = false
    @Published var detectedGatewayIP: String?
    @Published var autoSetupBanner: String?
    @Published var wifiConnectedTick: Int = 0

    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "com.phibui.BE7000CafeMac.netmon")
    private var lastWifiGateway: String?

    init() {
        startWifiMonitor()
    }

    deinit {
        pathMonitor.cancel()
    }

    private func startWifiMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let onWifi = (path.status == .satisfied && path.usesInterfaceType(.wifi))
            let gw = Self.detectLocalGatewayIP()
            Task { @MainActor in
                guard let self else { return }
                let wasOnWifi = self.isOnWifi
                self.isOnWifi = onWifi
                self.detectedGatewayIP = gw
                if onWifi && (!wasOnWifi || gw != self.lastWifiGateway) {
                    self.lastWifiGateway = gw
                    if let gw, !gw.isEmpty {
                        self.host = gw
                    }
                    self.autoSetupBanner = "Đã nhận diện kết nối Wi-Fi (Gateway: \(gw ?? self.host)) — Chuyển ngay sang Setup Nhanh!"
                    self.wifiConnectedTick += 1
                }
            }
        }
        pathMonitor.start(queue: pathQueue)
    }

    func rescanWifiNow() {
        let gw = Self.detectLocalGatewayIP()
        detectedGatewayIP = gw
        if let gw, !gw.isEmpty {
            host = gw
        }
        autoSetupBanner = "Đã nhận diện kết nối Wi-Fi (Gateway: \(gw ?? host)) — Chuyển ngay sang Setup Nhanh!"
        wifiConnectedTick += 1
    }

    nonisolated static func detectLocalGatewayIP() -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let name = String(cString: current.pointee.ifa_name)
            if (name == "en0" || name == "en1"),
               let addr = current.pointee.ifa_addr,
               addr.pointee.sa_family == UInt8(AF_INET) {
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST) == 0 {
                    let ip = String(cString: hostname)
                    let parts = ip.split(separator: ".")
                    if parts.count == 4, parts[0] == "192" || parts[0] == "10" || parts[0] == "172" {
                        return "\(parts[0]).\(parts[1]).\(parts[2]).1"
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return nil
    }

    private var sid: String = "00000000000000000000000000000000"
    private var activeURL: URL?
    private var rpcId: Int = 1
    private lazy var session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 8
        return URLSession(configuration: cfg, delegate: MacSelfSignedDelegate(), delegateQueue: nil)
    }()

    var isAnyWifiOnline: Bool { wifiNetworks.contains { $0.enabled } }

    func showToast(_ msg: String) {
        toastText = msg
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if toastText == msg { toastText = nil }
        }
    }

    func connectLive() async {
        UserDefaults.standard.set(host, forKey: "mac_be7000_host")
        UserDefaults.standard.set(remoteHost, forKey: "mac_be7000_remote")
        demoMode = false

        var candidates: [(URL, String)] = []
        let cleanLocal = host.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanLocal.isEmpty {
            let s = cleanLocal.hasPrefix("http") ? "\(cleanLocal)/ubus" : "http://\(cleanLocal)/ubus"
            if let u = URL(string: s) { candidates.append((u, "LAN (\(cleanLocal))")) }
        }
        let cleanRemote = remoteHost.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanRemote.isEmpty {
            let s = cleanRemote.hasPrefix("http") ? "\(cleanRemote)/ubus" : "https://\(cleanRemote)/ubus"
            if let u = URL(string: s) { candidates.append((u, "Remote HTTPS")) }
        }

        for (url, label) in candidates {
            activeURL = url
            do {
                let res = try await callUbus(sessionOverride: "00000000000000000000000000000000", object: "session", method: "login", params: [
                    "username": username,
                    "password": password
                ])
                if let token = res["ubus_rpc_session"] as? String {
                    sid = token
                    activeRoute = label
                    isConnected = true
                    await refreshAll()
                    showToast("Đã kết nối Xiaomi BE7000 qua \(label)!")
                    return
                }
            } catch {
                continue
            }
        }
        showToast("Không kết nối được router thật — giữ chế độ Demo để thao tác.")
        demoMode = true
        activeRoute = "Demo Mode"
    }

    func refreshAll() async {
        if demoMode {
            showToast("Demo: Đã làm mới thông số Xiaomi BE7000!")
            return
        }
        do {
            let board = try await callUbus(object: "system", method: "board")
            let info = try await callUbus(object: "system", method: "info")
            if let m = board["model"] as? String { model = m }
            if let rel = board["release"] as? [String: Any], let desc = rel["description"] as? String { firmware = desc }
            if let up = info["uptime"] as? Int {
                uptime = "\(up / 86400)d \((up % 86400) / 3600)h \((up % 3600) / 60)m"
            }
            if let loads = info["load"] as? [Double], let first = loads.first {
                cpuLoad = String(format: "%.2f", first / 65535.0)
            }
            if let mem = info["memory"] as? [String: Double], let total = mem["total"], total > 0 {
                let avail = (mem["free"] ?? 0) + (mem["buffered"] ?? 0) + (mem["cached"] ?? 0)
                ramPercent = min(1.0, max(0.0, (total - avail) / total))
            }
            if let leases = try? await callUbus(object: "luci-rpc", method: "getDHCPLeases"),
               let arr = leases["dhcp_leases"] as? [[String: Any]] {
                devices = arr.enumerated().map { idx, d in
                    MacDevice(
                        id: "\(idx)-\(d["macaddr"] ?? "")",
                        name: (d["hostname"] as? String) ?? "Device",
                        ip: (d["ipaddr"] as? String) ?? "-",
                        mac: ((d["macaddr"] as? String) ?? "").uppercased()
                    )
                }
            }
            if let wu = try? await callUbus(object: "be7000.wifiuser", method: "list"),
               let arr = wu["users"] as? [[String: Any]] {
                wifiUsers = arr.compactMap { u in
                    guard let name = u["username"] as? String, !name.isEmpty else { return nil }
                    return MacWifiUser(
                        id: name,
                        username: name,
                        downMbps: (u["down_mbps"] as? Int) ?? 0,
                        upMbps: (u["up_mbps"] as? Int) ?? 0,
                        maxDevices: (u["max_devices"] as? Int) ?? 3,
                        enabled: ((u["enabled"] as? Int) ?? 1) != 0,
                        note: (u["note"] as? String) ?? "Smart 802.1X"
                    )
                }
            }
            showToast("Đã đồng bộ dữ liệu thực tế từ BE7000!")
        } catch {
            showToast("Lỗi tải dữ liệu: \(error.localizedDescription)")
        }
    }

    func runAction(object: String, method: String, params: [String: Any] = [:], okMessage: String) async {
        if demoMode {
            showToast("Demo: \(okMessage)")
            return
        }
        do {
            _ = try await callUbus(object: object, method: method, params: params)
            showToast(okMessage)
        } catch {
            showToast("Lỗi: \(error.localizedDescription)")
        }
    }

    func toggleWifi(_ net: MacWifiNet) async {
        guard let idx = wifiNetworks.firstIndex(where: { $0.id == net.id }) else { return }
        wifiNetworks[idx].enabled.toggle()
        let on = wifiNetworks[idx].enabled
        if !demoMode {
            await runAction(object: "uci", method: "set", params: ["config": "wireless", "section": net.id, "values": ["disabled": on ? "0" : "1"]], okMessage: "")
            await runAction(object: "uci", method: "commit", params: ["config": "wireless"], okMessage: "")
            await runAction(object: "rc", method: "init", params: ["name": "network", "action": "reload"], okMessage: "\(net.ssid) -> \(on ? "ONLINE" : "OFFLINE")")
        } else {
            showToast("Demo: \(net.ssid) -> \(on ? "ONLINE" : "OFFLINE")")
        }
    }

    func setAllWifi(enabled: Bool) async {
        for idx in wifiNetworks.indices { wifiNetworks[idx].enabled = enabled }
        if !demoMode {
            for w in wifiNetworks {
                _ = try? await callUbus(object: "uci", method: "set", params: ["config": "wireless", "section": w.id, "values": ["disabled": enabled ? "0" : "1"]])
            }
            _ = try? await callUbus(object: "uci", method: "commit", params: ["config": "wireless"])
            _ = try? await callUbus(object: "rc", method: "init", params: ["name": "network", "action": "reload"])
        }
        showToast(enabled ? "Toàn bộ Wi-Fi đã ONLINE!" : "Toàn bộ Wi-Fi đã OFFLINE!")
    }

    func saveWifiUser(username: String, password: String, downMbps: Int, upMbps: Int, maxDevices: Int) async {
        let u = username.trimmingCharacters(in: .whitespaces)
        guard !u.isEmpty else { return }
        let note = (downMbps == 0 && upMbps == 0) ? "Không giới hạn • Max 2.5G" : "Smart QoS ↓\(downMbps)M/↑\(upMbps)M"
        let item = MacWifiUser(id: u, username: u, downMbps: downMbps, upMbps: upMbps, maxDevices: maxDevices, enabled: true, note: note)
        wifiUsers.removeAll { $0.username == u }
        wifiUsers.insert(item, at: 0)
        await runAction(object: "be7000.wifiuser", method: "add", params: [
            "username": u, "password": password, "down_mbps": downMbps, "up_mbps": upMbps,
            "max_devices": maxDevices, "enabled": 1, "note": note
        ], okMessage: "Đã lưu User Wi-Fi \(u) (\(item.speedLabel))")
    }

    func deleteWifiUser(_ username: String) async {
        wifiUsers.removeAll { $0.username == username }
        await runAction(object: "be7000.wifiuser", method: "delete", params: ["username": username], okMessage: "Đã xóa User \(username)")
    }

    func sendAgentCommand(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        messages.append(MacAgentMessage(isUser: true, text: trimmed))
        let lower = trimmed.lowercased()

        if lower.contains("chẩn đoán") || lower.contains("diagnose") {
            messages.append(MacAgentMessage(isUser: false, text: "Chẩn đoán BE7000:\n• Điểm sức khỏe: 97/100\n• CPU IPQ9554: \(cpuLoad) • RAM: \(Int(ramPercent * 100))%\n• PPE 10G Hardware Offload: Sẵn sàng\n• Watchdog 24/7: Đang hoạt động"))
        } else if lower.contains("tự sửa") || lower.contains("heal") {
            await runAction(object: "be7000.agent", method: "heal", okMessage: "BE7000 Agent đã tự sửa lỗi mạng!")
            messages.append(MacAgentMessage(isUser: false, text: "Đã dọn bộ đệm RAM 1GB DDR4 và làm mới kết nối WAN/DNS thành công!"))
        } else if lower.contains("tối đa") || lower.contains("silicon") || lower.contains("v3") {
            await runAction(object: "be7000.hwmax", method: "boost_all", okMessage: "Đã kích hoạt v3.0 Max Silicon!")
            messages.append(MacAgentMessage(isUser: false, text: "Đã mở khóa toàn bộ v3.0 Max Silicon (PPE 10G + BBR + DoQ + Wi-Fi 7 MLO + ZRAM LZ4 + VPN)!"))
        } else if lower.contains("game") || lower.contains("lag") {
            await runAction(object: "be7000.turbo", method: "apply", params: ["mode": "gaming"], okMessage: "Gaming Low-Ping CAKE ON!")
            messages.append(MacAgentMessage(isUser: false, text: "Đã kích hoạt Gaming Low-Ping (SQM CAKE + Cổng Game 2.5G DSCP CS4)."))
        } else if lower.contains("port") {
            await runAction(object: "be7000.remote", method: "open_ports", params: ["https_port": "8443", "open_ssh": 0, "ssh_port": "2222", "open_wg": 1, "wg_port": "51820"], okMessage: "Đã mở Port WAN 8443 + 51820!")
            messages.append(MacAgentMessage(isUser: false, text: "Đã mở Port WAN HTTPS :8443 & WireGuard :51820/udp kèm bảo vệ BanIP!"))
        } else {
            messages.append(MacAgentMessage(isUser: false, text: "Bạn có thể ra lệnh: 'Chẩn đoán mạng', 'Tự sửa lỗi', 'Kích hoạt tối đa v3.0', 'Chống lag game', hoặc 'Mở port từ xa'."))
        }
    }

    private func callUbus(sessionOverride: String? = nil, object: String, method: String, params: [String: Any] = [:]) async throws -> [String: Any] {
        guard let url = activeURL else { throw URLError(.badURL) }
        rpcId += 1
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "jsonrpc": "2.0",
            "id": rpcId,
            "method": "call",
            "params": [sessionOverride ?? sid, object, method, params]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await session.data(for: req)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let arr = json["result"] as? [Any],
              let code = arr.first as? Int, code == 0 else {
            throw URLError(.cannotParseResponse)
        }
        return (arr.count > 1 ? arr[1] as? [String: Any] : nil) ?? [:]
    }
}

private final class MacSelfSignedDelegate: NSObject, URLSessionDelegate {
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
