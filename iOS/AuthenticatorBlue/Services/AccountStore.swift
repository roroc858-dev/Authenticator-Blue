import Foundation
import Observation
import AuthenticatorBlueCore

@MainActor
@Observable
final class AccountStore {
    var accounts: [AccountModel] = []
    var codes: [UUID: TOTPCodeState] = [:]
    var errorMessage: String?

    private let keychain = KeychainService()
    private let totpService = TOTPService()
    private let decoder = Base32Decoder()
    private let uriParser = OTPAuthURIParser()
    private let backupService = BackupService()

    private var timerTask: Task<Void, Never>?

    private var metadataURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = appSupport.appendingPathComponent("AuthenticatorBlue", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("accounts.json")
    }

    init() {
        loadAccounts()
        refreshAllCodes()
        startTicker()
    }

    func addAccount(
        issuer: String,
        accountName: String,
        base32Secret: String,
        algorithm: OTPAlgorithm,
        digits: OTPDigits,
        period: Int
    ) throws {
        let secretData = try decoder.decode(base32Secret)
        let account = AccountModel(
            issuer: issuer.trimmingCharacters(in: .whitespacesAndNewlines),
            accountName: accountName.trimmingCharacters(in: .whitespacesAndNewlines),
            algorithm: algorithm,
            digits: digits,
            period: period
        )

        try keychain.saveSecret(secretData, for: account.id)
        accounts.append(account)
        saveAccounts()
        refreshCode(for: account)
    }

    func addFromOTPAuthURI(_ uriString: String) throws {
        let parsed = try uriParser.parse(uriString)
        try keychain.saveSecret(parsed.secretData, for: parsed.account.id)
        accounts.append(parsed.account)
        saveAccounts()
        refreshCode(for: parsed.account)
    }

    func updateAccount(_ updated: AccountModel) {
        guard let index = accounts.firstIndex(where: { $0.id == updated.id }) else { return }
        var modified = updated
        modified.updatedAt = Date()
        accounts[index] = modified
        saveAccounts()
        refreshCode(for: modified)
    }

    func deleteAccount(_ account: AccountModel) {
        try? keychain.deleteSecret(for: account.id)
        accounts.removeAll { $0.id == account.id }
        codes.removeValue(forKey: account.id)
        saveAccounts()
    }

    func exportEncryptedBackup(password: String) throws -> Data {
        let entries: [BackupEntry] = try accounts.map { account in
            let secret = try keychain.loadSecret(for: account.id)
            return BackupEntry(account: account, secretBase64: secret.base64EncodedString())
        }
        return try backupService.createEncryptedBackup(entries: entries, password: password)
    }

    func restoreEncryptedBackup(data: Data, password: String) throws -> Int {
        let entries = try backupService.decryptBackup(data: data, password: password)
        var restoredCount = 0

        for entry in entries {
            guard let secretData = Data(base64Encoded: entry.secretBase64) else { continue }
            if let existingIndex = accounts.firstIndex(where: { $0.id == entry.account.id }) {
                accounts[existingIndex] = entry.account
            } else {
                accounts.append(entry.account)
            }
            try keychain.saveSecret(secretData, for: entry.account.id)
            restoredCount += 1
        }

        saveAccounts()
        refreshAllCodes()
        return restoredCount
    }

    func refreshAllCodes(at date: Date = Date()) {
        for account in accounts {
            refreshCode(for: account, at: date)
        }
    }

    private func refreshCode(for account: AccountModel, at date: Date = Date()) {
        do {
            let secret = try keychain.loadSecret(for: account.id)
            codes[account.id] = try totpService.generateCodeState(for: account, secretData: secret, at: date)
        } catch {
            codes[account.id] = TOTPCodeState(
                code: String(repeating: "0", count: account.digits.rawValue),
                remainingSeconds: totpService.remainingSeconds(at: date, period: account.period),
                period: account.period
            )
        }
    }

    private func startTicker() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                self?.refreshAllCodes(at: Date())
            }
        }
    }

    private func loadAccounts() {
        guard FileManager.default.fileExists(atPath: metadataURL.path) else { return }
        do {
            let data = try Data(contentsOf: metadataURL)
            accounts = try JSONDecoder().decode([AccountModel].self, from: data)
        } catch {
            errorMessage = "Failed to load saved accounts."
        }
    }

    private func saveAccounts() {
        do {
            let data = try JSONEncoder().encode(accounts)
            try data.write(to: metadataURL, options: [.atomic, .completeFileProtection])
        } catch {
            errorMessage = "Failed to save accounts."
        }
    }
}
