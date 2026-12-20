import Foundation
import Testing
@testable import AuthenticatorBlueCore

@Suite("AuthenticatorBlueCore Tests")
struct AuthenticatorBlueCoreTests {
    // MARK: - AccountModel & TOTPService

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

        let atTenSecondsIn = Date(timeIntervalSince1970: 1_700_000_020) // % 30 == 10
        #expect(service.remainingSeconds(at: atTenSecondsIn, period: 30) == 20)

        let atBoundary = Date(timeIntervalSince1970: 1_700_000_040) // % 30 == 0
        #expect(service.remainingSeconds(at: atBoundary, period: 30) == 30)
    }

    // MARK: - Base32Decoder (RFC 4648)

    @Test("Base32Decoder decodes RFC 4648 test vectors and ignores spaces/hyphens")
    func base32Decoding() throws {
        let decoder = Base32Decoder()

        #expect(try decoder.decode("MZXW6YTBOI======") == Data("foobar".utf8))
        #expect(try decoder.decode("mzxw 6ytb-oi") == Data("foobar".utf8))
        #expect(try decoder.decode("JBSWY3DPEHPK3PXP") == Data("Hello!\u{00DE}\u{00AD}\u{00BE}\u{00EF}".utf8))

        #expect(throws: Base32DecoderError.emptyInput) {
            try decoder.decode("   ")
        }
        #expect(throws: Base32DecoderError.invalidCharacter("1")) {
            try decoder.decode("JBSWY3DP1111")
        }
    }

    // MARK: - RFC 6238 Appendix B Test Vectors

    @Test("OTPGenerator matches official RFC 6238 Appendix B test vectors")
    func rfc6238TestVectors() throws {
        let generator = OTPGenerator()

        let sha1Secret = Data("12345678901234567890".utf8)
        let sha256Secret = Data("12345678901234567890123456789012".utf8)
        let sha512Secret = Data("1234567890123456789012345678901234567890123456789012345678901234".utf8)

        let vectors: [(TimeInterval, OTPAlgorithm, Data, String)] = [
            (59, .sha1, sha1Secret, "94287082"),
            (59, .sha256, sha256Secret, "46119246"),
            (59, .sha512, sha512Secret, "90693936"),

            (1_111_111_109, .sha1, sha1Secret, "07081804"),
            (1_111_111_109, .sha256, sha256Secret, "68084774"),
            (1_111_111_109, .sha512, sha512Secret, "25091201"),

            (1_111_111_111, .sha1, sha1Secret, "14050471"),
            (1_111_111_111, .sha256, sha256Secret, "67062674"),
            (1_111_111_111, .sha512, sha512Secret, "99943326"),

            (1_234_567_890, .sha1, sha1Secret, "89005924"),
            (1_234_567_890, .sha256, sha256Secret, "91819424"),
            (1_234_567_890, .sha512, sha512Secret, "93441116"),

            (2_000_000_000, .sha1, sha1Secret, "69279037"),
            (2_000_000_000, .sha256, sha256Secret, "90698825"),
            (2_000_000_000, .sha512, sha512Secret, "38618901"),

            (20_000_000_000, .sha1, sha1Secret, "65353130"),
            (20_000_000_000, .sha256, sha256Secret, "77737706"),
            (20_000_000_000, .sha512, sha512Secret, "47863826")
        ]

        for (timestamp, algorithm, secret, expected) in vectors {
            let code = try generator.generateTOTP(
                secret: secret,
                timestamp: timestamp,
                period: 30,
                digits: .eight,
                algorithm: algorithm
            )
            #expect(code == expected)
        }
    }

    // MARK: - OTPAuthURIParser

    @Test("OTPAuthURIParser parses standard otpauth://totp URIs")
    func otpAuthURIParsing() throws {
        let parser = OTPAuthURIParser()
        let uri = "otpauth://totp/GitHub:you%40example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub&algorithm=SHA256&digits=8&period=60"

        let parsed = try parser.parse(uri)
        #expect(parsed.account.issuer == "GitHub")
        #expect(parsed.account.accountName == "you@example.com")
        #expect(parsed.account.algorithm == .sha256)
        #expect(parsed.account.digits == .eight)
        #expect(parsed.account.period == 60)
        #expect(parsed.base32Secret == "JBSWY3DPEHPK3PXP")
    }
}
