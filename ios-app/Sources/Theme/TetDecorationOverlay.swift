import SwiftUI

/// Custom 5-petal blossom shape used for both Hoa Đào (pink) and Hoa Mai (gold).
struct BlossomFlowerView: View {
    let isDao: Bool // true = Hoa Đào (Pink), false = Hoa Mai (Yellow Gold)
    let size: CGFloat

    private var petalColor: Color {
        isDao ? Color(hex: 0xF48FB1) : Color(hex: 0xFFD54F)
    }

    private var innerPetalColor: Color {
        isDao ? Color(hex: 0xEC407A) : Color(hex: 0xFFB300)
    }

    private var stamenColor: Color {
        isDao ? Color(hex: 0xFFF59D) : Color(hex: 0xD84315)
    }

    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [petalColor, innerPetalColor],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.42, height: size * 0.56)
                    .offset(y: -size * 0.24)
                    .rotationEffect(.degrees(Double(i) * 72))
            }
            Circle()
                .fill(stamenColor)
                .frame(width: size * 0.22, height: size * 0.22)
        }
        .frame(width: size, height: size)
        .shadow(color: innerPetalColor.opacity(0.28), radius: 2, y: 1)
    }
}

/// Decorative corner blossom branch (Hoa Đào on left, Hoa Mai on right) + gentle falling petals.
struct TetDecorationOverlay: View {
    @State private var animateFall = false

    private struct PetalSpec: Identifiable {
        let id: Int
        let xFraction: CGFloat
        let size: CGFloat
        let isDao: Bool
        let duration: Double
        let delay: Double
        let drift: CGFloat
    }

    private let petals: [PetalSpec] = [
        PetalSpec(id: 0, xFraction: 0.08, size: 14, isDao: true,  duration: 9.5,  delay: 0.0, drift: 22),
        PetalSpec(id: 1, xFraction: 0.22, size: 12, isDao: false, duration: 11.0, delay: 1.4, drift: -18),
        PetalSpec(id: 2, xFraction: 0.38, size: 15, isDao: true,  duration: 10.2, delay: 2.8, drift: 26),
        PetalSpec(id: 3, xFraction: 0.55, size: 13, isDao: false, duration: 12.0, delay: 0.8, drift: -24),
        PetalSpec(id: 4, xFraction: 0.72, size: 15, isDao: true,  duration: 9.8,  delay: 3.5, drift: 16),
        PetalSpec(id: 5, xFraction: 0.88, size: 14, isDao: false, duration: 10.6, delay: 1.9, drift: -20),
        PetalSpec(id: 6, xFraction: 0.15, size: 11, isDao: false, duration: 13.0, delay: 4.2, drift: 14),
        PetalSpec(id: 7, xFraction: 0.80, size: 12, isDao: true,  duration: 11.4, delay: 5.0, drift: -16)
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Falling Hoa Đào & Hoa Mai blossoms
                ForEach(petals) { p in
                    BlossomFlowerView(isDao: p.isDao, size: p.size)
                        .opacity(0.75)
                        .position(
                            x: geo.size.width * p.xFraction + (animateFall ? p.drift : -p.drift),
                            y: animateFall ? geo.size.height + 30 : -30
                        )
                        .rotationEffect(.degrees(animateFall ? 320 : 0))
                        .animation(
                            .linear(duration: p.duration)
                                .delay(p.delay)
                                .repeatForever(autoreverses: false),
                            value: animateFall
                        )
                }

                // Top-left Hoa Đào sprig + Top-right Hoa Mai sprig
                VStack {
                    HStack(alignment: .top) {
                        HStack(spacing: -6) {
                            BlossomFlowerView(isDao: true, size: 22)
                            BlossomFlowerView(isDao: true, size: 15).offset(y: 10)
                            BlossomFlowerView(isDao: true, size: 18).offset(y: -2)
                        }
                        .padding(.leading, 8)
                        .padding(.top, 4)

                        Spacer()

                        HStack(spacing: -6) {
                            BlossomFlowerView(isDao: false, size: 18).offset(y: -2)
                            BlossomFlowerView(isDao: false, size: 15).offset(y: 10)
                            BlossomFlowerView(isDao: false, size: 22)
                        }
                        .padding(.trailing, 8)
                        .padding(.top, 4)
                    }
                    Spacer()
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            animateFall = true
        }
    }
}

/// Festive Tết Greeting Banner in Cafe Sữa + Red-Gold accents.
struct TetGreetingBanner: View {
    let vi: Bool

    var body: some View {
        HStack(spacing: 10) {
            BlossomFlowerView(isDao: true, size: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(vi ? "Chúc Mừng Năm Mới • Xuân An Khang" : "Happy Lunar New Year • Tết Edition")
                    .font(.caption.bold())
                    .foregroundStyle(Color(hex: 0xFFF8E1))
                Text(vi ? "Hoa Đào & Hoa Mai • Xiaomi BE7000 Cafe Sữa" : "Peach & Apricot Blossoms • Xiaomi BE7000")
                    .font(.caption2)
                    .foregroundStyle(Color(hex: 0xFFE0B2))
            }
            Spacer()
            BlossomFlowerView(isDao: false, size: 22)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x8E2424), Color(hex: 0xB71C1C), Color(hex: 0xC62828)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(hex: 0xFFD54F).opacity(0.75), lineWidth: 1.2)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color(hex: 0x8E2424).opacity(0.25), radius: 8, y: 4)
    }
}
