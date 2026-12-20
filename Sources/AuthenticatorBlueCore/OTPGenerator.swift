import Foundation

/// Errors thrown during OTP code generation.
public enum OTPGeneratorError: Error, Equatable, Sendable {
    case emptySecret
    case invalidPeriod
    case unsupportedConfiguration
}

/// Generates time-based or counter-based one-time passwords.
///
/// HMAC and RFC 4226 / RFC 6238 generation will be implemented in Stage 2.
public struct OTPGenerator: Sendable {
    public init() {}

    /// Generates a zero-padded OTP string for the given parameters.
    public func generateTOTP(
        secret: Data,
        timestamp: TimeInterval,
        period: Int = AccountModel.defaultPeriod,
        digits: OTPDigits = .six,
        algorithm: OTPAlgorithm = .sha1
    ) throws -> String {
        guard !secret.isEmpty else {
            throw OTPGeneratorError.emptySecret
        }
        guard period > 0 else {
            throw OTPGeneratorError.invalidPeriod
        }
        throw OTPGeneratorError.unsupportedConfiguration
    }
}
