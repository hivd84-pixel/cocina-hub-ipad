import SwiftUI

enum HubTheme {
    // High-contrast dark kitchen theme (legible from 1.5-2m, low glare on iPad 2017)
    static let background = Color(hex: "0E131B")
    static let surface = Color(hex: "161E2B")
    static let surfaceElevated = Color(hex: "1F293B")
    static let border = Color(hex: "2C3A52")
    static let textPrimary = Color(hex: "F8FAFC")
    static let textSecondary = Color(hex: "94A3B8")
    static let accent = Color(hex: "38BDF8")
    static let accentWarm = Color(hex: "F59E0B")
    static let success = Color(hex: "22C55E")
    static let danger = Color(hex: "EF4444")

    static let personPalette: [String] = [
        "38BDF8", // Celeste
        "F472B6", // Rosa
        "34D399", // Verde menta
        "FBBF24", // Ámbar
        "A78BFA", // Violeta
        "FB7185"  // Coral
    ]

    static let postItPalette: [String] = [
        "FEF08A", // Amarillo clásico
        "FBCFE8", // Rosa pastel
        "BBF7D0", // Verde pastel
        "BAE6FD", // Celeste pastel
        "FED7AA"  // Naranja pastel
    ]
}

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r, g, b: UInt64
        switch clean.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (56, 189, 248)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

struct KitchenCardModifier: ViewModifier {
    var background: Color = HubTheme.surface
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(background)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(HubTheme.border, lineWidth: 1)
            )
    }
}

extension View {
    func kitchenCard(background: Color = HubTheme.surface, cornerRadius: CGFloat = 18) -> some View {
        modifier(KitchenCardModifier(background: background, cornerRadius: cornerRadius))
    }
}
