import SwiftUI

struct ServiceIconView: View {
    @Environment(\.colorScheme) private var colorScheme
    let issuer: String
    var size: CGFloat = 48

    private var normalized: String {
        issuer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(MonoTheme.subtleSurface(for: colorScheme))
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1)
                )

            iconContent
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private var iconContent: some View {
        if normalized.contains("microsoft") || normalized.contains("outlook") {
            microsoftGrid
        } else if normalized.contains("google") || normalized.contains("gmail") {
            monogram("G")
        } else if normalized.contains("github") {
            symbolIcon("chevron.left.forwardslash.chevron.right")
        } else if normalized.contains("discord") {
            symbolIcon("headphones")
        } else if normalized.contains("apple") || normalized.contains("icloud") {
            symbolIcon("apple.logo")
        } else if normalized.contains("facebook") || normalized.contains("meta") {
            monogram("f")
        } else if normalized.contains("instagram") {
            symbolIcon("camera.aperture")
        } else if normalized.contains("telegram") {
            symbolIcon("paperplane.fill")
        } else if normalized.contains("tiktok") {
            symbolIcon("music.note")
        } else if normalized.contains("youtube") {
            symbolIcon("play.rectangle.fill")
        } else if normalized.contains("twitter") || normalized == "x" {
            monogram("X")
        } else if normalized.contains("amazon") || normalized.contains("aws") {
            symbolIcon("shippingbox.fill")
        } else if normalized.contains("cloudflare") {
            symbolIcon("cloud.fill")
        } else if normalized.contains("steam") {
            symbolIcon("gamecontroller.fill")
        } else if normalized.contains("paypal") {
            monogram("P")
        } else {
            let letter = issuer.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0).uppercased() }
            if let letter, !letter.isEmpty {
                monogram(letter)
            } else {
                symbolIcon("key.fill")
            }
        }
    }

    private var microsoftGrid: some View {
        let box = size * 0.21
        let gap = size * 0.05
        let tint = MonoTheme.accent(for: colorScheme)
        return VStack(spacing: gap) {
            HStack(spacing: gap) {
                RoundedRectangle(cornerRadius: 2).fill(tint).frame(width: box, height: box)
                RoundedRectangle(cornerRadius: 2).fill(tint.opacity(0.75)).frame(width: box, height: box)
            }
            HStack(spacing: gap) {
                RoundedRectangle(cornerRadius: 2).fill(tint.opacity(0.75)).frame(width: box, height: box)
                RoundedRectangle(cornerRadius: 2).fill(tint.opacity(0.5)).frame(width: box, height: box)
            }
        }
    }

    private func symbolIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(MonoTheme.accent(for: colorScheme))
    }

    private func monogram(_ text: String) -> some View {
        Text(text)
            .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
            .foregroundStyle(MonoTheme.accent(for: colorScheme))
    }
}
