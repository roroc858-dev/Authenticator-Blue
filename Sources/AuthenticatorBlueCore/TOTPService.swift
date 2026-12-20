import Foundation

/// Represents a generated TOTP code and its remaining validity window.
public struct TOTPCodeState: Equatable, Sendable {
    public let code: String
    public let remainingSeconds: Int
    public let period: Int
    public let progress: Double

    public init(code: String, remainingSeconds: Int, period: Int) {
        self.code = code
        self.remainingSeconds = remainingSeconds
        self.period = period
        self.progress = period > 0 ? Double(remainingSeconds) / Double(period) : 0
    }

    /// Formats a 6-digit (`123 456`) or 8-digit (`1234 5678`) code for display.
    public var formattedCode: String {
        let midpoint = code.count / 2
        guard midpoint > 0 else { return code }
        let index = code.index(code.startIndex, offsetBy: midpoint)
        return "\(code[..<index]) \(code[index...])"
    }
}

/// Coordinates TOTP code generation and countdown calculations for accounts.
public struct TOTPService: Sendable {
    private let decoder: Base32Decoder
    private let generator: OTPGenerator

    public init(
        decoder: Base32Decoder = Base32Decoder(),
        generator: OTPGenerator = OTPGenerator()
    ) {
        self.decoder = decoder
        self.generator = generator
    }

    /// Generates a `TOTPCodeState` from raw secret bytes for an account at the given date.
    public func generateCodeState(
        for account: AccountModel,
        secretData: Data,
        at date: Date = Date()
    ) throws -> TOTPCodeState {
        let code = try generator.generateTOTP(
            secret: secretData,
            timestamp: date.timeIntervalSince1970,
            period: account.period,
            digits: account.digits,
            algorithm: account.algorithm
        )
        let remaining = remainingSeconds(at: date, period: account.period)
        return TOTPCodeState(code: code, remainingSeconds: remaining, period: account.period)
    }

    /// Generates a `TOTPCodeState` directly from a Base32-encoded secret.
    public func generateCodeState(
        base32Secret: String,
        period: Int = AccountModel.defaultPeriod,
        digits: OTPDigits = .six,
        algorithm: OTPAlgorithm = .sha1,
        at date: Date = Date()
    ) throws -> TOTPCodeState {
        let secretData = try decoder.decode(base32Secret)
        let code = try generator.generateTOTP(
            secret: secretData,
            timestamp: date.timeIntervalSince1970,
            period: period,
            digits: digits,
            algorithm: algorithm
        )
        let remaining = remainingSeconds(at: date, period: period)
        return TOTPCodeState(code: code, remainingSeconds: remaining, period: period)
    }

    /// Computes remaining seconds in the current time step for a given period.
    public func remainingSeconds(
        at date: Date = Date(),
        period: Int = AccountModel.defaultPeriod
    ) -> Int {
        guard period > 0 else { return 0 }
        let elapsed = Int(floor(date.timeIntervalSince1970)) % period
        let normalizedElapsed = elapsed >= 0 ? elapsed : elapsed + period
        return period - normalizedElapsed
    }
}
