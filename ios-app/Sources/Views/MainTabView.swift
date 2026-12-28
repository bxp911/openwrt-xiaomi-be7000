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
                    Label("Wi-Fi", systemImage: "wifi")
                }

            DevicesView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label(l10n.t("Thiết bị", "Devices"), systemImage: "laptopcomputer.and.iphone")
                }

            AgentView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label("Agent", systemImage: "sparkles")
                }

            SettingsView(isDarkMode: $isDarkMode)
                .tabItem {
                    Label(l10n.t("Cài đặt", "Settings"), systemImage: "slider.horizontal.3")
                }
                .badge(ota.hasAnyUpdate ? "OTA" : nil)
        }
        .tint(CafeTheme.latte)
    }
}
