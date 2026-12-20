import Foundation

/// Errors thrown when parsing an `otpauth://` provisioning URI.
public enum OTPAuthURIError: Error, Equatable, Sendable {
    case invalidURL
    case unsupportedScheme
    case unsupportedType
    case missingSecret
    case invalidAlgorithm
    case invalidDigits
    case invalidPeriod
}

/// Parsed result of an `otpauth://totp/...` provisioning URI.
public struct ParsedOTPAuthURI: Equatable, Sendable {
    public let account: AccountModel
    public let base32Secret: String

    public init(account: AccountModel, base32Secret: String) {
        self.account = account
        self.base32Secret = base32Secret
    }
}

/// Parses standard `otpauth://totp/` URIs into account metadata and a Base32 secret.
///
/// Full URI parsing will be implemented in Stage 5.
public struct OTPAuthURIParser: Sendable {
    public init() {}

    public func parse(_ uriString: String) throws -> ParsedOTPAuthURI {
        throw OTPAuthURIError.invalidURL
    }
}
