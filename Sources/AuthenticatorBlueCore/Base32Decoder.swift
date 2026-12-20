import Foundation

/// Errors thrown during Base32 secret decoding.
public enum Base32DecoderError: Error, Equatable, Sendable {
    case emptyInput
    case invalidCharacter(Character)
    case invalidPadding
    case invalidLength
}

/// RFC 4648 Base32 decoder for OTP provisioning secrets.
public struct Base32Decoder: Sendable {
    private static let alphabet: [Character: UInt8] = {
        let chars = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var map: [Character: UInt8] = [:]
        for (index, char) in chars.enumerated() {
            map[char] = UInt8(index)
        }
        return map
    }()

    public init() {}

    /// Decodes a Base32-encoded string into raw secret bytes.
    ///
    /// Ignores spaces and hyphens, normalizes to uppercase, and validates RFC 4648 padding.
    public func decode(_ input: String) throws -> Data {
        let cleaned = input
            .uppercased()
            .filter { !$0.isWhitespace && $0 != "-" }

        guard !cleaned.isEmpty else {
            throw Base32DecoderError.emptyInput
        }

        var unpadded = cleaned
        var paddingCount = 0
        while unpadded.last == "=" {
            unpadded.removeLast()
            paddingCount += 1
        }

        if unpadded.contains("=") {
            throw Base32DecoderError.invalidPadding
        }

        if paddingCount > 0 {
            let validPaddingCounts = [0, 1, 3, 4, 6]
            guard cleaned.count % 8 == 0, validPaddingCounts.contains(paddingCount) else {
                throw Base32DecoderError.invalidPadding
            }
        }

        // RFC 4648: valid unpadded lengths mod 8 are 0, 2, 4, 5, 7
        let remainder = unpadded.count % 8
        if remainder == 1 || remainder == 3 || remainder == 6 {
            throw Base32DecoderError.invalidLength
        }

        guard !unpadded.isEmpty else {
            throw Base32DecoderError.emptyInput
        }

        var output = Data()
        output.reserveCapacity((unpadded.count * 5) / 8)

        var buffer: UInt32 = 0
        var bitsLeft = 0

        for char in unpadded {
            guard let value = Self.alphabet[char] else {
                throw Base32DecoderError.invalidCharacter(char)
            }
            buffer = (buffer << 5) | UInt32(value)
            bitsLeft += 5

            if bitsLeft >= 8 {
                bitsLeft -= 8
                let byte = UInt8((buffer >> bitsLeft) & 0xFF)
                output.append(byte)
            }
        }

        return output
    }
}
