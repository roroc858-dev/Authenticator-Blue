import SwiftUI

struct LockScreenView: View {
    let authService: BiometricAuthService

    var body: some View {
        ZStack {
            BlueTheme.backgroundGradient(for: .dark)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(BlueTheme.primaryBlue.opacity(0.24))
                        .frame(width: 96, height: 96)
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(BlueTheme.secondaryBlue)
                }

                VStack(spacing: 6) {
                    Text("Authenticator Blue")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Locked for your protection")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }

                if let error = authService.authError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Button {
                    Task {
                        await authService.authenticate()
                    }
                } label: {
                    Label("Unlock with \(authService.biometricTypeLabel)", systemImage: "faceid")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(BlueTheme.primaryBlue, in: Capsule())
                }
                .disabled(authService.isAuthenticating)
            }
            .padding(24)
        }
        .task {
            await authService.authenticate()
        }
    }
}
