import SwiftUI

struct ServiceIconView: View {
    let issuer: String
    var size: CGFloat = 48

    private var normalized: String {
        issuer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(backgroundStyle)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .strokeBorder(borderColor, lineWidth: 1)
                )

            iconContent
        }
        .frame(width: size, height: size)
        .shadow(color: glowColor.opacity(0.28), radius: 6, y: 2)
    }

    @ViewBuilder
    private var iconContent: some View {
        if normalized.contains("microsoft") || normalized.contains("outlook") {
            microsoftGrid
        } else if normalized.contains("google") || normalized.contains("gmail") {
            googleBadge
        } else if normalized.contains("github") {
            symbolIcon("chevron.left.forwardslash.chevron.right", color: .white)
        } else if normalized.contains("discord") {
            symbolIcon("headphones", color: Color(red: 0.45, green: 0.52, blue: 1.0))
        } else if normalized.contains("apple") || normalized.contains("icloud") {
            symbolIcon("apple.logo", color: .white)
        } else if normalized.contains("facebook") || normalized.contains("meta") {
            monogram("f", color: Color(red: 0.09, green: 0.47, blue: 0.95))
        } else if normalized.contains("instagram") {
            symbolIcon("camera.aperture", color: Color(red: 0.96, green: 0.32, blue: 0.56))
        } else if normalized.contains("telegram") {
            symbolIcon("paperplane.fill", color: Color(red: 0.18, green: 0.67, blue: 0.95))
        } else if normalized.contains("tiktok") {
            symbolIcon("music.note", color: Color(red: 0.15, green: 0.92, blue: 0.88))
        } else if normalized.contains("twitter") || normalized == "x" {
            monogram("X", color: .white)
        } else if normalized.contains("amazon") || normalized.contains("aws") {
            symbolIcon("shippingbox.fill", color: .orange)
        } else if normalized.contains("cloudflare") {
            symbolIcon("cloud.fill", color: .orange)
        } else if normalized.contains("steam") {
            symbolIcon("gamecontroller.fill", color: BlueTheme.secondaryBlue)
        } else if normalized.contains("paypal") {
            monogram("P", color: Color(red: 0.0, green: 0.44, blue: 0.85))
        } else {
            let letter = issuer.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0).uppercased() }
            if let letter, !letter.isEmpty {
                monogram(letter, color: BlueTheme.secondaryBlue)
            } else {
                symbolIcon("lock.shield.fill", color: BlueTheme.secondaryBlue)
            }
        }
    }

    private var microsoftGrid: some View {
        let box = size * 0.22
        let gap = size * 0.05
        return VStack(spacing: gap) {
            HStack(spacing: gap) {
                RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.95, green: 0.31, blue: 0.14)).frame(width: box, height: box)
                RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.49, green: 0.73, blue: 0.0)).frame(width: box, height: box)
            }
            HStack(spacing: gap) {
                RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.0, green: 0.64, blue: 0.94)).frame(width: box, height: box)
                RoundedRectangle(cornerRadius: 2).fill(Color(red: 1.0, green: 0.73, blue: 0.0)).frame(width: box, height: box)
            }
        }
    }

    private var googleBadge: some View {
        Text("G")
            .font(.system(size: size * 0.50, weight: .bold, design: .rounded))
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(red: 0.26, green: 0.52, blue: 0.96),
                        Color(red: 0.92, green: 0.26, blue: 0.21),
                        Color(red: 0.98, green: 0.74, blue: 0.02),
                        Color(red: 0.20, green: 0.66, blue: 0.33)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }

    private func symbolIcon(_ name: String, color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(color)
    }

    private func monogram(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
            .foregroundStyle(color)
    }

    private var glowColor: Color {
        if normalized.contains("google") { return Color(red: 0.26, green: 0.52, blue: 0.96) }
        if normalized.contains("discord") { return Color(red: 0.35, green: 0.40, blue: 0.95) }
        if normalized.contains("microsoft") { return Color(red: 0.0, green: 0.64, blue: 0.94) }
        if normalized.contains("instagram") { return Color(red: 0.96, green: 0.32, blue: 0.56) }
        if normalized.contains("telegram") { return Color(red: 0.18, green: 0.67, blue: 0.95) }
        if normalized.contains("amazon") || normalized.contains("aws") || normalized.contains("cloudflare") { return .orange }
        return BlueTheme.primaryBlue
    }

    private var backgroundStyle: LinearGradient {
        LinearGradient(
            colors: [
                glowColor.opacity(0.28),
                glowColor.opacity(0.12)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var borderColor: Color {
        glowColor.opacity(0.45)
    }
}
