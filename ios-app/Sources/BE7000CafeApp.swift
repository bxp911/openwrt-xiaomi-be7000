import SwiftUI

@main
struct BE7000CafeApp: App {
    @StateObject private var client = OpenWrtClient()
    @StateObject private var l10n = LocalizationManager()
    @StateObject private var networkMonitor = NetworkMonitor()
    @StateObject private var otaManager = OTAUpdateManager()
    @AppStorage("cafe_dark_mode") private var isDarkMode: Bool = false
    @AppStorage("tet_mode_enabled") private var isTetMode: Bool = true
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .bottom) {
                Group {
                    if client.isAuthenticated {
                        MainTabView(isDarkMode: $isDarkMode)
                    } else {
                        LoginView(isDarkMode: $isDarkMode)
                    }
                }
                .environmentObject(client)
                .environmentObject(l10n)
                .environmentObject(networkMonitor)
                .environmentObject(otaManager)
                .preferredColorScheme(isDarkMode ? .dark : .light)
                .tint(CafeTheme.latte)
                .task {
                    // Auto-connect immediately on app launch & check both Firmware + App OTA
                    await client.autoConnectIfNeeded(phoneNetwork: networkMonitor.networkType)
                    await otaManager.checkAll(client: client)
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .active {
                        Task {
                            await client.autoConnectIfNeeded(phoneNetwork: networkMonitor.networkType)
                        }
                    }
                }
                .onChange(of: networkMonitor.networkType) { newType in
                    guard newType != .offline else { return }
                    Task {
                        await client.autoConnectIfNeeded(phoneNetwork: newType)
                    }
                }

                if isTetMode {
                    TetDecorationOverlay()
                }

                if let toast = client.toastMessage {
                    Text(toast)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color(hex: 0xFFF8F0))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(CafeTheme.espresso.opacity(0.92))
                        .clipShape(Capsule())
                        .shadow(radius: 8)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(.spring(response: 0.35), value: client.toastMessage)
                }
            }
        }
    }
}
