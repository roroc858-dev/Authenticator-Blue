import SwiftUI
import AuthenticatorBlueCore

struct HomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    let store: AccountStore

    @State private var searchText = ""
    @State private var showAddAccount = false
    @State private var copiedAccountID: UUID?
    @State private var showCopiedToast = false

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
                MonoTheme.backgroundGradient(for: colorScheme)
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
                                .foregroundStyle(MonoTheme.invertedAccent(for: colorScheme))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(
                                    MonoTheme.accent(for: colorScheme),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                )
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }

                if showCopiedToast {
                    VStack {
                        Spacer()
                        Label("Verification code copied", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MonoTheme.invertedAccent(for: colorScheme))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                            .background(MonoTheme.accent(for: colorScheme), in: Capsule())
                            .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                            .padding(.bottom, 20)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search accounts...")
            .navigationTitle("Authenticator")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddAccount = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(MonoTheme.accent(for: colorScheme))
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
                    .fill(MonoTheme.subtleSurface(for: colorScheme))
                    .frame(width: 46, height: 46)
                Image(systemName: "key.fill")
                    .font(.title3)
                    .foregroundStyle(MonoTheme.accent(for: colorScheme))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Authenticator")
                        .font(.headline)
                    Text("By ShotDi")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(MonoTheme.accent(for: colorScheme))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(MonoTheme.subtleSurface(for: colorScheme), in: Capsule())
                }
                Text("Your security, in one place.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(store.accounts.count)")
                .font(.caption.monospacedDigit().weight(.bold))
                .foregroundStyle(MonoTheme.accent(for: colorScheme))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MonoTheme.subtleSurface(for: colorScheme), in: Capsule())
        }
        .padding(14)
        .liquidGlassCard(cornerRadius: 20)
    }

    private func accountCard(for account: AccountModel) -> some View {
        let state = store.codes[account.id] ?? TOTPCodeState(
            code: String(repeating: "0", count: account.digits.rawValue),
            remainingSeconds: account.period,
            period: account.period
        )
        let isCopied = copiedAccountID == account.id

        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                ServiceIconView(issuer: account.issuer, size: 46)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(account.issuer.isEmpty ? "Account" : account.issuer)
                            .font(.headline)
                            .lineLimit(1)

                        Text("\(account.algorithm.rawValue) · \(account.period)s")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.primary.opacity(0.08), in: Capsule())
                    }

                    Text(account.accountName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                CountdownRingView(
                    remainingSeconds: state.remainingSeconds,
                    period: state.period,
                    size: 40,
                    lineWidth: 3.5
                )
            }

            Divider()
                .opacity(0.35)

            HStack {
                Text(state.formattedCode)
                    .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(state.remainingSeconds <= 5 ? .red : .primary)
                    .contentTransition(.numericText())

                Spacer()

                Button {
                    copyCode(state.code, for: account.id)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        Text(isCopied ? "Copied" : "Copy")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isCopied ? .green : MonoTheme.invertedAccent(for: colorScheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        isCopied ? Color.green.opacity(0.22) : MonoTheme.accent(for: colorScheme),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 22)
    }

    private func copyCode(_ code: String, for accountID: UUID) {
        UIPasteboard.general.string = code
        HapticManager.impact(.medium)
        withAnimation(.spring(duration: 0.25)) {
            copiedAccountID = accountID
            showCopiedToast = true
        }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation {
                if copiedAccountID == accountID {
                    copiedAccountID = nil
                }
                showCopiedToast = false
            }
        }
    }

    private var emptyStateCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 42))
                .foregroundStyle(MonoTheme.accent(for: colorScheme))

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
