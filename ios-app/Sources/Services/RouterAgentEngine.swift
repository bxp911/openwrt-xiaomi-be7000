import Foundation

struct AgentMessage: Identifiable, Equatable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let timestamp = Date()
}

/// On-device bilingual (VI/EN) AI Agent that understands natural-language commands
/// and directly executes real router actions via `OpenWrtClient` + `be7000.agent`.
@MainActor
final class RouterAgentEngine: ObservableObject {
    @Published var messages: [AgentMessage] = []
    @Published var isThinking: Bool = false
    @Published var healthScore: Int = 96

    init() {
        messages = [
            AgentMessage(
                isUser: false,
                text: "Xin chào! Tôi là BE7000 Cafe Agent. Bạn có thể ra lệnh tự nhiên như: \"Chẩn đoán mạng\", \"Tăng tốc tối đa\", \"Chống lag chơi game\", \"Gộp sóng 2.4G và 5G\", \"Bật IPTV Viettel\", \"Tắt Wi-Fi\", hoặc \"Tự sửa lỗi mạng\"."
            )
        ]
    }

    func send(_ prompt: String, client: OpenWrtClient, ota: OTAUpdateManager, vi: Bool) async {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        messages.append(AgentMessage(isUser: true, text: trimmed))
        isThinking = true
        defer { isThinking = false }

        let lower = trimmed.lowercased()
        let reply: String

        if lower.contains("chẩn đoán") || lower.contains("chan doan") || lower.contains("diagnose") || lower.contains("sức khỏe") || lower.contains("health") || lower.contains("kiểm tra mạng") {
            let diag = await client.agentDiagnose()
            healthScore = diag.score
            reply = vi
                ? "Kết quả chẩn đoán BE7000:\n• Điểm sức khỏe: \(diag.score)/100\n• Ping 1.1.1.1: \(diag.pingMs) ms\n• RAM đang dùng: \(diag.ramPct)%\n• Tải CPU: \(diag.cpuLoad)\n• Watchdog 24/7: \(client.agentWatchdogEnabled ? "Đang bật" : "Đang tắt")"
                : "BE7000 Diagnostics:\n• Health Score: \(diag.score)/100\n• Ping 1.1.1.1: \(diag.pingMs) ms\n• RAM Usage: \(diag.ramPct)%\n• CPU Load: \(diag.cpuLoad)"
        } else if lower.contains("tự sửa") || lower.contains("tu sua") || lower.contains("sửa lỗi") || lower.contains("heal") || lower.contains("fix network") || lower.contains("dọn ram") {
            let action = await client.agentHeal()
            reply = vi
                ? "Agent đã tự động sửa lỗi và làm mới bộ đệm RAM/DNS trên BE7000 (\(action)). Mạng đã ổn định trở lại!"
                : "Self-healing completed on BE7000 (\(action)). Cache cleared and DNS refreshed!"
        } else if lower.contains("game") || lower.contains("gaming") || lower.contains("lag") || lower.contains("ping") {
            await client.applyTurboProfile(.gaming)
            let bench = await client.runTurboBenchmark()
            reply = vi
                ? "Đã kích hoạt chế độ Gaming Low-Ping (SQM CAKE chống lag + TCP BBR + 4×4 MU-MIMO).\n\(bench)"
                : "Activated Ultra-Low Ping Gaming (SQM CAKE + TCP BBR + 4×4 MU-MIMO).\n\(bench)"
        } else if lower.contains("tăng tốc") || lower.contains("tang toc") || lower.contains("tối đa") || lower.contains("turbo") || lower.contains("speed") || lower.contains("nhanh") {
            await client.applyTurboProfile(.maxSpeed)
            await client.setMuMimo(enabled: true)
            reply = vi
                ? "Đã bật TurboNet v2.0 UltraMax 2.5G + 4×4 MU-MIMO (IRQ 4 nhân, NIC Ring Max, TCP BBR 32MB, HW Offload, PPPoE MSS) để khai thác 100% tốc độ đường truyền!"
                : "Activated TurboNet v2.0 UltraMax 2.5G + 4×4 MU-MIMO (4-Core IRQ, Max NIC Ring, 32MB BBR, HW Offload)!"
        } else if lower.contains("gộp sóng") || lower.contains("gop song") || lower.contains("merge") {
            await client.applyBandMode(mode: .merged, ssid2G: "BE7000_Cafe", ssid5G: "BE7000_Cafe", password: "", enable2G: true, enable5G: true)
            reply = vi
                ? "Đã bật Gộp sóng 2.4G + 5G (Smart Connect) kèm tự động tương thích thiết bị 2.4G đời cũ (WPA2-PSK, tắt PMF/802.11r trên 2.4G; 5G chạy Wi-Fi 7 tối đa)."
                : "Enabled Merged 2.4G + 5G Smart Connect with Auto Legacy 2.4G Compatibility!"
        } else if lower.contains("tách sóng") || lower.contains("tach song") || lower.contains("độc lập") || lower.contains("split") {
            await client.applyBandMode(mode: .split, ssid2G: "BE7000_Cafe_2.4G", ssid5G: "BE7000_Cafe_5G", password: "", enable2G: true, enable5G: true)
            reply = vi
                ? "Đã tách độc lập băng tần 2.4GHz (BE7000_Cafe_2.4G) và 5GHz Wi-Fi 7 (BE7000_Cafe_5G)."
                : "Split 2.4GHz and 5GHz Wi-Fi 7 into independent bands."
        } else if lower.contains("tắt wifi") || lower.contains("tat wifi") || lower.contains("wifi offline") {
            await client.setAllWifi(enabled: false)
            reply = vi ? "Đã chuyển toàn bộ sóng Wi-Fi sang trạng thái OFFLINE." : "All Wi-Fi networks are now OFFLINE."
        } else if lower.contains("bật wifi") || lower.contains("bat wifi") || lower.contains("wifi online") {
            await client.setAllWifi(enabled: true)
            reply = vi ? "Đã bật toàn bộ sóng Wi-Fi sang trạng thái ONLINE." : "All Wi-Fi networks are now ONLINE."
        } else if lower.contains("quảng cáo") || lower.contains("quang cao") || lower.contains("adblock") || lower.contains("adguard") {
            await client.applyAdBlock(profile: .ultimate, forceDNS: true, blockDoT: true)
            reply = vi
                ? "Đã bật Chặn Quảng Cáo Cao Cấp (HaGeZi PRO + OISD Big + ABPVN + Ép DNS 53 + Chặn DoT 853) cho toàn bộ iOS, Android, Smart TV & PC!"
                : "Enabled Premium Ad-Blocking (HaGeZi PRO + OISD Big + ABPVN + Anti-Bypass DNS) for all devices!"
        } else if lower.contains("iptv") {
            let isp: IPTVISP = lower.contains("vnpt") ? .vnpt : (lower.contains("fpt") ? .fpt : .viettel)
            await client.applyIPTV(enabled: true, isp: isp, vlanID: isp.defaultVLAN, udpxyPort: "4022", igmpSnooping: true)
            reply = vi
                ? "Đã bật IPTV (\(isp.displayName), VLAN \(isp.defaultVLAN), UDPXY :4022, IGMP Snooping chống lag Wi-Fi)."
                : "Enabled IPTV (\(isp.displayName), VLAN \(isp.defaultVLAN), UDPXY :4022, IGMP Snooping)."
        } else if lower.contains("ota") || lower.contains("cập nhật") || lower.contains("update") {
            await ota.checkAll(client: client)
            reply = vi
                ? "Đã kiểm tra OTA:\n• Firmware BE7000: \(ota.firmwareOTA.updateAvailable ? "Có bản mới \(ota.firmwareOTA.latestVersion)" : "Đang ở bản mới nhất (\(ota.firmwareOTA.currentVersion))")\n• App iPhone: \(ota.isAppUpdateAvailable ? "Có bản mới v\(ota.appOTA?.version ?? "")" : "Đang ở bản mới nhất (v\(ota.currentAppVersion))")"
                : "OTA Check Complete:\n• Firmware: \(ota.firmwareOTA.updateAvailable ? "Update \(ota.firmwareOTA.latestVersion) ready" : "Up to date")\n• iPhone App: \(ota.isAppUpdateAvailable ? "v\(ota.appOTA?.version ?? "") ready" : "Up to date")"
        } else if lower.contains("mesh") {
            await client.applyUniversalMesh(mode: .universalRoaming, meshID: "BE7000_Universal_Mesh", key: "", upstreamSSID: "")
            reply = vi
                ? "Đã kích hoạt Universal Mesh Đa Hãng (802.11k/v/r + DAWN Smart Roaming)."
                : "Activated Universal Cross-Vendor Mesh (802.11k/v/r + DAWN)."
        } else if lower.contains("reboot") || lower.contains("khởi động lại") {
            reply = vi
                ? "Để an toàn, bạn hãy bấm nút Khởi động lại (Reboot) ở màn hình Tổng quan để xác nhận."
                : "For safety, please confirm Reboot from the Dashboard screen."
        } else {
            reply = vi
                ? "Tôi có thể thực hiện ngay cho bạn: Chẩn đoán sức khỏe mạng, Tự sửa lỗi mạng/DNS, Tăng tốc tối đa 2.5G, Chống lag Gaming, Gộp/Tách sóng 2.4G & 5G, Bật IPTV, Kích hoạt Mesh đa hãng, hoặc Kiểm tra OTA. Hãy chọn lệnh nhanh bên dưới hoặc gõ yêu cầu!"
                : "I can run: Diagnose Network, Self-Heal WAN/DNS, TurboNet Max 2.5G, Gaming Low-Ping, Merge/Split 2.4G & 5G, Enable IPTV, Universal Mesh, or Check OTA. Tap a quick command below!"
        }

        messages.append(AgentMessage(isUser: false, text: reply))
    }
}
