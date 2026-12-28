import SwiftUI

/// Milk Coffee (Cà Phê Sữa) Design System shared across the iOS app.
enum CafeTheme {
    // Core Milk Coffee Palette
    static let espresso   = Color(hex: 0x3E2723) // Deep roasted coffee
    static let roasted    = Color(hex: 0x5D4037) // Rich dark brown
    static let latte      = Color(hex: 0x8D6E63) // Signature milk coffee
    static let crema      = Color(hex: 0xC89B6E) // Warm caramel crema
    static let milkFoam   = Color(hex: 0xE8DDD1) // Soft border / foam
    static let creamBg    = Color(hex: 0xFBF7F2) // Warm creamy background
    static let cardLight  = Color(hex: 0xFFFFFF)

    // Dark Espresso Mode Palette
    static let darkBg     = Color(hex: 0x1E1411)
    static let darkCard   = Color(hex: 0x2B1D19)
    static let darkBorder = Color(hex: 0x4A352E)
    static let darkText   = Color(hex: 0xF7EFE7)
    static let darkSub    = Color(hex: 0xC7B2A3)

    // Semantic accents
    static let onlineGreen = Color(hex: 0x4E8D63)
    static let warnAmber   = Color(hex: 0xC98A3A)
    static let dangerRed   = Color(hex: 0xB84A4A)

    static let heroGradient = LinearGradient(
        colors: [Color(hex: 0x4E342E), Color(hex: 0x795548), Color(hex: 0xB08968)],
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
            .background(CafeTheme.card(isDark))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(CafeTheme.border(isDark), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(isDark ? 0.25 : 0.05), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func cafeCard(isDark: Bool) -> some View {
        modifier(CafeCardModifier(isDark: isDark))
    }
}
