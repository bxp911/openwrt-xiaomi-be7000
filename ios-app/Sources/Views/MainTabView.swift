import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var l10n: LocalizationManager
    @EnvironmentObject var ota: OTAUpdateManager
    @Binding var isDarkMode: Bool

    var body: some View {
        TabView {
            DashboardView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label(l10n.t("Tổng quan", "Dashboard"), systemImage: "cup.and.saucer.fill")
                }

            WifiView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label("Wi-Fi 7", systemImage: "wifi")
                }

            DevicesView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label(l10n.t("Bảo mật", "Security"), systemImage: "shield.checkered")
                }

            AgentView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label("AI Agent", systemImage: "sparkles")
                }

            SettingsView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label(l10n.t("Port & OTA", "Port & OTA"), systemImage: "slider.horizontal.3")
                }
                .badge(ota.hasAnyUpdate ? "OTA" : nil)
        }
        .tint(CafeTheme.latte)
    }
}
