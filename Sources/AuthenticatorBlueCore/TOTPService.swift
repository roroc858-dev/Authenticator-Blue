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
}

/// Coordinates TOTP code generation and countdown calculations for accounts.
///
/// Full TOTP generation will be wired up in Stage 2.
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
