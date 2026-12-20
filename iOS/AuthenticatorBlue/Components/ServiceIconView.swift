import SwiftUI

struct ServiceIconView: View {
    let issuer: String
    var size: CGFloat = 44

    private var normalized: String {
        issuer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var badgeColor: Color {
        if normalized.contains("google") { return Color(red: 0.26, green: 0.52, blue: 0.96) }
        if normalized.contains("github") { return Color(red: 0.20, green: 0.22, blue: 0.26) }
        if normalized.contains("discord") { return Color(red: 0.35, green: 0.40, blue: 0.95) }
        if normalized.contains("microsoft") || normalized.contains("outlook") { return Color(red: 0.00, green: 0.47, blue: 0.84) }
        if normalized.contains("apple") { return Color(red: 0.28, green: 0.30, blue: 0.34) }
        if normalized.contains("amazon") || normalized.contains("aws") { return .orange }
        return BlueTheme.primaryBlue
    }

    private var symbolName: String {
        if normalized.contains("github") { return "chevron.left.forwardslash.chevron.right" }
        if normalized.contains("discord") { return "bubble.left.and.bubble.right.fill" }
        if normalized.contains("microsoft") { return "square.grid.2x2.fill" }
        if normalized.contains("apple") { return "apple.logo" }
        if normalized.contains("google") { return "g.circle.fill" }
        return "key.fill"
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(badgeColor.opacity(0.24))
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .strokeBorder(badgeColor.opacity(0.5), lineWidth: 1)
                )

            Image(systemName: symbolName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(badgeColor == Color(red: 0.20, green: 0.22, blue: 0.26) ? .primary : badgeColor)
        }
        .frame(width: size, height: size)
    }
}
