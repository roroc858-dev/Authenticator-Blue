import SwiftUI
import UniformTypeIdentifiers

struct BackupView: View {
    @Environment(\.colorScheme) private var colorScheme
    let store: AccountStore

    @State private var showCreatePasswordSheet = false
    @State private var showRestorePasswordSheet = false

    @State private var backupPassword = ""
    @State private var confirmPassword = ""
    @State private var restorePassword = ""

    @State private var exportDocument: AuthenticatorBlueBackupDocument?
    @State private var showFileExporter = false
    @State private var showFileImporter = false
    @State private var pendingImportData: Data?

    @State private var statusMessage: String?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                MonoTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        heroCard
                        createBackupCard
                        restoreBackupCard

                        Label("Backups are encrypted locally with AES-256-GCM.", systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Backup")
            .sheet(isPresented: $showCreatePasswordSheet) {
                createPasswordSheet
            }
            .sheet(isPresented: $showRestorePasswordSheet) {
                restorePasswordSheet
            }
            .fileExporter(
                isPresented: $showFileExporter,
                document: exportDocument,
                contentType: .data,
                defaultFilename: "Authenticator-Backup.abbackup"
            ) { result in
                switch result {
                case .success:
                    HapticManager.notification(.success)
                    statusMessage = "Encrypted backup saved successfully."
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
                backupPassword = ""
                confirmPassword = ""
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.data],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let hasAccess = url.startAccessingSecurityScopedResource()
                    defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url) {
                        pendingImportData = data
                        restorePassword = ""
                        showRestorePasswordSheet = true
                    } else {
                        errorMessage = "Could not read the selected backup file."
                    }
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
            .alert("Backup", isPresented: Binding(
                get: { statusMessage != nil },
                set: { if !$0 { statusMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(statusMessage ?? "")
            }
            .alert("Backup Error", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var heroCard: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(MonoTheme.subtleSurface(for: colorScheme))
                    .frame(width: 72, height: 72)
                Image(systemName: "externaldrive.badge.checkmark")
                    .font(.system(size: 32))
                    .foregroundStyle(MonoTheme.accent(for: colorScheme))
            }

            Text("Backup Your Accounts")
                .font(.title3.weight(.bold))

            Text("Encrypt your accounts with a password and save a local backup file to Files or iCloud Drive.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .liquidGlassCard(cornerRadius: 24)
    }

    private var createBackupCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Create Encrypted Backup")
                .font(.headline)
            Text("\(store.accounts.count) account(s) ready to export.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                backupPassword = ""
                confirmPassword = ""
                showCreatePasswordSheet = true
            } label: {
                Text("Create Backup")
                    .font(.headline)
                    .foregroundStyle(MonoTheme.invertedAccent(for: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(MonoTheme.accent(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(store.accounts.isEmpty)
            .opacity(store.accounts.isEmpty ? 0.5 : 1)
        }
        .padding(18)
        .liquidGlassCard(cornerRadius: 20)
    }

    private var restoreBackupCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Restore Backup")
                .font(.headline)
            Text("Import a previously saved `.abbackup` file.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                showFileImporter = true
            } label: {
                Text("Restore")
                    .font(.headline)
                    .foregroundStyle(MonoTheme.accent(for: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(MonoTheme.subtleSurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(18)
        .liquidGlassCard(cornerRadius: 20)
    }

    private var createPasswordSheet: some View {
        NavigationStack {
            Form {
                Section("Encryption Password") {
                    SecureField("Password (min 8 characters)", text: $backupPassword)
                    SecureField("Confirm Password", text: $confirmPassword)
                }
                Section {
                    Text("Do not forget this password. Authenticator cannot recover an encrypted backup without it.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Encrypt Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showCreatePasswordSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Export") {
                        guard backupPassword == confirmPassword else {
                            errorMessage = "Passwords do not match."
                            return
                        }
                        do {
                            let data = try store.exportEncryptedBackup(password: backupPassword)
                            exportDocument = AuthenticatorBlueBackupDocument(data: data)
                            showCreatePasswordSheet = false
                            showFileExporter = true
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                    .disabled(backupPassword.count < 8 || backupPassword != confirmPassword)
                }
            }
        }
    }

    private var restorePasswordSheet: some View {
        NavigationStack {
            Form {
                Section("Enter Backup Password") {
                    SecureField("Password", text: $restorePassword)
                }
            }
            .navigationTitle("Decrypt Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        pendingImportData = nil
                        showRestorePasswordSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Restore") {
                        guard let data = pendingImportData else { return }
                        do {
                            let count = try store.restoreEncryptedBackup(data: data, password: restorePassword)
                            pendingImportData = nil
                            restorePassword = ""
                            showRestorePasswordSheet = false
                            HapticManager.notification(.success)
                            statusMessage = "Restored \(count) account(s) successfully."
                        } catch {
                            HapticManager.notification(.error)
                            errorMessage = error.localizedDescription
                        }
                    }
                    .disabled(restorePassword.isEmpty)
                }
            }
        }
    }
}
