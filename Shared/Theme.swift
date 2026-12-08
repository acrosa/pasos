import SwiftUI
import UIKit

/// Colours from the approved mockups. Each adapts so widgets follow dark mode.
enum Palette {
    static let ground = dynamic(0xF6F5F2, 0x121011)
    static let card = dynamic(0xFFFFFF, 0x1B1718)
    static let ink = dynamic(0x1B1718, 0xFFFFFF)
    static let gray = dynamic(0x6F6C73, 0xA8A4AC)
    static let track = dynamic(0xE7E5DF, 0x3D393B)
    static let dot = dynamic(0xBDBAC2, 0x5F5B61)
    static let subtle = dynamic(0xF6F5F2, 0x2A2627)

    static let orange = Color(hex: 0xF2A03D)
    static let coral = Color(hex: 0xDD4B3E)
    static let lilac = Color(hex: 0xB98AE8)
    static let mapGround = Color(hex: 0xF1EFEA)

    /// Lilac to peach, top to bottom: today's bar in the week chart.
    static let today = LinearGradient(colors: [Color(hex: 0xD3B2F0), Color(hex: 0xF7CDA5)], startPoint: .top, endPoint: .bottom)
    /// Lilac to coral: the walked route.
    static let route = LinearGradient(colors: [lilac, orange, coral], startPoint: .bottomLeading, endPoint: .topTrailing)
    /// Peach to coral: the footprint mark.
    static let mark = LinearGradient(colors: [Color(hex: 0xF5B98A), orange, coral], startPoint: .bottomLeading, endPoint: .topTrailing)

    private static let stops: [(Double, Double, Double)] = [(242, 196, 228), (245, 185, 138), (242, 160, 61), (232, 106, 58), (221, 75, 62)]

    /// The gauge ramp: pink, peach, orange, coral. `t` runs 0...1.
    static func warm(_ t: Double) -> Color {
        let x = min(max(t, 0), 1) * Double(stops.count - 1)
        let i = min(stops.count - 2, Int(x))
        let f = x - Double(i)
        let a = stops[i], b = stops[i + 1]
        return Color(red: (a.0 + (b.0 - a.0) * f) / 255, green: (a.1 + (b.1 - a.1) * f) / 255, blue: (a.2 + (b.2 - a.2) * f) / 255)
    }

    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension Color {
    init(hex: UInt32) { self.init(UIColor(hex: hex)) }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

enum Weight: String {
    case regular = "Figtree-Regular"
    case medium = "Figtree-Medium"
    case semibold = "Figtree-SemiBold"
}

extension View {
    /// Figtree at a fixed size inside a fixed line box, so every line of text
    /// lands on the 8 pt baseline grid.
    func type(_ size: CGFloat, _ weight: Weight = .regular, line: CGFloat, tracking: CGFloat = 0) -> some View {
        font(.custom(weight.rawValue, fixedSize: size))
            .tracking(tracking)
            .monospacedDigit()
            .lineLimit(1)
            .frame(height: line)
    }

    /// The white rounded card every section sits in.
    /// `fill` lets the card grow to the height of the row it sits in (iPad).
    func card(padding: CGFloat = 24, fill: Bool = false) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil)
            .background {
                RoundedRectangle(cornerRadius: 28)
                    .fill(Palette.card)
                    .shadow(color: .black.opacity(0.05), radius: 12, y: 8)
            }
    }
}

enum Fmt {
    /// Type size for the number inside the full-size gauge: five digits need
    /// a smaller size to stay clear of the arc.
    static func gaugeSize(_ value: Int) -> CGFloat { value >= 10_000 ? 46 : 56 }

    static var metric: Bool { Locale.current.measurementSystem == .metric }
    static var distanceUnit: String { metric ? "km" : "mi" }

    static func steps(_ n: Int) -> String { n.formatted(.number) }

    static func distance(_ meters: Double) -> String {
        (meters / (metric ? 1000 : 1609.344)).formatted(.number.precision(.fractionLength(1)))
    }

    static func short(_ n: Int) -> String {
        n >= 1000 ? (Double(n) / 1000).formatted(.number.precision(.fractionLength(1))) + "k" : "\(n)"
    }
}
