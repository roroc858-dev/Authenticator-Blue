import Foundation

/// Errors thrown during OTP code generation.
public enum OTPGeneratorError: Error, Equatable, Sendable {
    case emptySecret
    case invalidPeriod
    case unsupportedConfiguration
}

/// Generates RFC 4226 (HOTP) and RFC 6238 (TOTP) one-time passwords
/// using pure-Swift SHA-1, SHA-256, SHA-512, and HMAC (RFC 2104).
public struct OTPGenerator: Sendable {
    public init() {}

    /// Generates a zero-padded TOTP string for the given parameters.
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

        let counter = UInt64(floor(timestamp / Double(period)))
        return try generateHOTP(
            secret: secret,
            counter: counter,
            digits: digits,
            algorithm: algorithm
        )
    }

    /// Generates a zero-padded HOTP string for a 64-bit counter.
    public func generateHOTP(
        secret: Data,
        counter: UInt64,
        digits: OTPDigits = .six,
        algorithm: OTPAlgorithm = .sha1
    ) throws -> String {
        guard !secret.isEmpty else {
            throw OTPGeneratorError.emptySecret
        }

        var bigEndianCounter = counter.bigEndian
        let counterData = withUnsafeBytes(of: &bigEndianCounter) { Data($0) }

        let hmac = Self.hmac(key: secret, message: counterData, algorithm: algorithm)
        let offset = Int(hmac[hmac.count - 1] & 0x0F)

        let truncatedHash = (UInt32(hmac[offset] & 0x7F) << 24)
            | (UInt32(hmac[offset + 1]) << 16)
            | (UInt32(hmac[offset + 2]) << 8)
            | UInt32(hmac[offset + 3])

        let modulo: UInt32 = digits == .six ? 1_000_000 : 100_000_000
        let codeValue = truncatedHash % modulo
        return String(format: "%0\(digits.rawValue)u", codeValue)
    }

    // MARK: - Pure-Swift HMAC & SHA (Cross-Platform)

    static func hmac(key: Data, message: Data, algorithm: OTPAlgorithm) -> Data {
        let blockSize: Int
        switch algorithm {
        case .sha1, .sha256:
            blockSize = 64
        case .sha512:
            blockSize = 128
        }

        var normalizedKey = key.count > blockSize ? hash(key, algorithm: algorithm) : key
        if normalizedKey.count < blockSize {
            normalizedKey.append(Data(repeating: 0, count: blockSize - normalizedKey.count))
        }

        var innerPad = Data(count: blockSize)
        var outerPad = Data(count: blockSize)
        for i in 0..<blockSize {
            innerPad[i] = normalizedKey[i] ^ 0x36
            outerPad[i] = normalizedKey[i] ^ 0x5C
        }

        var innerInput = innerPad
        innerInput.append(message)
        let innerHash = hash(innerInput, algorithm: algorithm)

        var outerInput = outerPad
        outerInput.append(innerHash)
        return hash(outerInput, algorithm: algorithm)
    }

    static func hash(_ data: Data, algorithm: OTPAlgorithm) -> Data {
        switch algorithm {
        case .sha1:
            return sha1(data)
        case .sha256:
            return sha256(data)
        case .sha512:
            return sha512(data)
        }
    }

    // MARK: - SHA-1 (RFC 3174)

    private static func sha1(_ data: Data) -> Data {
        var message = [UInt8](data)
        let bitLength = UInt64(message.count) * 8

        message.append(0x80)
        while (message.count % 64) != 56 {
            message.append(0x00)
        }
        for shift in stride(from: 56, through: 0, by: -8) {
            message.append(UInt8((bitLength >> shift) & 0xFF))
        }

        var h0: UInt32 = 0x67452301
        var h1: UInt32 = 0xEFCDAB89
        var h2: UInt32 = 0x98BADCFE
        var h3: UInt32 = 0x10325476
        var h4: UInt32 = 0xC3D2E1F0

        var w = [UInt32](repeating: 0, count: 80)

        for chunkStart in stride(from: 0, to: message.count, by: 64) {
            for i in 0..<16 {
                let idx = chunkStart + i * 4
                w[i] = (UInt32(message[idx]) << 24)
                    | (UInt32(message[idx + 1]) << 16)
                    | (UInt32(message[idx + 2]) << 8)
                    | UInt32(message[idx + 3])
            }
            for i in 16..<80 {
                w[i] = rotateLeft(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], by: 1)
            }

            var a = h0
            var b = h1
            var c = h2
            var d = h3
            var e = h4

            for i in 0..<80 {
                let f: UInt32
                let k: UInt32
                switch i {
                case 0..<20:
                    f = (b & c) | ((~b) & d)
                    k = 0x5A827999
                case 20..<40:
                    f = b ^ c ^ d
                    k = 0x6ED9EBA1
                case 40..<60:
                    f = (b & c) | (b & d) | (c & d)
                    k = 0x8F1BBCDC
                default:
                    f = b ^ c ^ d
                    k = 0xCA62C1D6
                }

                let temp = rotateLeft(a, by: 5) &+ f &+ e &+ k &+ w[i]
                e = d
                d = c
                c = rotateLeft(b, by: 30)
                b = a
                a = temp
            }

            h0 = h0 &+ a
            h1 = h1 &+ b
            h2 = h2 &+ c
            h3 = h3 &+ d
            h4 = h4 &+ e
        }

        return packUInt32s([h0, h1, h2, h3, h4])
    }

    // MARK: - SHA-256 (FIPS 180-4)

    private static let sha256K: [UInt32] = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
    ]

    private static func sha256(_ data: Data) -> Data {
        var message = [UInt8](data)
        let bitLength = UInt64(message.count) * 8

        message.append(0x80)
        while (message.count % 64) != 56 {
            message.append(0x00)
        }
        for shift in stride(from: 56, through: 0, by: -8) {
            message.append(UInt8((bitLength >> shift) & 0xFF))
        }

        var h: [UInt32] = [
            0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
            0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
        ]

        var w = [UInt32](repeating: 0, count: 64)

        for chunkStart in stride(from: 0, to: message.count, by: 64) {
            for i in 0..<16 {
                let idx = chunkStart + i * 4
                w[i] = (UInt32(message[idx]) << 24)
                    | (UInt32(message[idx + 1]) << 16)
                    | (UInt32(message[idx + 2]) << 8)
                    | UInt32(message[idx + 3])
            }
            for i in 16..<64 {
                let s0 = rotateRight(w[i - 15], by: 7) ^ rotateRight(w[i - 15], by: 18) ^ (w[i - 15] >> 3)
                let s1 = rotateRight(w[i - 2], by: 17) ^ rotateRight(w[i - 2], by: 19) ^ (w[i - 2] >> 10)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }

            var a = h[0], b = h[1], c = h[2], d = h[3]
            var e = h[4], f = h[5], g = h[6], hh = h[7]

            for i in 0..<64 {
                let s1 = rotateRight(e, by: 6) ^ rotateRight(e, by: 11) ^ rotateRight(e, by: 25)
                let ch = (e & f) ^ ((~e) & g)
                let temp1 = hh &+ s1 &+ ch &+ sha256K[i] &+ w[i]
                let s0 = rotateRight(a, by: 2) ^ rotateRight(a, by: 13) ^ rotateRight(a, by: 22)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = s0 &+ maj

                hh = g
                g = f
                f = e
                e = d &+ temp1
                d = c
                c = b
                b = a
                a = temp1 &+ temp2
            }

            h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d
            h[4] = h[4] &+ e; h[5] = h[5] &+ f; h[6] = h[6] &+ g; h[7] = h[7] &+ hh
        }

        return packUInt32s(h)
    }

    // MARK: - SHA-512 (FIPS 180-4)

    private static let sha512K: [UInt64] = [
        0x428a2f98d728ae22, 0x7137449123ef65cd, 0xb5c0fbcfec4d3b2f, 0xe9b5dba58189dbbc,
        0x3956c25bf348b538, 0x59f111f1b605d019, 0x923f82a4af194f9b, 0xab1c5ed5da6d8118,
        0xd807aa98a3030242, 0x12835b0145706fbe, 0x243185be4ee4b28c, 0x550c7dc3d5ffb4e2,
        0x72be5d74f27b896f, 0x80deb1fe3b1696b1, 0x9bdc06a725c71235, 0xc19bf174cf692694,
        0xe49b69c19ef14ad2, 0xefbe4786384f25e3, 0x0fc19dc68b8cd5b5, 0x240ca1cc77ac9c65,
        0x2de92c6f592b0275, 0x4a7484aa6ea6e483, 0x5cb0a9dcbd41fbd4, 0x76f988da831153b5,
        0x983e5152ee66dfab, 0xa831c66d2db43210, 0xb00327c898fb213f, 0xbf597fc7beef0ee4,
        0xc6e00bf33da88fc2, 0xd5a79147930aa725, 0x06ca6351e003826f, 0x142929670a0e6e70,
        0x27b70a8546d22ffc, 0x2e1b21385c26c926, 0x4d2c6dfc5ac42aed, 0x53380d139d95b3df,
        0x650a73548baf63de, 0x766a0abb3c77b2a8, 0x81c2c92e47edaee6, 0x92722c851482353b,
        0xa2bfe8a14cf10364, 0xa81a664bbc423001, 0xc24b8b70d0f89791, 0xc76c51a30654be30,
        0xd192e819d6ef5218, 0xd69906245565a910, 0xf40e35855771202a, 0x106aa07032bbd1b8,
        0x19a4c116b8d2d0c8, 0x1e376c085141ab53, 0x2748774cdf8eeb99, 0x34b0bcb5e19b48a8,
        0x391c0cb3c5c95a63, 0x4ed8aa4ae3418acb, 0x5b9cca4f7763e373, 0x682e6ff3d6b2b8a3,
        0x748f82ee5defb2fc, 0x78a5636f43172f60, 0x84c87814a1f0ab72, 0x8cc702081a6439ec,
        0x90befffa23631e28, 0xa4506cebde82bde9, 0xbef9a3f7b2c67915, 0xc67178f2e372532b,
        0xca273eceea26619c, 0xd186b8c721c0c207, 0xeada7dd6cde0eb1e, 0xf57d4f7fee6ed178,
        0x06f067aa72176fba, 0x0a637dc5a2c898a6, 0x113f9804bef90dae, 0x1b710b35131c471b,
        0x28db77f523047d84, 0x32caab7b40c72493, 0x3c9ebe0a15c9bebc, 0x431d67c49c100d4c,
        0x4cc5d4becb3e42b6, 0x597f299cfc657e2a, 0x5fcb6fab3ad6faec, 0x6c44198c4a475817
    ]

    private static func sha512(_ data: Data) -> Data {
        var message = [UInt8](data)
        let bitLength = UInt64(message.count) * 8

        message.append(0x80)
        while (message.count % 128) != 112 {
            message.append(0x00)
        }
        // 128-bit big-endian length (high 64 bits are 0 for practical message sizes)
        message.append(contentsOf: [UInt8](repeating: 0, count: 8))
        for shift in stride(from: 56, through: 0, by: -8) {
            message.append(UInt8((bitLength >> shift) & 0xFF))
        }

        var h: [UInt64] = [
            0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1,
            0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179
        ]

        var w = [UInt64](repeating: 0, count: 80)

        for chunkStart in stride(from: 0, to: message.count, by: 128) {
            for i in 0..<16 {
                let idx = chunkStart + i * 8
                w[i] = (UInt64(message[idx]) << 56)
                    | (UInt64(message[idx + 1]) << 48)
                    | (UInt64(message[idx + 2]) << 40)
                    | (UInt64(message[idx + 3]) << 32)
                    | (UInt64(message[idx + 4]) << 24)
                    | (UInt64(message[idx + 5]) << 16)
                    | (UInt64(message[idx + 6]) << 8)
                    | UInt64(message[idx + 7])
            }
            for i in 16..<80 {
                let s0 = rotateRight(w[i - 15], by: 1) ^ rotateRight(w[i - 15], by: 8) ^ (w[i - 15] >> 7)
                let s1 = rotateRight(w[i - 2], by: 19) ^ rotateRight(w[i - 2], by: 61) ^ (w[i - 2] >> 6)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }

            var a = h[0], b = h[1], c = h[2], d = h[3]
            var e = h[4], f = h[5], g = h[6], hh = h[7]

            for i in 0..<80 {
                let s1 = rotateRight(e, by: 14) ^ rotateRight(e, by: 18) ^ rotateRight(e, by: 41)
                let ch = (e & f) ^ ((~e) & g)
                let temp1 = hh &+ s1 &+ ch &+ sha512K[i] &+ w[i]
                let s0 = rotateRight(a, by: 28) ^ rotateRight(a, by: 34) ^ rotateRight(a, by: 39)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = s0 &+ maj

                hh = g
                g = f
                f = e
                e = d &+ temp1
                d = c
                c = b
                b = a
                a = temp1 &+ temp2
            }

            h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d
            h[4] = h[4] &+ e; h[5] = h[5] &+ f; h[6] = h[6] &+ g; h[7] = h[7] &+ hh
        }

        return packUInt64s(h)
    }

    // MARK: - Bit Helpers

    private static func rotateLeft(_ value: UInt32, by bits: UInt32) -> UInt32 {
        (value << bits) | (value >> (32 - bits))
    }

    private static func rotateRight(_ value: UInt32, by bits: UInt32) -> UInt32 {
        (value >> bits) | (value << (32 - bits))
    }

    private static func rotateRight(_ value: UInt64, by bits: UInt64) -> UInt64 {
        (value >> bits) | (value << (64 - bits))
    }

    private static func packUInt32s(_ words: [UInt32]) -> Data {
        var data = Data(capacity: words.count * 4)
        for word in words {
            for shift in stride(from: 24, through: 0, by: -8) {
                data.append(UInt8((word >> shift) & 0xFF))
            }
        }
        return data
    }

    private static func packUInt64s(_ words: [UInt64]) -> Data {
        var data = Data(capacity: words.count * 8)
        for word in words {
            for shift in stride(from: 56, through: 0, by: -8) {
                data.append(UInt8((word >> shift) & 0xFF))
            }
        }
        return data
    }
}
