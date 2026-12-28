import Foundation
import Network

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
/// so the app automatically switches between Offline LAN and Online Remote router endpoints.
@MainActor
final class NetworkMonitor: ObservableObject {
    @Published var networkType: PhoneNetworkType = .wifi
    @Published var isConnected: Bool = true

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.phibui.BE7000Cafe.networkMonitor")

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
            Task { @MainActor in
                self?.isConnected = (path.status == .satisfied)
                self?.networkType = type
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}
