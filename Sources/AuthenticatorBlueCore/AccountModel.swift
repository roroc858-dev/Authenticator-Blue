import Foundation

/// Supported HMAC hash algorithms for TOTP generation (RFC 6238).
public enum OTPAlgorithm: String, CaseIterable, Codable, Sendable, Hashable {
    case sha1 = "SHA1"
    case sha256 = "SHA256"
    case sha512 = "SHA512"
}

/// Supported verification code digit lengths.
public enum OTPDigits: Int, CaseIterable, Codable, Sendable, Hashable {
    case six = 6
    case eight = 8
}

/// Metadata representing a single authenticator account.
///
/// Secret keys are intentionally excluded from this model so that account
/// metadata can be stored separately from Keychain-protected secrets.
public struct AccountModel: Identifiable, Codable, Sendable, Hashable {
    public static let defaultPeriod: Int = 30

    public let id: UUID
    public var issuer: String
    public var accountName: String
    public var algorithm: OTPAlgorithm
    public var digits: OTPDigits
    public var period: Int
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        issuer: String,
        accountName: String,
        algorithm: OTPAlgorithm = .sha1,
        digits: OTPDigits = .six,
        period: Int = AccountModel.defaultPeriod,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.issuer = issuer
        self.accountName = accountName
        self.algorithm = algorithm
        self.digits = digits
        self.period = period > 0 ? period : AccountModel.defaultPeriod
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Display label combining issuer and account name.
    public var displayLabel: String {
        let trimmedIssuer = issuer.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAccount = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedIssuer.isEmpty {
            return trimmedAccount
        }
        if trimmedAccount.isEmpty {
            return trimmedIssuer
        }
        return "\(trimmedIssuer) (\(trimmedAccount))"
    }
}
