import SwiftUI
import AuthenticatorBlueCore

struct HomeView: View {
    @State private var searchText = ""
    @State private var accounts: [AccountModel] = []
    private let totpService = TOTPService()

    var body: some View {
        NavigationStack {
            ZStack {
                BlueTheme.backgroundGradient
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    headerCard

                    if accounts.isEmpty {
                        emptyStateCard
                    }

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .searchable(text: $searchText, prompt: "Search accounts...")
            .navigationTitle("Authenticator Blue")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private var headerCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(BlueTheme.primaryBlue.opacity(0.22))
                    .frame(width: 48, height: 48)
                Image(systemName: "lock.shield.fill")
                    .font(.title2)
                    .foregroundStyle(BlueTheme.secondaryBlue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Authenticator Blue")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Local-only · Zero network dependency")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

            Text("\(totpService.remainingSeconds())s")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(BlueTheme.secondaryBlue)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(BlueTheme.primaryBlue.opacity(0.18), in: Capsule())
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 20)
    }

    private var emptyStateCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 40))
                .foregroundStyle(BlueTheme.secondaryBlue)

            Text("No Accounts Yet")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)

            Text("Stage 1 iOS shell is ready. TOTP generation (Stage 2–3), QR scanning, Keychain storage, and Face ID are coming in the next stages.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .liquidGlassCard(cornerRadius: 24)
    }
}
