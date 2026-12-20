import SwiftUI

enum AppThemeMode: String, CaseIterable, Identifiable {
    case dark = "Dark"
    case light = "Light"
    case system = "Auto"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

enum BlueTheme {
    static let primaryBlue = Color(red: 0x16 / 255.0, green: 0x77 / 255.0, blue: 0xFF / 255.0)
    static let deepNavy = Color(red: 0x07 / 255.0, green: 0x16 / 255.0, blue: 0x29 / 255.0)
    static let secondaryBlue = Color(red: 0x36 / 255.0, green: 0x9B / 255.0, blue: 0xFF / 255.0)

    static func backgroundGradient(for colorScheme: ColorScheme) -> LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [
                    deepNavy,
                    Color(red: 0x0A / 255.0, green: 0x23 / 255.0, blue: 0x45 / 255.0),
                    deepNavy
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color(red: 0xEE / 255.0, green: 0xF4 / 255.0, blue: 0xFF / 255.0),
                    Color(red: 0xDC / 255.0, green: 0xEA / 255.0, blue: 0xFF / 255.0),
                    Color(red: 0xF5 / 255.0, green: 0xF8 / 255.0, blue: 0xFF / 255.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

extension View {
    /// Applies native iOS 26 Liquid Glass when available, with a translucent material fallback.
    @ViewBuilder
    func liquidGlassCard(cornerRadius: CGFloat = 20) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self.fallbackGlassCard(cornerRadius: cornerRadius)
        }
        #else
        self.fallbackGlassCard(cornerRadius: cornerRadius)
        #endif
    }

    private func fallbackGlassCard(cornerRadius: CGFloat) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
    }
}
