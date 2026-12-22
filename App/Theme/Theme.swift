import SwiftUI

enum SkyTheme {
    static let navyDeep = Color(red: 0.043, green: 0.086, blue: 0.188)      // #0B1630
    static let navyMid = Color(red: 0.075, green: 0.169, blue: 0.369)       // #132B5E
    static let navyPanel = Color(red: 0.065, green: 0.125, blue: 0.255)
    static let cyan = Color(red: 0.122, green: 0.839, blue: 1.0)          // #1FD6FF
    static let cyanBright = Color(red: 0.45, green: 0.94, blue: 1.0)
    static let amber = Color(red: 1.0, green: 0.69, blue: 0.125)          // #FFB020
    static let gold = Color(red: 1.0, green: 0.82, blue: 0.30)
    static let threatRed = Color(red: 1.0, green: 0.30, blue: 0.35)       // #FF4D5A
    static let emerald = Color(red: 0.16, green: 0.90, blue: 0.62)
    static let textPrimary = Color.white
    static let textSecondary = Color(red: 0.72, green: 0.82, blue: 0.95)
    static let cardStroke = Color.white.opacity(0.16)
    static let cyanStroke = cyan.opacity(0.45)

    static let backgroundGradient = RadialGradient(
        colors: [
            Color(red: 0.10, green: 0.23, blue: 0.48),
            navyMid,
            navyDeep
        ],
        center: .center,
        startRadius: 20,
        endRadius: 520
    )
}

struct SciFiBackdrop: View {
    var showGrid: Bool = true

    var body: some View {
        ZStack {
            SkyTheme.backgroundGradient
            if showGrid {
                Canvas { context, size in
                    let step: CGFloat = 34
                    var path = Path()
                    var x: CGFloat = 0
                    while x <= size.width {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: size.height))
                        x += step
                    }
                    var y: CGFloat = 0
                    while y <= size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        y += step
                    }
                    context.stroke(path, with: .color(SkyTheme.cyan.opacity(0.065)), lineWidth: 0.75)
                }
                .allowsHitTesting(false)
            }
            // Subtle bottom cyan holo floor glow
            RadialGradient(
                colors: [SkyTheme.cyan.opacity(0.18), Color.clear],
                center: .bottom,
                startRadius: 10,
                endRadius: 340
            )
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14
    var highlight: Color = SkyTheme.cardStroke

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(SkyTheme.navyPanel.opacity(0.78))
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(.ultraThinMaterial.opacity(0.35))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(highlight, lineWidth: 1.1)
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 14, highlight: Color = SkyTheme.cardStroke) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, highlight: highlight))
    }
}

struct HUDPill<Content: View>: View {
    let highlight: Color
    @ViewBuilder let content: () -> Content

    init(highlight: Color = Color.white.opacity(0.22), @ViewBuilder content: @escaping () -> Content) {
        self.highlight = highlight
        self.content = content
    }

    var body: some View {
        content()
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.black.opacity(0.56))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(highlight, lineWidth: 1)
            )
    }
}
