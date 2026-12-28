import Foundation
import Network
import NetworkExtension
import Darwin

enum PhoneNetworkType: String, Equatable {
    case wifi
    case cellular
    case other
    case offline

    func label(vi: Bool) -> String {
        switch self {
        case .wifi: return "Wi-Fi"
        case .cellular: return "4G / 5G"
        case .other: return vi ? "Mạng khác" : "Other"
        case .offline: return vi ? "Mất mạng" : "No Network"
        }
    }

    var icon: String {
        switch self {
        case .wifi: return "wifi"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .other: return "network"
        case .offline: return "wifi.slash"
        }
    }
}

/// Watches live iPhone connectivity (Wi-Fi vs 4G/5G) using Apple's Network framework
/// and detects Wi-Fi join / gateway changes so the app can immediately open Quick Setup.
@MainActor
final class NetworkMonitor: ObservableObject {
    @Published var networkType: PhoneNetworkType = .wifi
    @Published var isConnected: Bool = true
    @Published var detectedSSID: String?
    @Published var detectedGatewayIP: String?
    @Published var wifiSessionID: String = ""
    @Published var wifiConnectedTick: Int = 0

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.phibui.BE7000Cafe.networkMonitor")
    private var lastType: PhoneNetworkType = .offline

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let type: PhoneNetworkType
            if path.status != .satisfied {
                type = .offline
            } else if path.usesInterfaceType(.wifi) {
                type = .wifi
            } else if path.usesInterfaceType(.cellular) {
                type = .cellular
            } else {
                type = .other
            }
            let gw = Self.detectLocalWifiGateway()
            Task { @MainActor in
                guard let self else { return }
                self.isConnected = (path.status == .satisfied)
                let previousType = self.lastType
                self.lastType = type
                self.networkType = type

                if type == .wifi {
                    self.detectedGatewayIP = gw
                    await self.refreshWifiMetadata(gateway: gw, transitionedToWifi: previousType != .wifi)
                } else {
                    self.detectedSSID = nil
                    self.detectedGatewayIP = nil
                }
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }

    func rescanCurrentWifi() async {
        let gw = Self.detectLocalWifiGateway()
        self.detectedGatewayIP = gw
        if networkType == .wifi || gw != nil {
            await refreshWifiMetadata(gateway: gw, transitionedToWifi: true)
        }
    }

    private func refreshWifiMetadata(gateway: String?, transitionedToWifi: Bool) async {
        let ssid: String? = await withCheckedContinuation { continuation in
            NEHotspotNetwork.fetchCurrent { network in
                continuation.resume(returning: network?.ssid)
            }
        }
        self.detectedSSID = ssid
        let newSession = "\(ssid ?? "wifi")@\(gateway ?? "lan")"
        if transitionedToWifi || newSession != self.wifiSessionID {
            self.wifiSessionID = newSession
            self.wifiConnectedTick += 1
        }
    }

    /// Reads the iPhone's active Wi-Fi (`en0`) IPv4 address and derives the likely router gateway (`.1`).
    nonisolated static func detectLocalWifiGateway() -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let name = String(cString: current.pointee.ifa_name)
            if name == "en0", let addr = current.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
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
}
