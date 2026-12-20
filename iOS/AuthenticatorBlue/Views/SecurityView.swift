import SwiftUI

struct SecurityView: View {
    @Environment(\.colorScheme) private var colorScheme
    let authService: BiometricAuthService

    var body: some View {
        NavigationStack {
            ZStack {
                MonoTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        heroShieldCard

                        VStack(spacing: 12) {
                            statusRow(
                                icon: "faceid",
                                title: "\(authService.biometricTypeLabel) Protection",
                                subtitle: authService.isFaceIDEnabled ? "Enabled" : "Disabled",
                                tint: authService.isFaceIDEnabled ? .green : .orange
                            )

                            statusRow(
                                icon: "lock.fill",
                                title: "App Auto-Lock",
                                subtitle: authService.isFaceIDEnabled ? authService.autoLockTimeout.rawValue : "Enable Face ID Lock to configure",
                                tint: authService.isFaceIDEnabled ? .green : .secondary
                            )

                            statusRow(
                                icon: "key.fill",
                                title: "Encrypted Keychain Storage",
                                subtitle: "Secrets isolated in Apple Keychain",
                                tint: MonoTheme.accent(for: colorScheme)
                            )

                            statusRow(
                                icon: "wifi.slash",
                                title: "Zero Network Dependency",
                                subtitle: "100% offline TOTP generation",
                                tint: .green
                            )
                        }

                        securityTipsCard
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Security")
        }
    }

    private var heroShieldCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(MonoTheme.subtleSurface(for: colorScheme))
                    .frame(width: 76, height: 76)
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(MonoTheme.accent(for: colorScheme))
            }

            Text("Your accounts are secure")
                .font(.title3.weight(.bold))

            Text("All verification codes are generated locally on your device. Secret keys are stored in Apple Keychain and never leave your iPhone.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .liquidGlassCard(cornerRadius: 24)
    }

    private func statusRow(icon: String, title: String, subtitle: String, tint: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(tint == .secondary ? .secondary : tint)
            }

            Spacer()
        }
        .padding(14)
        .liquidGlassCard(cornerRadius: 18)
    }

    private var securityTipsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Security Best Practices", systemImage: "info.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MonoTheme.accent(for: colorScheme))

            Text("• Enable Face ID Lock in Settings to protect your codes.\n• Create an encrypted backup before switching devices.\n• Never share your 6-digit codes or setup keys.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassCard(cornerRadius: 18)
    }
}
