import SwiftUI

/// Milk Coffee (Cà Phê Sữa) Luxury Design System shared across the iOS app.
enum CafeTheme {
    // Core Milk Coffee Palette
    static let espresso   = Color(hex: 0x331E1A) // Deep roasted espresso
    static let roasted    = Color(hex: 0x5A3A31) // Rich roasted bean
    static let latte      = Color(hex: 0x8C6553) // Signature milk coffee
    static let crema      = Color(hex: 0xD4A373) // Warm golden caramel crema
    static let milkFoam   = Color(hex: 0xEADFD3) // Soft foam border
    static let creamBg    = Color(hex: 0xFAF5EE) // Silky warm latte canvas
    static let cardLight  = Color(hex: 0xFFFFFF)

    // Dark Espresso Mode Palette
    static let darkBg     = Color(hex: 0x170F0D)
    static let darkCard   = Color(hex: 0x261A16)
    static let darkBorder = Color(hex: 0x46322B)
    static let darkText   = Color(hex: 0xFAF3EB)
    static let darkSub    = Color(hex: 0xCBB7A9)

    // Semantic accents
    static let onlineGreen = Color(hex: 0x2E8B57)
    static let warnAmber   = Color(hex: 0xD48C2E)
    static let dangerRed   = Color(hex: 0xC44545)

    static let heroGradient = LinearGradient(
        colors: [Color(hex: 0x3A221D), Color(hex: 0x6B4438), Color(hex: 0xB88962)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let progressGradient = LinearGradient(
        colors: [crema, roasted],
        startPoint: .leading,
        endPoint: .trailing
    )

    static func background(_ dark: Bool) -> Color { dark ? darkBg : creamBg }
    static func card(_ dark: Bool) -> Color { dark ? darkCard : cardLight }
    static func border(_ dark: Bool) -> Color { dark ? darkBorder : milkFoam }
    static func primaryText(_ dark: Bool) -> Color { dark ? darkText : espresso }
    static func secondaryText(_ dark: Bool) -> Color { dark ? darkSub : latte }

    static func ambientBackground(_ dark: Bool) -> some View {
        ZStack {
            background(dark)
            RadialGradient(
                colors: [crema.opacity(dark ? 0.16 : 0.22), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 360
            )
            RadialGradient(
                colors: [latte.opacity(dark ? 0.14 : 0.12), .clear],
                center: .bottomLeading,
                startRadius: 30,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

struct CafeCardModifier: ViewModifier {
    let isDark: Bool

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(CafeTheme.card(isDark).opacity(isDark ? 0.92 : 0.96))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.14 : 0.85),
                                CafeTheme.border(isDark)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(
                color: (isDark ? Color.black : CafeTheme.espresso).opacity(isDark ? 0.34 : 0.07),
                radius: 14,
                x: 0,
                y: 6
            )
    }
}

extension View {
    func cafeCard(isDark: Bool) -> some View {
        modifier(CafeCardModifier(isDark: isDark))
    }
}
