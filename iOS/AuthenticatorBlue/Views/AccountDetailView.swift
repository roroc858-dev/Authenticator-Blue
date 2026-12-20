import SwiftUI
import AuthenticatorBlueCore

struct AccountDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    let store: AccountStore
    let account: AccountModel

    @State private var showEditSheet = false
    @State private var showDeleteConfirm = false
    @State private var copied = false

    @State private var editIssuer = ""
    @State private var editAccountName = ""

    private var liveAccount: AccountModel {
        store.accounts.first(where: { $0.id == account.id }) ?? account
    }

    private var codeState: TOTPCodeState {
        store.codes[account.id] ?? TOTPCodeState(
            code: String(repeating: "-", count: liveAccount.digits.rawValue),
            remainingSeconds: liveAccount.period,
            period: liveAccount.period
        )
    }

    var body: some View {
        ZStack {
            MonoTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    codeHeroCard
                    metadataCard
                    actionsCard
                }
                .padding(20)
            }
        }
        .navigationTitle(liveAccount.issuer.isEmpty ? "Account" : liveAccount.issuer)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editIssuer = liveAccount.issuer
                    editAccountName = liveAccount.accountName
                    showEditSheet = true
                } label: {
                    Image(systemName: "pencil")
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            editSheet
        }
        .confirmationDialog(
            "Delete \(liveAccount.displayLabel)?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Account", role: .destructive) {
                store.deleteAccount(liveAccount)
                HapticManager.notification(.warning)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes the account and its secret key from Keychain.")
        }
    }

    private var codeHeroCard: some View {
        VStack(spacing: 16) {
            ServiceIconView(issuer: liveAccount.issuer, size: 70)

            VStack(spacing: 4) {
                Text(liveAccount.issuer.isEmpty ? "Authenticator" : liveAccount.issuer)
                    .font(.title2.weight(.bold))
                Text(liveAccount.accountName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(codeState.formattedCode)
                .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(codeState.remainingSeconds <= 5 ? .orange : .primary)
                .contentTransition(.numericText())
                .padding(.top, 4)

            CountdownRingView(
                remainingSeconds: codeState.remainingSeconds,
                period: codeState.period,
                size: 52,
                lineWidth: 4
            )

            Button {
                UIPasteboard.general.string = codeState.code
                HapticManager.impact(.medium)
                withAnimation { copied = true }
                Task {
                    try? await Task.sleep(for: .seconds(1.8))
                    withAnimation { copied = false }
                }
            } label: {
                Label(copied ? "Copied!" : "Copy Code", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.headline)
                    .foregroundStyle(copied ? .white : MonoTheme.invertedAccent(for: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(copied ? Color.green : MonoTheme.accent(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(22)
        .liquidGlassCard(cornerRadius: 24)
    }

    private var metadataCard: some View {
        VStack(spacing: 12) {
            detailRow(icon: "building.2", label: "Issuer", value: liveAccount.issuer.isEmpty ? "—" : liveAccount.issuer)
            Divider()
            detailRow(icon: "person", label: "Username", value: liveAccount.accountName)
            Divider()
            detailRow(icon: "lock.shield", label: "Algorithm", value: "HMAC-\(liveAccount.algorithm.rawValue)")
            Divider()
            detailRow(icon: "number", label: "Digits", value: "\(liveAccount.digits.rawValue) digits")
            Divider()
            detailRow(icon: "clock", label: "Period", value: "\(liveAccount.period) seconds")
        }
        .padding(18)
        .liquidGlassCard(cornerRadius: 20)
    }

    private var actionsCard: some View {
        VStack(spacing: 10) {
            Button {
                editIssuer = liveAccount.issuer
                editAccountName = liveAccount.accountName
                showEditSheet = true
            } label: {
                Label("Edit Account", systemImage: "pencil")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .liquidGlassCard(cornerRadius: 16)
            }

            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Label("Delete Account", systemImage: "trash")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .liquidGlassCard(cornerRadius: 16)
            }
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .font(.subheadline)
    }

    private var editSheet: some View {
        NavigationStack {
            Form {
                Section("Account Details") {
                    TextField("Issuer", text: $editIssuer)
                    TextField("Username / Account Name", text: $editAccountName)
                }
            }
            .navigationTitle("Edit Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showEditSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = liveAccount
                        updated.issuer = editIssuer.trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.accountName = editAccountName.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.updateAccount(updated)
                        HapticManager.notification(.success)
                        showEditSheet = false
                    }
                    .disabled(editAccountName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
