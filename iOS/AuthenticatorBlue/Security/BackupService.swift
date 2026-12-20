import CryptoKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import AuthenticatorBlueCore

enum BackupError: LocalizedError {
    case weakPassword
    case invalidBackupFile
    case decryptionFailed

    var errorDescription: String? {
        switch self {
        case .weakPassword:
            return "Password must be at least 8 characters."
        case .invalidBackupFile:
            return "The selected file is not a valid Authenticator Blue backup."
        case .decryptionFailed:
            return "Incorrect password or corrupted backup file."
        }
    }
}

struct BackupEntry: Codable, Sendable {
    let account: AccountModel
    let secretBase64: String
}

struct BackupPayload: Codable, Sendable {
    let version: Int
    let exportedAt: Date
    let entries: [BackupEntry]
}

struct EncryptedBackupEnvelope: Codable, Sendable {
    let version: Int
    let saltBase64: String
    let iterations: Int
    let combinedCiphertextBase64: String
}

struct AuthenticatorBlueBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data] }

    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw BackupError.invalidBackupFile
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// Encrypts and decrypts local account backups using PBKDF2-HMAC-SHA256 + AES-256-GCM.
final class BackupService: Sendable {
    private static let iterations = 100_000
    private static let saltLength = 16

    func createEncryptedBackup(
        entries: [BackupEntry],
        password: String
    ) throws -> Data {
        guard password.count >= 8 else {
            throw BackupError.weakPassword
        }

        let payload = BackupPayload(version: 1, exportedAt: Date(), entries: entries)
        let plaintext = try JSONEncoder().encode(payload)

        var saltBytes = [UInt8](repeating: 0, count: Self.saltLength)
        let status = SecRandomCopyBytes(kSecRandomDefault, Self.saltLength, &saltBytes)
        guard status == errSecSuccess else {
            throw BackupError.invalidBackupFile
        }
        let salt = Data(saltBytes)

        let key = deriveKey(password: password, salt: salt, iterations: Self.iterations)
        let sealedBox = try AES.GCM.seal(plaintext, using: key)
        guard let combined = sealedBox.combined else {
            throw BackupError.invalidBackupFile
        }

        let envelope = EncryptedBackupEnvelope(
            version: 1,
            saltBase64: salt.base64EncodedString(),
            iterations: Self.iterations,
            combinedCiphertextBase64: combined.base64EncodedString()
        )

        return try JSONEncoder().encode(envelope)
    }

    func decryptBackup(data: Data, password: String) throws -> [BackupEntry] {
        guard let envelope = try? JSONDecoder().decode(EncryptedBackupEnvelope.self, from: data),
              let salt = Data(base64Encoded: envelope.saltBase64),
              let combined = Data(base64Encoded: envelope.combinedCiphertextBase64),
              envelope.iterations >= 10_000 else {
            throw BackupError.invalidBackupFile
        }

        let key = deriveKey(password: password, salt: salt, iterations: envelope.iterations)

        do {
            let sealedBox = try AES.GCM.SealedBox(combined: combined)
            let plaintext = try AES.GCM.open(sealedBox, using: key)
            let payload = try JSONDecoder().decode(BackupPayload.self, from: plaintext)
            return payload.entries
        } catch {
            throw BackupError.decryptionFailed
        }
    }

    // PBKDF2-HMAC-SHA256 (RFC 8018) using CryptoKit
    private func deriveKey(password: String, salt: Data, iterations: Int) -> SymmetricKey {
        let passwordKey = SymmetricKey(data: Data(password.utf8))
        var blockInput = salt
        blockInput.append(contentsOf: [0, 0, 0, 1]) // block index 1 (32-byte key fits in 1 SHA256 block)

        var u = Data(HMAC<SHA256>.authenticationCode(for: blockInput, using: passwordKey))
        var result = [UInt8](u)

        for _ in 1..<iterations {
            u = Data(HMAC<SHA256>.authenticationCode(for: u, using: passwordKey))
            for i in 0..<result.count {
                result[i] ^= u[i]
            }
        }

        return SymmetricKey(data: Data(result))
    }
}
