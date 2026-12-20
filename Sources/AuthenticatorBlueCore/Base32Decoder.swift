import Foundation

/// Errors thrown during Base32 secret decoding.
public enum Base32DecoderError: Error, Equatable, Sendable {
    case emptyInput
    case invalidCharacter(Character)
    case invalidPadding
    case invalidLength
}

/// RFC 4648 Base32 decoder for OTP provisioning secrets.
///
/// Implementation will be completed in Stage 2.
public struct Base32Decoder: Sendable {
    public init() {}

    /// Decodes a Base32-encoded string into raw secret bytes.
    public func decode(_ input: String) throws -> Data {
        throw Base32DecoderError.emptyInput
    }
}
