import SwiftUI

/// Exact visual tokens extracted from getsense.ai (Sense Hub iPad design)
enum SenseTheme {
    // Surfaces & Backgrounds
    static let canvas = Color(hex: "F4F6FA")
    static let paper = Color(hex: "F7F6F3")
    static let white = Color.white
    static let sidebarBg = Color(hex: "F7F8FC")
    static let surfaceMuted = Color(hex: "F1F2F6")

    // Ink & Typography
    static let ink = Color(hex: "23264A")         // Deep navy-indigo primary text
    static let inkDeep = Color(hex: "2D3265")     // Primary pill CTA fill
    static let inkSoft = Color(hex: "5D6079")     // Secondary text
    static let inkMuted = Color(hex: "8A8CA0")    // Tertiary / labels

    // Hairline borders
    static let hairline = Color(hex: "323C78").opacity(0.10)
    static let cardBorder = Color(hex: "2D3265").opacity(0.08)

    // Brand & Accent Colors
    static let owlIndigo = Color(hex: "4D5FA8")
    static let periwinkle = Color(hex: "7D8ED1")
    static let clockBlueTop = Color(hex: "5694C4")
    static let clockBlueBottom = Color(hex: "427AA8")

    // Exact Sense Pastel KPI Tiles
    static let kpiPurpleBg = Color(hex: "E7DEFA")
    static let kpiPurpleFg = Color(hex: "5B4296")
    static let kpiAmberBg = Color(hex: "FDF0C9")
    static let kpiAmberFg = Color(hex: "8A5D12")
    static let kpiBlueBg = Color(hex: "CFE3FA")
    static let kpiBlueFg = Color(hex: "225A8E")

    // Semantic
    static let positive = Color(hex: "4E9A68")
    static let positiveBg = Color(hex: "EAF6E7")
    static let warn = Color(hex: "DC9870")
    static let danger = Color(hex: "D9534F")
    static let starGold = Color(hex: "E8A13C")

    // Person Pastel Palette (Sense / Skylight soft readable blocks)
    static let personPalette: [String] = [
        "7D8ED1", // Periwinkle
        "D78FAE", // Dusty Rose
        "7BBF8F", // Sage Mint
        "DC9870", // Warm Peach
        "60A9BC", // Sky Teal
        "B58ED1"  // Lavender
    ]

    static let postItPalette: [String] = [
        "FFFDF6", // Warm paper
        "FDF0C9", // Soft amber
        "EAF6E7", // Soft sage
        "E6EFFC", // Soft sky
        "F3EEFC"  // Soft lavender
    ]

    static func pastelTint(for hex: String) -> Color {
        Color(hex: hex).opacity(0.20)
    }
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
            (r, g, b) = (77, 95, 168)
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

struct SenseCardModifier: ViewModifier {
    var background: Color = SenseTheme.white
    var cornerRadius: CGFloat = 20
    var shadowOpacity: Double = 0.06

    func body(content: Content) -> some View {
        content
            .background(background)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(SenseTheme.cardBorder, lineWidth: 1)
            )
            .shadow(color: Color(hex: "2D3265").opacity(shadowOpacity), radius: 12, x: 0, y: 4)
    }
}

extension View {
    func senseCard(background: Color = SenseTheme.white, cornerRadius: CGFloat = 20, shadowOpacity: Double = 0.06) -> some View {
        modifier(SenseCardModifier(background: background, cornerRadius: cornerRadius, shadowOpacity: shadowOpacity))
    }
}
