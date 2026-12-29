import SwiftUI

struct WSPalette {
    let isDark: Bool
    let canvas: Color
    let card: Color
    let elevated: Color
    let subtle: Color
    let border: Color
    let borderStrong: Color
    let text1: Color
    let text2: Color
    let text3: Color
    let primary: Color
    let primarySoft: Color
    let emerald: Color
    let emeraldSoft: Color
    let coral: Color
    let coralSoft: Color
    let violet: Color
    let violetSoft: Color
    let amber: Color
    let amberSoft: Color
    let sky: Color
    let skySoft: Color
    let deepSleep: Color
    let lightSleep: Color
    let remSleep: Color

    static let light = WSPalette(
        isDark: false,
        canvas: Color(hex: 0xF4F6FA),
        card: Color(hex: 0xFFFFFF),
        elevated: Color(hex: 0xFFFFFF, alpha: 0.96),
        subtle: Color(hex: 0xF0F3F9),
        border: Color(hex: 0x0F172A, alpha: 0.07),
        borderStrong: Color(hex: 0x0F172A, alpha: 0.13),
        text1: Color(hex: 0x0F172A),
        text2: Color(hex: 0x475569),
        text3: Color(hex: 0x94A3B8),
        primary: Color(hex: 0x2563EB),
        primarySoft: Color(hex: 0x2563EB, alpha: 0.10),
        emerald: Color(hex: 0x10B981),
        emeraldSoft: Color(hex: 0x10B981, alpha: 0.12),
        coral: Color(hex: 0xF43F5E),
        coralSoft: Color(hex: 0xF43F5E, alpha: 0.11),
        violet: Color(hex: 0x7C3AED),
        violetSoft: Color(hex: 0x7C3AED, alpha: 0.11),
        amber: Color(hex: 0xF59E0B),
        amberSoft: Color(hex: 0xF59E0B, alpha: 0.13),
        sky: Color(hex: 0x0EA5E9),
        skySoft: Color(hex: 0x0EA5E9, alpha: 0.12),
        deepSleep: Color(hex: 0x4F46E5),
        lightSleep: Color(hex: 0x38BDF8),
        remSleep: Color(hex: 0x8B5CF6)
    )

    static let dark = WSPalette(
        isDark: true,
        canvas: Color(hex: 0x0B1120),
        card: Color(hex: 0x131C31),
        elevated: Color(hex: 0x162038, alpha: 0.96),
        subtle: Color(hex: 0x1B2640),
        border: Color(hex: 0x94A3B8, alpha: 0.12),
        borderStrong: Color(hex: 0x94A3B8, alpha: 0.22),
        text1: Color(hex: 0xF8FAFC),
        text2: Color(hex: 0x94A3B8),
        text3: Color(hex: 0x64748B),
        primary: Color(hex: 0x3B82F6),
        primarySoft: Color(hex: 0x3B82F6, alpha: 0.18),
        emerald: Color(hex: 0x34D399),
        emeraldSoft: Color(hex: 0x34D399, alpha: 0.16),
        coral: Color(hex: 0xFB7185),
        coralSoft: Color(hex: 0xFB7185, alpha: 0.16),
        violet: Color(hex: 0xA78BFA),
        violetSoft: Color(hex: 0xA78BFA, alpha: 0.16),
        amber: Color(hex: 0xFBBF24),
        amberSoft: Color(hex: 0xFBBF24, alpha: 0.16),
        sky: Color(hex: 0x38BDF8),
        skySoft: Color(hex: 0x38BDF8, alpha: 0.16),
        deepSleep: Color(hex: 0x818CF8),
        lightSleep: Color(hex: 0x38BDF8),
        remSleep: Color(hex: 0xA78BFA)
    )
}

private struct WSPaletteKey: EnvironmentKey {
    static let defaultValue = WSPalette.light
}

extension EnvironmentValues {
    var wsPalette: WSPalette {
        get { self[WSPaletteKey.self] }
        set { self[WSPaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
