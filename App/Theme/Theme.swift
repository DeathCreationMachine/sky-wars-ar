import SwiftUI

enum Theme {
    static let bg = Color(red: 0.063, green: 0.067, blue: 0.071)
    static let surface = Color(red: 0.102, green: 0.110, blue: 0.118)
    static let surfaceRaised = Color(red: 0.133, green: 0.141, blue: 0.149)
    static let hairline = Color(red: 0.227, green: 0.239, blue: 0.251)
    static let text = Color(red: 0.945, green: 0.949, blue: 0.953)
    static let muted = Color(red: 0.545, green: 0.565, blue: 0.588)
    static let accent = Color(red: 0.890, green: 0.627, blue: 0.031)
    static let accentInk = Color(red: 0.090, green: 0.078, blue: 0.035)
    static let alert = Color(red: 0.886, green: 0.239, blue: 0.239)
    static let ok = Color(red: 0.420, green: 0.620, blue: 0.455)

    static let header = Font.system(size: 28, weight: .bold, design: .default)
    static let title = Font.system(size: 18, weight: .semibold, design: .default)
    static let body = Font.system(size: 15, weight: .regular, design: .default)
    static let readout = Font.system(size: 13, weight: .medium, design: .monospaced)
    static let readoutLarge = Font.system(size: 22, weight: .semibold, design: .monospaced)
    static let micro = Font.system(size: 11, weight: .semibold, design: .monospaced)
}

struct HairlineBorder: ViewModifier {
    var color: Color = Theme.hairline

    func body(content: Content) -> some View {
        content.overlay(
            Rectangle()
                .stroke(color, lineWidth: 1)
        )
    }
}

extension View {
    func hairline(_ color: Color = Theme.hairline) -> some View {
        modifier(HairlineBorder(color: color))
    }
}

struct TacticalButton: View {
    let title: String
    var fill: Color = Theme.accent
    var ink: Color = Theme.accentInk
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.title)
                .foregroundStyle(enabled ? ink : Theme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(enabled ? fill : Theme.surfaceRaised)
                .hairline(enabled ? fill : Theme.hairline)
        }
        .disabled(!enabled)
        .buttonStyle(.plain)
    }
}

struct GhostButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.readout)
                .foregroundStyle(Theme.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Theme.surface)
                .hairline()
        }
        .buttonStyle(.plain)
    }
}
