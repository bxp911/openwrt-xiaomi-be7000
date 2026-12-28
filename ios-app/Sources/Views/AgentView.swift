import SwiftUI

struct AgentView: View {
    @EnvironmentObject var client: OpenWrtClient
    @EnvironmentObject var l10n: LocalizationManager
    @EnvironmentObject var ota: OTAUpdateManager
    @StateObject private var agent = RouterAgentEngine()
    @Binding var isDarkMode: Bool

    @State private var inputText: String = ""

    private var quickCommands: [(String, String)] {
        [
            (l10n.t("Chẩn đoán mạng", "Diagnose"), l10n.t("Chẩn đoán mạng", "Diagnose network")),
            (l10n.t("Tăng tốc tối đa", "Max Speed"), l10n.t("Tăng tốc tối đa", "Max speed turbo")),
            (l10n.t("Chống lag Game", "Gaming"), l10n.t("Chống lag chơi game", "Gaming low ping")),
            (l10n.t("Tự sửa mạng", "Self-Heal"), l10n.t("Tự sửa lỗi mạng", "Self heal network")),
            (l10n.t("Gộp sóng 2.4G+5G", "Merge Bands"), l10n.t("Gộp sóng 2.4G và 5G", "Merge 2.4G and 5G")),
            (l10n.t("Bật IPTV", "Enable IPTV"), l10n.t("Bật IPTV Viettel", "Enable IPTV")),
            (l10n.t("Kiểm tra OTA", "Check OTA"), l10n.t("Kiểm tra cập nhật OTA", "Check OTA update"))
        ]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CafeTheme.background(isDarkMode).ignoresSafeArea()

                VStack(spacing: 0) {
                    // Top 24/7 Autonomous Router Agent Watchdog Bar
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(CafeTheme.heroGradient)
                                .frame(width: 40, height: 40)
                            Image(systemName: "sparkles")
                                .foregroundStyle(Color(hex: 0xFFF8F0))
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(l10n.t("Router Agent 24/7 (Tự sửa lỗi)", "24/7 Router Watchdog Agent"))
                                .font(.caption.bold())
                                .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                            Text("\(l10n.t("Sức khỏe mạng", "Health")): \(agent.healthScore)/100")
                                .font(.caption2)
                                .foregroundStyle(CafeTheme.onlineGreen)
                        }

                        Spacer()

                        Toggle("", isOn: Binding(
                            get: { client.agentWatchdogEnabled },
                            set: { val in Task { await client.setAgentWatchdog(enabled: val) } }
                        ))
                        .labelsHidden()
                        .tint(CafeTheme.latte)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(CafeTheme.card(isDarkMode))
                    .overlay(Divider(), alignment: .bottom)

                    // Chat Stream
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(agent.messages) { msg in
                                    HStack {
                                        if msg.isUser { Spacer(minLength: 42) }
                                        Text(msg.text)
                                            .font(.subheadline)
                                            .foregroundStyle(msg.isUser ? Color(hex: 0xFFF8F0) : CafeTheme.primaryText(isDarkMode))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 10)
                                            .background(
                                                msg.isUser
                                                    ? AnyShapeStyle(CafeTheme.heroGradient)
                                                    : AnyShapeStyle(CafeTheme.card(isDarkMode))
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .stroke(msg.isUser ? Color.clear : CafeTheme.border(isDarkMode), lineWidth: 1)
                                            )
                                        if !msg.isUser { Spacer(minLength: 42) }
                                    }
                                    .id(msg.id)
                                }

                                if agent.isThinking {
                                    HStack {
                                        ProgressView()
                                            .padding(12)
                                            .background(CafeTheme.card(isDarkMode))
                                            .clipShape(Capsule())
                                        Spacer()
                                    }
                                }
                            }
                            .padding(16)
                        }
                        .onChange(of: agent.messages.count) { _ in
                            if let last = agent.messages.last {
                                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                            }
                        }
                    }

                    // Quick Action Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickCommands, id: \.0) { chip in
                                Button {
                                    Task {
                                        await agent.send(chip.1, client: client, ota: ota, vi: l10n.language == .vi)
                                    }
                                } label: {
                                    Text(chip.0)
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(CafeTheme.card(isDarkMode))
                                        .foregroundStyle(CafeTheme.primaryText(isDarkMode))
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(CafeTheme.crema.opacity(0.6), lineWidth: 1))
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                    }

                    // Input Bar
                    HStack(spacing: 10) {
                        TextField(l10n.t("Ra lệnh cho BE7000 Agent...", "Ask BE7000 Agent..."), text: $inputText)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(CafeTheme.card(isDarkMode))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(CafeTheme.border(isDarkMode), lineWidth: 1))
                            .onSubmit { sendCurrent() }

                        Button {
                            sendCurrent()
                        } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 34))
                                .foregroundStyle(CafeTheme.latte)
                        }
                        .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty || agent.isThinking)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
                }
            }
            .navigationTitle("BE7000 Agent")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func sendCurrent() {
        let text = inputText
        inputText = ""
        Task {
            await agent.send(text, client: client, ota: ota, vi: l10n.language == .vi)
        }
    }
}
