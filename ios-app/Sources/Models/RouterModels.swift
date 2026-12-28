import Foundation

enum ConnectionMode: String, Codable, CaseIterable, Identifiable {
    case auto = "auto"
    case offlineLAN = "offline_lan"
    case onlineRemote = "online_remote"

    var id: String { rawValue }
    func label(vi: Bool) -> String {
        switch self {
        case .auto: return vi ? "Tự động" : "Auto"
        case .offlineLAN: return vi ? "Offline (LAN)" : "Offline (LAN)"
        case .onlineRemote: return vi ? "Online (Từ xa)" : "Online (Remote)"
        }
    }
}

struct RouterConnectionConfig: Codable, Equatable {
    var host: String = "192.168.1.1"
    var remoteHost: String = ""
    var username: String = "root"
    var password: String = ""
    var useHTTPS: Bool = false
    var connectionMode: ConnectionMode = .auto
    var autoConnect: Bool = true
    var demoMode: Bool = true
}

struct RouterStatus: Equatable {
    var model: String = "Xiaomi BE7000"
    var architecture: String = "Qualcomm IPQ9554 (qualcommbe/ipq95xx)"
    var firmware: String = "OpenWrt Cafe Sữa Edition"
    var kernel: String = "6.12"
    var uptimeSeconds: Int = 0
    var cpuLoad1m: Double = 0.0
    var memoryUsedMB: Double = 0.0
    var memoryTotalMB: Double = 1024.0
    var wanIP: String = "100.64.12.88"
    var isOnline: Bool = true

    var memoryPercent: Double {
        guard memoryTotalMB > 0 else { return 0 }
        return min(1.0, max(0.0, memoryUsedMB / memoryTotalMB))
    }

    var uptimeFormatted: String {
        let d = uptimeSeconds / 86400
        let h = (uptimeSeconds % 86400) / 3600
        let m = (uptimeSeconds % 3600) / 60
        return d > 0 ? "\(d)d \(h)h \(m)m" : "\(h)h \(m)m"
    }
}

struct WifiNetwork: Identifiable, Equatable {
    let id: String          // UCI section name (e.g. default_radio0)
    var ssid: String
    var band: String        // "2.4 GHz", "5 GHz", "6 GHz / Wi-Fi 7"
    var channel: String
    var isEnabled: Bool
    var password: String
    var connectedClients: Int
}

struct ConnectedDevice: Identifiable, Equatable {
    let id: String          // MAC address
    var hostname: String
    var ipAddress: String
    var macAddress: String
    var interfaceName: String
    var leaseRemainingSec: Int
}

struct RouterService: Identifiable, Equatable {
    let id: String          // init.d service name
    var titleVI: String
    var titleEN: String
    var subtitleVI: String
    var subtitleEN: String
    var icon: String
    var isRunning: Bool
}

struct WifiEnterpriseUser: Identifiable, Equatable {
    let id: String          // username
    var username: String
    var downMbps: Int = 0   // 0 = Unlimited (Max 2.5G)
    var upMbps: Int = 0     // 0 = Unlimited
    var maxDevices: Int = 3
    var isEnabled: Bool = true
    var note: String

    func speedBadge(vi: Bool) -> String {
        if downMbps == 0 && upMbps == 0 {
            return vi ? "Không giới hạn" : "Unlimited"
        }
        let d = downMbps == 0 ? "Max" : "\(downMbps)M"
        let u = upMbps == 0 ? "Max" : "\(upMbps)M"
        return "↓\(d) / ↑\(u)"
    }
}

enum EAPMethod: String, CaseIterable, Identifiable {
    case peap = "PEAP"
    case ttls = "TTLS"

    var id: String { rawValue }
    var eapTypeCode: Int {
        switch self {
        case .peap: return 25 // EAP-PEAP
        case .ttls: return 21 // EAP-TTLS
        }
    }
}
