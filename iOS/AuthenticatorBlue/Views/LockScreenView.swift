import SwiftUI

struct LockScreenView: View {
    let authService: BiometricAuthService

    var body: some View {
        ZStack {
            MonoTheme.backgroundGradient(for: .dark)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.12))
                        .frame(width: 96, height: 96)
                    Image(systemName: "key.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 6) {
                    Text("Authenticator")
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
                        .foregroundStyle(.black)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(Color.white, in: Capsule())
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
