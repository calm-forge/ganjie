import SwiftUI

extension Color {
    /// Initializes a SwiftUI Color from an Android-style 0xAARRGGBB hex value.
    init(argb: UInt32) {
        let a = Double((argb >> 24) & 0xFF) / 255.0
        let r = Double((argb >> 16) & 0xFF) / 255.0
        let g = Double((argb >> 8) & 0xFF) / 255.0
        let b = Double(argb & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

struct GanjieColors: Equatable {
    let mode: AppThemeMode
    let isDark: Bool
    let bg: Color
    let surface: Color
    let surface2: Color
    let ink: Color
    let muted: Color
    let faint: Color
    let border: Color
    let borderStrong: Color
    let accent: Color
    let accentInk: Color
    let accentSoft: Color
    let income: Color
    let warn: Color
    let danger: Color
    let navBg: Color
    let sheetBackdrop: Color
    let c1: Color
    let c2: Color
    let c3: Color
    let c4: Color
    let c5: Color
    let c6: Color

    func chartColor(_ key: String) -> Color {
        let normalized = key.hasPrefix("--p-") ? String(key.dropFirst(4)) : key
        switch normalized {
        case "c1": return c1
        case "c2": return c2
        case "c3": return c3
        case "c4": return c4
        case "c5": return c5
        case "c6": return c6
        case "accent": return accent
        case "income": return income
        case "danger": return danger
        default: return c1
        }
    }

    static let paper = GanjieColors(
        mode: .paper,
        isDark: false,
        bg: Color(argb: 0xFFFAF9F6),
        surface: Color(argb: 0xFFFFFFFF),
        surface2: Color(argb: 0xFFF3F1EC),
        ink: Color(argb: 0xFF1C1B18),
        muted: Color(argb: 0xFF76736B),
        faint: Color(argb: 0xFFA8A49B),
        border: Color(argb: 0x141C1B18),
        borderStrong: Color(argb: 0x241C1B18),
        accent: Color(argb: 0xFF3F6255),
        accentInk: Color(argb: 0xFFFAF9F6),
        accentSoft: Color(argb: 0x1A3F6255),
        income: Color(argb: 0xFF3B7A5E),
        warn: Color(argb: 0xFFB87B3B),
        danger: Color(argb: 0xFFB84A39),
        navBg: Color(argb: 0xEBFAF9F6),
        sheetBackdrop: Color(argb: 0x571C1B18),
        c1: Color(argb: 0xFF3F6255),
        c2: Color(argb: 0xFFB07D56),
        c3: Color(argb: 0xFF647A8A),
        c4: Color(argb: 0xFF9E6B6B),
        c5: Color(argb: 0xFF8E8464),
        c6: Color(argb: 0xFF7B748C)
    )

    static let pure = GanjieColors(
        mode: .pure,
        isDark: false,
        bg: Color(argb: 0xFFF6F6F8),
        surface: Color(argb: 0xFFFFFFFF),
        surface2: Color(argb: 0xFFEFEFF3),
        ink: Color(argb: 0xFF111114),
        muted: Color(argb: 0xFF6C6C75),
        faint: Color(argb: 0xFF9E9EA8),
        border: Color(argb: 0x12111114),
        borderStrong: Color(argb: 0x21111114),
        accent: Color(argb: 0xFF141418),
        accentInk: Color(argb: 0xFFFFFFFF),
        accentSoft: Color(argb: 0x12141418),
        income: Color(argb: 0xFF22845A),
        warn: Color(argb: 0xFFC57C28),
        danger: Color(argb: 0xFFC93E3E),
        navBg: Color(argb: 0xEBFFFFFF),
        sheetBackdrop: Color(argb: 0x57111114),
        c1: Color(argb: 0xFF1E1E24),
        c2: Color(argb: 0xFF4B6B8A),
        c3: Color(argb: 0xFF5A8272),
        c4: Color(argb: 0xFF9D7759),
        c5: Color(argb: 0xFF7D6D8C),
        c6: Color(argb: 0xFF8C8C96)
    )

    static let dark = GanjieColors(
        mode: .dark,
        isDark: true,
        bg: Color(argb: 0xFF111214),
        surface: Color(argb: 0xFF1A1C1F),
        surface2: Color(argb: 0xFF24272B),
        ink: Color(argb: 0xFFF0EFEA),
        muted: Color(argb: 0xFF979A9E),
        faint: Color(argb: 0xFF676B70),
        border: Color(argb: 0x13FFFFFF),
        borderStrong: Color(argb: 0x24FFFFFF),
        accent: Color(argb: 0xFF6FA38D),
        accentInk: Color(argb: 0xFF0F1412),
        accentSoft: Color(argb: 0x266FA38D),
        income: Color(argb: 0xFF6FC29A),
        warn: Color(argb: 0xFFDDA35D),
        danger: Color(argb: 0xFFE07265),
        navBg: Color(argb: 0xEB141619),
        sheetBackdrop: Color(argb: 0x94000000),
        c1: Color(argb: 0xFF6FA38D),
        c2: Color(argb: 0xFFC99A72),
        c3: Color(argb: 0xFF7EA0B7),
        c4: Color(argb: 0xFFC48A8A),
        c5: Color(argb: 0xFFB2A67E),
        c6: Color(argb: 0xFF9A91B0)
    )

    static func palette(for mode: AppThemeMode) -> GanjieColors {
        switch mode {
        case .paper: return .paper
        case .pure: return .pure
        case .dark: return .dark
        }
    }
}

private struct GanjieColorsKey: EnvironmentKey {
    static let defaultValue: GanjieColors = .paper
}

extension EnvironmentValues {
    var ganjieColors: GanjieColors {
        get { self[GanjieColorsKey.self] }
        set { self[GanjieColorsKey.self] = newValue }
    }
}
