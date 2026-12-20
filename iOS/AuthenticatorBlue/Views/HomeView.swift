import SwiftUI
import AuthenticatorBlueCore

struct HomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    let store: AccountStore

    @State private var searchText = ""
    @State private var showAddAccount = false
    @State private var copiedAccountID: UUID?

    private var filteredAccounts: [AccountModel] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return store.accounts }
        return store.accounts.filter {
            $0.issuer.lowercased().contains(query) || $0.accountName.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                BlueTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        brandingHeader

                        if store.accounts.isEmpty {
                            emptyStateCard
                        } else if filteredAccounts.isEmpty {
                            noSearchResultsCard
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(filteredAccounts) { account in
                                    NavigationLink {
                                        AccountDetailView(store: store, account: account)
                                    } label: {
                                        accountCard(for: account)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Button {
                            HapticManager.impact(.light)
                            showAddAccount = true
                        } label: {
                            Label("Add Account", systemImage: "plus")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(BlueTheme.primaryBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .searchable(text: $searchText, prompt: "Search accounts...")
            .navigationTitle("Authenticator Blue")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddAccount = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(BlueTheme.secondaryBlue)
                    }
                }
            }
            .sheet(isPresented: $showAddAccount) {
                AddAccountView(store: store)
            }
        }
    }

    private var brandingHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(BlueTheme.primaryBlue.opacity(0.22))
                    .frame(width: 44, height: 44)
                Image(systemName: "lock.shield.fill")
                    .font(.title3)
                    .foregroundStyle(BlueTheme.secondaryBlue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Authenticator Blue")
                    .font(.headline)
                Text("Your security, in one place.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(store.accounts.count)")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(BlueTheme.secondaryBlue)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(BlueTheme.primaryBlue.opacity(0.16), in: Capsule())
        }
        .padding(14)
        .liquidGlassCard(cornerRadius: 18)
    }

    private func accountCard(for account: AccountModel) -> some View {
        let state = store.codes[account.id] ?? TOTPCodeState(
            code: String(repeating: "0", count: account.digits.rawValue),
            remainingSeconds: account.period,
            period: account.period
        )
        let isCopied = copiedAccountID == account.id

        return HStack(spacing: 14) {
            ServiceIconView(issuer: account.issuer, size: 46)

            VStack(alignment: .leading, spacing: 4) {
                Text(account.issuer.isEmpty ? "Account" : account.issuer)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                Text(account.accountName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(state.formattedCode)
                    .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
            }

            Spacer()

            CountdownRingView(
                remainingSeconds: state.remainingSeconds,
                period: state.period,
                size: 40,
                lineWidth: 3.5
            )

            Button {
                UIPasteboard.general.string = state.code
                HapticManager.impact(.medium)
                withAnimation { copiedAccountID = account.id }
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    if copiedAccountID == account.id {
                        withAnimation { copiedAccountID = nil }
                    }
                }
            } label: {
                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isCopied ? .green : BlueTheme.secondaryBlue)
                    .frame(width: 38, height: 38)
                    .background(
                        (isCopied ? Color.green : BlueTheme.primaryBlue).opacity(0.16),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 20)
    }

    private var emptyStateCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 42))
                .foregroundStyle(BlueTheme.secondaryBlue)

            Text("No Accounts Yet")
                .font(.title3.weight(.semibold))

            Text("Tap Add Account below to scan a QR code or enter a setup key manually.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .liquidGlassCard(cornerRadius: 24)
    }

    private var noSearchResultsCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("No matching accounts")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .liquidGlassCard(cornerRadius: 20)
    }
}
