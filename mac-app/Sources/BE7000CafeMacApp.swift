import SwiftUI
import AppKit

enum MacTab: String, CaseIterable, Identifiable {
    case quickSetup = "Setup Nhanh"
    case dashboard = "Tổng quan"
    case wifi = "Wi-Fi 7 & Cafe"
    case hardware = "Phần cứng v3.0"
    case adblock = "Bảo mật & IPTV"
    case agent = "AI Agent"
    case remote = "Port & OTA"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .quickSetup: return "wand.and.stars"
        case .dashboard: return "cup.and.saucer.fill"
        case .wifi: return "wifi"
        case .hardware: return "cpu.fill"
        case .adblock: return "shield.checkered"
        case .agent: return "sparkles"
        case .remote: return "network.badge.shield.half.filled"
        }
    }
}

@main
struct BE7000CafeMacApp: App {
    @StateObject private var client = MacOpenWrtClient()
    @AppStorage("mac_dark_mode") private var isDark: Bool = false
    @AppStorage("mac_tet_mode") private var isTet: Bool = true

    var body: some Scene {
        WindowGroup("BE7000 Cafe — Xiaomi BE7000 Controller") {
            MacRootView(isDark: $isDark, isTet: $isTet)
                .environmentObject(client)
                .preferredColorScheme(isDark ? .dark : .light)
                .frame(minWidth: 940, minHeight: 640)
        }
        .windowStyle(.titleBar)

        MenuBarExtra("BE7000 Cafe", systemImage: "wifi.router.fill") {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(client.model) • \(client.activeRoute)")
                    .font(.headline)
                Text("CPU: \(client.cpuLoad) • RAM: \(Int(client.ramPercent * 100))% • Uptime: \(client.uptime)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Divider()
                Button(client.isAnyWifiOnline ? "Tắt tất cả Wi-Fi (Offline)" : "Bật tất cả Wi-Fi (Online)") {
                    Task { await client.setAllWifi(enabled: !client.isAnyWifiOnline) }
                }
                Button("Kích hoạt v3.0 Max Silicon") {
                    Task { await client.runAction(object: "be7000.hwmax", method: "boost_all", okMessage: "Đã kích hoạt v3.0 Max Silicon!") }
                }
                Button("Mở Port WAN HTTPS :8443") {
                    Task { await client.runAction(object: "be7000.remote", method: "open_ports", params: ["https_port": "8443", "open_ssh": 0, "ssh_port": "2222", "open_wg": 1, "wg_port": "51820"], okMessage: "Đã mở Port WAN 8443 + 51820!") }
                }
                Button("Mở Web Vercel") {
                    if let url = URL(string: "https://be7000-cafe-web.vercel.app") {
                        NSWorkspace.shared.open(url)
                    }
                }
                Divider()
                Button("Mở cửa sổ BE7000 Cafe") {
                    NSApp.activate(ignoringOtherApps: true)
                }
                Button("Thoát BE7000 Cafe") {
                    NSApp.terminate(nil)
                }
            }
            .padding(10)
        }
    }
}

struct MacRootView: View {
    @EnvironmentObject var client: MacOpenWrtClient
    @Binding var isDark: Bool
    @Binding var isTet: Bool
    @AppStorage("mac_auto_quick_setup") private var autoQuickSetupOnWifi: Bool = true
    @State private var selectedTab: MacTab = .dashboard

    // Quick Setup states
    @State private var qsWanProto = "dhcp"
    @State private var qsPppoeUser = ""
    @State private var qsPppoePass = ""
    @State private var qsBandMode = "merged"
    @State private var qsSsid = "BE7000_Cafe"
    @State private var qsWifiPass = ""
    @State private var qsEnableIPTV = false
    @State private var qsEnableV3Max = true

    // Form states
    @State private var newUser = ""
    @State private var newPass = ""
    @State private var downMbps = 50
    @State private var upMbps = 30
    @State private var maxDev = 3

    @State private var portalShop = "BE7000 Cafe & Tea"
    @State private var portalVideo = ""
    @State private var portalSec = 5

    @State private var abTikTok = true
    @State private var abFacebook = true
    @State private var abQuic = true
    @State private var customDomain = ""
    @State private var iptvIsp = "viettel"

    @State private var httpsPort = "8443"
    @State private var openSSH = false
    @State private var sshPort = "2222"
    @State private var openWG = true
    @State private var wgPort = "51820"

