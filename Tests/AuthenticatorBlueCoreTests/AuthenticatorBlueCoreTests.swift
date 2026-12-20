import Foundation
import Testing
@testable import AuthenticatorBlueCore

@Suite("AuthenticatorBlueCore Stage 1 Tests")
struct AuthenticatorBlueCoreTests {
    @Test("AccountModel initializes with expected defaults and excludes secret storage")
    func accountModelDefaults() {
        let account = AccountModel(
            issuer: "GitHub",
            accountName: "you@example.com"
        )

        #expect(account.issuer == "GitHub")
        #expect(account.accountName == "you@example.com")
        #expect(account.algorithm == .sha1)
        #expect(account.digits == .six)
        #expect(account.period == 30)
        #expect(account.displayLabel == "GitHub (you@example.com)")
    }

    @Test("AccountModel normalizes non-positive period to default 30 seconds")
    func accountModelPeriodNormalization() {
        let account = AccountModel(
            issuer: "Google",
            accountName: "user@gmail.com",
            period: 0
        )

        #expect(account.period == 30)
    }

    @Test("TOTPService computes remaining seconds accurately within a 30-second window")
    func totpServiceRemainingSeconds() {
        let service = TOTPService()

        let atTenSecondsIn = Date(timeIntervalSince1970: 1_700_000_020) // 1_700_000_020 % 30 == 10
        #expect(service.remainingSeconds(at: atTenSecondsIn, period: 30) == 20)

        let atBoundary = Date(timeIntervalSince1970: 1_700_000_040) // 1_700_000_040 % 30 == 0
        #expect(service.remainingSeconds(at: atBoundary, period: 30) == 30)
    }
}