    @State private var chatText = ""

    private var bgCanvas: Color { isDark ? Color(red: 0.09, green: 0.06, blue: 0.05) : Color(red: 0.98, green: 0.96, blue: 0.93) }
    private var cardBg: Color { isDark ? Color(red: 0.15, green: 0.10, blue: 0.09) : Color.white }
    private var latte: Color { Color(red: 0.55, green: 0.40, blue: 0.33) }
    private var crema: Color { Color(red: 0.83, green: 0.64, blue: 0.45) }
    private var heroGrad: LinearGradient {
        LinearGradient(colors: [Color(red: 0.23, green: 0.13, blue: 0.11), Color(red: 0.42, green: 0.27, blue: 0.22), Color(red: 0.72, green: 0.54, blue: 0.38)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            NavigationSplitView {
                List(MacTab.allCases, selection: $selectedTab) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.vertical, 4)
                        .tag(tab)
                }
                .navigationSplitViewColumnWidth(min: 205, ideal: 220)
                .safeAreaInset(edge: .bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Divider()
                        Toggle("Tự Setup khi vào Wi-Fi", isOn: $autoQuickSetupOnWifi)
                            .toggleStyle(.switch).controlSize(.mini)
                        HStack {
                            Toggle("Tết", isOn: $isTet).toggleStyle(.switch).controlSize(.mini)
                            Spacer()
                            Toggle("Espresso", isOn: $isDark).toggleStyle(.switch).controlSize(.mini)
                        }
                        Text(client.isOnWifi ? "Wi-Fi • \(client.detectedGatewayIP ?? client.host)" : client.activeRoute)
                            .font(.caption2.bold())
                            .foregroundStyle(client.isOnWifi ? .green : .secondary)
                    }
                    .padding(12)
                }
            } detail: {
                ZStack {
                    bgCanvas.ignoresSafeArea()
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if isTet { tetBanner }
                            headerBanner
                            switch selectedTab {
                            case .quickSetup: quickSetupPane
                            case .dashboard: dashboardPane
                            case .wifi: wifiPane
                            case .hardware: hardwarePane
                            case .adblock: adblockPane
                            case .remote: remotePane
                            case .agent: agentPane
                            }
                        }
                        .padding(22)
                    }
                }
            }

            if let toast = client.toastText {
                Text(toast)
                    .font(.subheadline.bold())
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color(red: 0.20, green: 0.12, blue: 0.10).opacity(0.95))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .shadow(radius: 10)
                    .padding(.bottom, 18)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: client.toastText)
        .onAppear {
            if autoQuickSetupOnWifi && client.isOnWifi {
                selectedTab = .quickSetup
            }
        }
        .onChange(of: client.wifiConnectedTick) { _ in
            if autoQuickSetupOnWifi {
                withAnimation { selectedTab = .quickSetup }
                client.showToast("Đã nhận diện Wi-Fi (\(client.detectedGatewayIP ?? client.host)) — Chuyển đến Setup Nhanh!")
            }
        }
    }

    private var tetBanner: some View {
        HStack {
            Text("🌸")
            Spacer()
            Text("Chúc Mừng Năm Mới • Xiaomi BE7000 Cafe Sữa macOS Edition")
                .font(.subheadline.bold())
                .foregroundStyle(Color(red: 1.0, green: 0.97, blue: 0.88))
            Spacer()
            Text("🌼")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(LinearGradient(colors: [Color(red: 0.55, green: 0.11, blue: 0.11), Color(red: 0.78, green: 0.16, blue: 0.16)], startPoint: .leading, endPoint: .trailing))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.yellow.opacity(0.7), lineWidth: 1.2))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var headerBanner: some View {
        HStack(spacing: 16) {
            Group {
                if let appIcon = NSApp.applicationIconImage {
                    Image(nsImage: appIcon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 58, height: 58)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.yellow.opacity(0.65), lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
                } else {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.16)).frame(width: 54, height: 54)
                        Image(systemName: "wifi.router.fill").font(.title).foregroundStyle(Color(red: 1.0, green: 0.95, blue: 0.90))
                    }
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("\(client.model) • Cafe Sữa Tết v4.0")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("\(client.firmware) • IPQ9554 4×A73 • 4×2.5G • Wi-Fi 7 MLO • 1GB DDR4")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.88))
            }
            Spacer()
            Button("⚡ Setup Nhanh") { withAnimation { selectedTab = .quickSetup } }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.85, green: 0.62, blue: 0.16))
            Button("Làm mới") { Task { await client.refreshAll() } }
                .buttonStyle(.borderedProminent)
                .tint(crema)
        }
        .padding(20)
        .background(heroGrad)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.yellow.opacity(0.35), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
    }

    // MARK: - 0. Quick Setup (Auto-Open on Wi-Fi Connect)
    private var quickSetupPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let banner = client.autoSetupBanner {
                HStack(spacing: 12) {
                    Image(systemName: "wifi.circle.fill").font(.title2).foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tự động nhận diện kết nối Wi-Fi thành công").font(.subheadline.bold()).foregroundStyle(.green)
                        Text(banner).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Quét lại Wi-Fi") { client.rescanWifiNow() }.buttonStyle(.bordered)
                }
                .padding(14)
                .background(Color.green.opacity(0.10))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.green.opacity(0.35), lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            cardBox(title: "1. Kết nối Internet (WAN) & Truyền hình IPTV") {
                HStack(spacing: 12) {
                    Picker("Chế độ WAN", selection: $qsWanProto) {
                        Text("DHCP tự động (Từ Modem nhà mạng)").tag("dhcp")
                        Text("PPPoE (Quay số trực tiếp)").tag("pppoe")
                    }.frame(width: 320)
                    Toggle("Bật IPTV (Viettel/VNPT/FPT)", isOn: $qsEnableIPTV)
                }
                if qsWanProto == "pppoe" {
                    HStack(spacing: 10) {
                        TextField("Tài khoản PPPoE", text: $qsPppoeUser).textFieldStyle(.roundedBorder)
                        SecureField("Mật khẩu PPPoE", text: $qsPppoePass).textFieldStyle(.roundedBorder)
                    }
                }
            }

            cardBox(title: "2. Cấu hình Wi-Fi 7 (Tự tương thích 2.4G đời cũ)") {
                HStack(spacing: 12) {
                    Picker("Chế độ sóng", selection: $qsBandMode) {
                        Text("Gộp sóng 2.4G + 5G (Tự tương thích thiết bị cũ)").tag("merged")
                        Text("Tách độc lập 2.4G & 5G").tag("split")
                    }.frame(width: 360)
                    Toggle("Kích hoạt luôn v3.0 Max Silicon", isOn: $qsEnableV3Max)
                }
                HStack(spacing: 10) {
                    TextField("Tên Wi-Fi (SSID)", text: $qsSsid).textFieldStyle(.roundedBorder)
                    SecureField("Mật khẩu Wi-Fi (tối thiểu 8 ký tự)", text: $qsWifiPass).textFieldStyle(.roundedBorder)
                }
            }

            HStack(spacing: 12) {
                Button("⚡ Áp dụng Setup Nhanh cho Xiaomi BE7000") {
                    Task {
                        await client.runAction(object: "be7000.bandmode", method: "apply", params: [
                            "mode": qsBandMode, "en_2g": 1, "en_5g": 1,
                            "ssid_2g": qsSsid, "ssid_5g": qsBandMode == "merged" ? qsSsid : "\(qsSsid)_5G",
                            "key": qsWifiPass
                        ], okMessage: "Đã áp dụng Setup Nhanh Wi-Fi (\(qsSsid))!")
                        if qsEnableV3Max {
                            await client.runAction(object: "be7000.hwmax", method: "boost_all", okMessage: "Hoàn tất Setup Nhanh + v3.0 Max Silicon!")
                        }
                    }
                }
                .buttonStyle(.borderedProminent).tint(latte)

                Button("Vào Bảng điều khiển Tổng quan") {
                    withAnimation { selectedTab = .dashboard }
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: - 1. Dashboard & Connection
    private var dashboardPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                metricBox("Uptime", client.uptime, "Ổn định 24/7")
                metricBox("CPU Load", client.cpuLoad, "IPQ9554 • 4 Core")
                metricBox("RAM 1GB", "\(Int(client.ramPercent * 100))%", "DDR4 + ZRAM LZ4")
                metricBox("Thiết bị", "\(client.devices.count)", "WAN: \(client.wanIP)")
            }

            cardBox(title: "Kết nối Router Xiaomi BE7000 (LAN & Từ xa)") {
                HStack(spacing: 12) {
                    TextField("IP LAN (192.168.1.1)", text: $client.host).textFieldStyle(.roundedBorder)
                    TextField("Remote HTTPS (https://...:8443)", text: $client.remoteHost).textFieldStyle(.roundedBorder)
                }
                HStack(spacing: 12) {
                    TextField("User (root)", text: $client.username).textFieldStyle(.roundedBorder)
                    SecureField("Mật khẩu Router", text: $client.password).textFieldStyle(.roundedBorder)
                    Button("Kết nối Router thật") { Task { await client.connectLive() } }
                        .buttonStyle(.borderedProminent).tint(latte)
                    Button("Chế độ Demo") {
                        client.demoMode = true
                        client.activeRoute = "Demo Mode"
                        client.showToast("Đang dùng chế độ Demo!")
                    }
                    .buttonStyle(.bordered)
                }
            }

            cardBox(title: "Thiết bị đang kết nối & Điều khiển nhanh") {
                HStack(spacing: 10) {
                    Button("Restart Mạng") { Task { await client.runAction(object: "rc", method: "init", params: ["name": "network", "action": "restart"], okMessage: "Đã khởi động lại Mạng") } }
                    Button("Restart DNS") { Task { await client.runAction(object: "rc", method: "init", params: ["name": "dnsmasq", "action": "restart"], okMessage: "Đã khởi động lại DNS") } }
                    Button("Mở Full LuCI") {
                        if let u = URL(string: "http://\(client.host)/cgi-bin/luci") { NSWorkspace.shared.open(u) }
                    }
                    Button("Mở Web Vercel") {
                        if let u = URL(string: "https://be7000-cafe-web.vercel.app") { NSWorkspace.shared.open(u) }
                    }
                    Spacer()
                    Button("Reboot Router", role: .destructive) {
                        Task { await client.runAction(object: "system", method: "reboot", okMessage: "Router đang khởi động lại...") }
                    }
                }
                .buttonStyle(.bordered)

                Divider().padding(.vertical, 6)

                ForEach(client.devices) { d in
                    HStack {
                        Image(systemName: "desktopcomputer").foregroundStyle(latte)
                        VStack(alignment: .leading) {
                            Text(d.name).font(.subheadline.bold())
                            Text("\(d.ip) • \(d.mac)").font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("Active").font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 3).background(Color.green.opacity(0.16)).foregroundStyle(.green).clipShape(Capsule())
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // MARK: - 2. Wi-Fi 7 & Smart User Bandwidth QoS
    private var wifiPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            cardBox(title: "Điều khiển Wi-Fi Online / Offline & Gộp / Tách sóng") {
                HStack(spacing: 10) {
                    Button("Bật tất cả (Online)") { Task { await client.setAllWifi(enabled: true) } }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Tắt tất cả (Offline)") { Task { await client.setAllWifi(enabled: false) } }.buttonStyle(.bordered)
                    Button("Gộp sóng 2.4G+5G (Tương thích cũ)") {
                        Task { await client.runAction(object: "be7000.bandmode", method: "apply", params: ["mode": "merged", "en_2g": 1, "en_5g": 1], okMessage: "Đã gộp sóng 2.4G+5G (tương thích 2.4G đời cũ)") }
                    }.buttonStyle(.bordered)
                    Button("Tách độc lập 2.4G & 5G") {
                        Task { await client.runAction(object: "be7000.bandmode", method: "apply", params: ["mode": "split", "en_2g": 1, "en_5g": 1], okMessage: "Đã tách độc lập 2.4G & 5G") }
                    }.buttonStyle(.bordered)
                }
                Divider().padding(.vertical, 4)
                ForEach(client.wifiNetworks) { net in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(net.ssid).font(.subheadline.bold())
                            Text(net.band).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(net.enabled ? "ONLINE" : "OFFLINE")
                            .font(.caption.bold())
                            .foregroundStyle(net.enabled ? .green : .secondary)
                        Button(net.enabled ? "Tắt Offline" : "Bật Online") {
                            Task { await client.toggleWifi(net) }
                        }.buttonStyle(.bordered)
                    }
                    .padding(.vertical, 3)
                }
            }

            cardBox(title: "Đăng nhập Wi-Fi bằng User/Mật khẩu & Giới hạn Băng thông (802.1X + tc QoS)") {
                HStack(spacing: 10) {
                    TextField("Tên User (vd: phong_101)", text: $newUser).textFieldStyle(.roundedBorder)
                    SecureField("Mật khẩu", text: $newPass).textFieldStyle(.roundedBorder)
                    Stepper("↓\(downMbps)M", value: $downMbps, in: 0...1000, step: 10)
                    Stepper("↑\(upMbps)M", value: $upMbps, in: 0...500, step: 10)
                    Stepper("Max \(maxDev) máy", value: $maxDev, in: 1...20)
                }
                HStack(spacing: 10) {
                    Button("Lưu User & Băng thông") {
                        Task {
                            await client.saveWifiUser(username: newUser, password: newPass, downMbps: downMbps, upMbps: upMbps, maxDevices: maxDev)
                            newUser = ""; newPass = ""
                        }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Khách 15/10M") { downMbps = 15; upMbps = 10; maxDev = 2 }.buttonStyle(.bordered)
                    Button("Chuẩn 50/30M") { downMbps = 50; upMbps = 30; maxDev = 3 }.buttonStyle(.bordered)
                    Button("VIP 200/100M") { downMbps = 200; upMbps = 100; maxDev = 5 }.buttonStyle(.bordered)
                    Button("Max 2.5G") { downMbps = 0; upMbps = 0; maxDev = 10 }.buttonStyle(.bordered)
                }
                Divider().padding(.vertical, 4)
                ForEach(client.wifiUsers) { u in
                    HStack {
                        VStack(alignment: .leading) {
                            HStack {
                                Text(u.username).font(.subheadline.bold())
                                Text(u.speedLabel).font(.caption2.bold()).padding(.horizontal, 8).padding(.vertical, 2).background(Color.green.opacity(0.16)).foregroundStyle(.green).clipShape(Capsule())
                            }
                            Text("\(u.note) • Max \(u.maxDevices) thiết bị").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Xóa", role: .destructive) { Task { await client.deleteWifiUser(u.username) } }.buttonStyle(.bordered)
                    }
                    .padding(.vertical, 3)
                }
            }

            cardBox(title: "Trang Chào Wi-Fi Quán Cafe (Banner & Video Captive Portal)") {
                HStack(spacing: 10) {
                    TextField("Tên quán Cafe", text: $portalShop).textFieldStyle(.roundedBorder)
                    TextField("Link Video MP4 (để trống = Video Cafe Sữa)", text: $portalVideo).textFieldStyle(.roundedBorder)
                    Stepper("Xem \(portalSec)s", value: $portalSec, in: 0...30)
                }
                HStack(spacing: 10) {
                    Button("Bật Trang Chào Quán Cafe") {
                        Task {
                            await client.runAction(object: "be7000.portal", method: "apply", params: [
                                "enabled": 1, "shop_name": portalShop, "banner_title": "Chào mừng đến với \(portalShop)",
                                "banner_subtitle": "Wi-Fi 7 Miễn phí tốc độ cao • Chúc Quý khách ngon miệng!",
                                "video_url": portalVideo, "banner_image_url": "", "countdown_sec": portalSec,
                                "require_login": 0, "free_down_mbps": 20, "free_up_mbps": 10,
                                "redirect_url": "https://be7000-cafe-web.vercel.app"
                            ], okMessage: "Đã bật Trang Chào Wi-Fi Quán Cafe (\(portalShop))!")
                        }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Xem trước Banner & Video") {
                        if let u = URL(string: "https://be7000-cafe-web.vercel.app/portal") {
                            NSWorkspace.shared.open(u)
                        }
                    }.buttonStyle(.bordered)
                    Button("Tắt Trang Chào") {
                        Task { await client.runAction(object: "be7000.portal", method: "apply", params: ["enabled": 0], okMessage: "Đã tắt Trang Chào Wi-Fi") }
                    }.buttonStyle(.bordered)
                }
            }

            cardBox(title: "Universal Mesh Đa Hãng & NFC Wi-Fi Tap") {
                HStack(spacing: 10) {
                    Button("Mesh Có Dây Đa Hãng (802.11k/v/r)") {
                        Task { await client.runAction(object: "be7000.mesh", method: "apply", params: ["mode": "universal_roaming", "mesh_id": "BE7000_Universal_Mesh"], okMessage: "Đã bật Mesh Có Dây Đa Hãng (802.11k/v/r)") }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Mesh 802.11s (OpenWrt)") {
                        Task { await client.runAction(object: "be7000.mesh", method: "apply", params: ["mode": "mesh_80211s", "mesh_id": "BE7000_Universal_Mesh"], okMessage: "Đã bật Mesh 802.11s + BATMAN") }
                    }.buttonStyle(.bordered)
                    Button("Kiểm tra NFC Wi-Fi") {
                        Task { await client.runAction(object: "be7000.nfc", method: "status", okMessage: "NFC Wi-Fi Tap đã sẵn sàng trên BE7000!") }
                    }.buttonStyle(.bordered)
                }
            }
        }
    }

    // MARK: - 3. Hardware Max v3.0 & TurboNet
    private var hardwarePane: some View {
        VStack(alignment: .leading, spacing: 16) {
            cardBox(title: "BE7000 Next-Gen Max Silicon v3.0 (Qualcomm IPQ9554 • 4×2.5G • Wi-Fi 7 • USB 3.0)") {
                Button("⚡ Kích hoạt Toàn bộ v3.0 Max Silicon (1 Chạm)") {
                    Task { await client.runAction(object: "be7000.hwmax", method: "boost_all", okMessage: "Đã kích hoạt Toàn bộ v3.0 Max Silicon!") }
                }
                .buttonStyle(.borderedProminent).tint(latte)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    hwBtn("PPE 10G + BBR", "131K Conntrack (1GB DDR4)") {
                        await client.runAction(object: "be7000.hwmax", method: "nextgen_net", okMessage: "Đã bật PPE 10G + BBR + 131K Conntrack")
                    }
                    hwBtn("DNS DoQ / DoH3", "Cloudflare + Google + DNSSEC") {
                        await client.runAction(object: "be7000.hwmax", method: "encrypted_dns", okMessage: "Đã bật DNS Mã hóa DoQ/DoH3 + DNSSEC")
                    }
                    hwBtn("WireGuard 2.5G", "+ Tailscale Exit Node") {
                        await client.runAction(object: "be7000.hwmax", method: "vpn_turbo", okMessage: "Đã bật WireGuard 2.5G + Tailscale Exit Node")
                    }
                    hwBtn("ZRAM LZ4 1.5GB", "+ USB 3.0 Docker Root") {
                        await client.runAction(object: "be7000.hwmax", method: "zram_docker", okMessage: "Đã bật ZRAM LZ4 + USB 3.0 Docker")
                    }
                    hwBtn("Dual-WAN 5Gbps", "Cộng gộp 2×2.5G + Failover") {
                        await client.runAction(object: "be7000.hwmax", method: "ports_mode", params: ["mode": "dual_wan"], okMessage: "Đã bật Dual-WAN 5Gbps")
                    }
                    hwBtn("LACP 5Gbps NAS", "Gộp 2 cổng LAN 802.3ad") {
                        await client.runAction(object: "be7000.hwmax", method: "ports_mode", params: ["mode": "lacp_5g"], okMessage: "Đã bật LACP 5Gbps NAS")
                    }
                    hwBtn("Cổng Game 2.5G", "LAN1 Priority DSCP CS4") {
                        await client.runAction(object: "be7000.hwmax", method: "ports_mode", params: ["mode": "gaming_port"], okMessage: "Đã bật Cổng Game 2.5G DSCP CS4")
                    }
                    hwBtn("Full Wi-Fi 7 MLO", "4096-QAM • 160MHz • TWT") {
                        await client.runAction(object: "be7000.hwmax", method: "wifi7_pro", params: ["mlo": 1, "twt": 1, "bw160": 1], okMessage: "Đã mở khóa Full Wi-Fi 7 MLO + 160MHz")
                    }
                    hwBtn("USB 3.0 NAS", "Samba4 + Time Machine + DLNA") {
                        await client.runAction(object: "be7000.hwmax", method: "usb_nas", params: ["samba": 1, "timemachine": 1, "dlna": 1, "aria2": 1], okMessage: "Đã bật USB 3.0 NAS + Apple Time Machine")
                    }
                }
            }
        }
    }

    // MARK: - 4. AdBlock TikTok/Facebook & IPTV
    private var adblockPane: some View {
        VStack(alignment: .leading, spacing: 16) {
            cardBox(title: "Bộ Lọc & Chặn Quảng Cáo Cao Cấp (TikTok • Facebook • Smart TV • App)") {
                HStack(spacing: 18) {
                    Toggle("Chặn Ads TikTok & Pangle", isOn: $abTikTok)
                    Toggle("Chặn Ads Facebook / Meta", isOn: $abFacebook)
                    Toggle("Chặn QUIC (UDP 443)", isOn: $abQuic)
                }
                HStack(spacing: 10) {
                    Button("Chặn Tối đa (Ultimate)") {
                        Task {
                            await client.runAction(object: "be7000.adblock", method: "apply", params: [
                                "profile": "ultimate", "force_dns": 1, "block_dot": 1,
                                "tiktok_ads": abTikTok ? 1 : 0, "facebook_ads": abFacebook ? 1 : 0, "block_quic": abQuic ? 1 : 0
                            ], okMessage: "Đã bật Chặn Quảng Cáo Tối đa (TikTok + Facebook + QUIC)")
                        }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Cân bằng") {
                        Task { await client.runAction(object: "be7000.adblock", method: "apply", params: ["profile": "standard", "force_dns": 1, "block_dot": 0, "tiktok_ads": abTikTok ? 1 : 0, "facebook_ads": abFacebook ? 1 : 0, "block_quic": abQuic ? 1 : 0], okMessage: "Đã bật Chặn quảng cáo Cân bằng") }
                    }.buttonStyle(.bordered)
                    Button("Tạm tắt") {
                        Task { await client.runAction(object: "be7000.adblock", method: "apply", params: ["profile": "off", "force_dns": 0, "block_dot": 0, "tiktok_ads": 0, "facebook_ads": 0, "block_quic": 0], okMessage: "Đã tạm tắt Chặn quảng cáo") }
                    }.buttonStyle(.bordered)
                }
                HStack(spacing: 10) {
                    TextField("Tên miền tùy chỉnh (vd: ads.tiktok.com)", text: $customDomain).textFieldStyle(.roundedBorder)
                    Button("Chặn") {
                        let d = customDomain; customDomain = ""
                        Task { await client.runAction(object: "be7000.adblock", method: "add_rule", params: ["domain": d, "action": "block"], okMessage: "Đã chặn tên miền \(d)") }
                    }.buttonStyle(.borderedProminent).tint(.red)
                    Button("Whitelist") {
                        let d = customDomain; customDomain = ""
                        Task { await client.runAction(object: "be7000.adblock", method: "add_rule", params: ["domain": d, "action": "allow"], okMessage: "Đã cho phép \(d)") }
                    }.buttonStyle(.bordered)
                }
            }

            cardBox(title: "Truyền hình IPTV (Viettel / VNPT / FPT + UDPXY :4022)") {
                HStack(spacing: 12) {
                    Picker("Nhà mạng", selection: $iptvIsp) {
                        Text("Viettel TV (VLAN 2501)").tag("viettel")
                        Text("VNPT MyTV (VLAN 12)").tag("vnpt")
                        Text("FPT IPTV").tag("fpt")
                    }.frame(width: 240)
                    Button("Bật IPTV + UDPXY") {
                        let vlan = iptvIsp == "vnpt" ? "12" : (iptvIsp == "fpt" ? "0" : "2501")
                        Task { await client.runAction(object: "be7000.iptv", method: "apply", params: ["enabled": 1, "isp": iptvIsp, "vlan_id": vlan, "udpxy_port": "4022", "igmp_snooping": 1], okMessage: "Đã bật IPTV (\(iptvIsp.uppercased())) + UDPXY :4022") }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Tắt IPTV") {
                        Task { await client.runAction(object: "be7000.iptv", method: "apply", params: ["enabled": 0, "isp": iptvIsp, "vlan_id": "0", "udpxy_port": "4022", "igmp_snooping": 0], okMessage: "Đã tắt IPTV") }
                    }.buttonStyle(.bordered)
                }
            }
        }
    }

    // MARK: - 5. WAN Port Opening & OTA
    private var remotePane: some View {
        VStack(alignment: .leading, spacing: 16) {
            cardBox(title: "Mở Port WAN Truy Cập Router Từ Xa (HTTPS 8443 • SSH 2222 • WireGuard 51820)") {
                HStack(spacing: 12) {
                    TextField("HTTPS Port", text: $httpsPort).textFieldStyle(.roundedBorder)
                    TextField("SSH Port", text: $sshPort).textFieldStyle(.roundedBorder)
                    TextField("WireGuard UDP", text: $wgPort).textFieldStyle(.roundedBorder)
                }
                HStack(spacing: 18) {
                    Toggle("Mở thêm SSH (:\(sshPort) → 22)", isOn: $openSSH)
                    Toggle("Mở WireGuard VPN (:\(wgPort)/udp)", isOn: $openWG)
                }
                HStack(spacing: 10) {
                    Button("Mở Port WAN ngay (Kèm BanIP)") {
                        Task {
                            await client.runAction(object: "be7000.remote", method: "open_ports", params: [
                                "https_port": httpsPort, "open_ssh": openSSH ? 1 : 0, "ssh_port": sshPort,
                                "open_wg": openWG ? 1 : 0, "wg_port": wgPort
                            ], okMessage: "Đã mở Port WAN HTTPS :\(httpsPort) + bảo vệ BanIP!")
                        }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Đóng toàn bộ Port WAN", role: .destructive) {
                        Task { await client.runAction(object: "be7000.remote", method: "close_ports", okMessage: "Đã đóng toàn bộ Port WAN (Chỉ LAN)") }
                    }.buttonStyle(.bordered)
                }
            }

            cardBox(title: "Cập nhật OTA Tức Thì & Firmware OpenWrt (bxp911/openwrt-xiaomi-be7000)") {
                HStack(spacing: 10) {
                    Button("Cập nhật Nóng 2 giây (Không Reboot)") {
                        Task { await client.runAction(object: "be7000.ota", method: "hotpatch", okMessage: "Đã áp dụng Hot-Patch OTA (Không cần khởi động lại)!") }
                    }.buttonStyle(.borderedProminent).tint(latte)
                    Button("Kiểm tra Firmware OTA") {
                        Task { await client.runAction(object: "be7000.ota", method: "check", okMessage: "Đã kiểm tra GitHub Releases OTA!") }
                    }.buttonStyle(.bordered)
                    Button("Nâng cấp Firmware OTA (Giữ cấu hình)") {
                        Task { await client.runAction(object: "be7000.ota", method: "upgrade", params: ["keep_settings": 1], okMessage: "Router đang tự tải SHA-256 & nâng cấp OTA...") }
                    }.buttonStyle(.bordered)
                }
            }
        }
    }

    // MARK: - 6. AI Agent
    private var agentPane: some View {
        cardBox(title: "BE7000 Cafe AI Agent (24/7 Watchdog)") {
            HStack(spacing: 8) {
                Button("Chẩn đoán mạng") { Task { await client.sendAgentCommand("Chẩn đoán mạng") } }
                Button("Tự sửa lỗi") { Task { await client.sendAgentCommand("Tự sửa lỗi") } }
                Button("Kích hoạt tối đa v3.0") { Task { await client.sendAgentCommand("Kích hoạt tối đa v3.0") } }
                Button("Chống lag game") { Task { await client.sendAgentCommand("Chống lag game") } }
                Button("Mở port từ xa") { Task { await client.sendAgentCommand("Mở port từ xa") } }
            }.buttonStyle(.bordered)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                ForEach(client.messages) { msg in
                    HStack {
                        if msg.isUser { Spacer() }
                        Text(msg.text)
                            .font(.subheadline)
                            .padding(12)
                            .background(msg.isUser ? latte : Color.secondary.opacity(0.12))
                            .foregroundStyle(msg.isUser ? .white : .primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        if !msg.isUser { Spacer() }
                    }
                }
            }
            .padding(.vertical, 6)

            HStack {
                TextField("Nhập lệnh cho BE7000 Agent...", text: $chatText)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        let t = chatText; chatText = ""
                        Task { await client.sendAgentCommand(t) }
                    }
                Button("Gửi") {
                    let t = chatText; chatText = ""
                    Task { await client.sendAgentCommand(t) }
                }.buttonStyle(.borderedProminent).tint(latte)
            }
        }
    }

    private func metricBox(_ title: String, _ val: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.caption2.bold()).foregroundStyle(.secondary)
            Text(val).font(.title2.bold())
            Text(sub).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(cardBg)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.secondary.opacity(0.18), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func cardBox<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(cardBg)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.secondary.opacity(0.18), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func hwBtn(_ title: String, _ sub: String, action: @escaping () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.bold()).foregroundStyle(.primary)
                Text(sub).font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.secondary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
