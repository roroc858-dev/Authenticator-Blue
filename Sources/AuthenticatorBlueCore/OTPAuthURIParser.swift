import Foundation

/// Errors thrown when parsing an `otpauth://` provisioning URI.
public enum OTPAuthURIError: Error, Equatable, Sendable {
    case invalidURL
    case unsupportedScheme
    case unsupportedType
    case missingSecret
    case invalidSecret
    case invalidAlgorithm
    case invalidDigits
    case invalidPeriod
}

/// Parsed result of an `otpauth://totp/...` provisioning URI.
public struct ParsedOTPAuthURI: Equatable, Sendable {
    public let account: AccountModel
    public let base32Secret: String
    public let secretData: Data

    public init(account: AccountModel, base32Secret: String, secretData: Data) {
        self.account = account
        self.base32Secret = base32Secret
        self.secretData = secretData
    }
}

/// Parses standard `otpauth://totp/` URIs into account metadata and decoded secret bytes.
public struct OTPAuthURIParser: Sendable {
    private let decoder: Base32Decoder

    public init(decoder: Base32Decoder = Base32Decoder()) {
        self.decoder = decoder
    }

    public func parse(_ uriString: String) throws -> ParsedOTPAuthURI {
        let trimmed = uriString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed) else {
            throw OTPAuthURIError.invalidURL
        }

        guard let scheme = components.scheme?.lowercased(), scheme == "otpauth" else {
            throw OTPAuthURIError.unsupportedScheme
        }

        guard let type = components.host?.lowercased(), type == "totp" else {
            throw OTPAuthURIError.unsupportedType
        }

        let queryItems = components.queryItems ?? []
        func queryValue(_ name: String) -> String? {
            queryItems.first { $0.name.lowercased() == name.lowercased() }?.value
        }

        guard let rawSecret = queryValue("secret")?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawSecret.isEmpty else {
            throw OTPAuthURIError.missingSecret
        }

        let secretData: Data
        do {
            secretData = try decoder.decode(rawSecret)
        } catch {
            throw OTPAuthURIError.invalidSecret
        }

        let algorithm: OTPAlgorithm
        if let algString = queryValue("algorithm")?.uppercased(), !algString.isEmpty {
            guard let parsedAlg = OTPAlgorithm(rawValue: algString) else {
                throw OTPAuthURIError.invalidAlgorithm
            }
            algorithm = parsedAlg
        } else {
            algorithm = .sha1
        }

        let digits: OTPDigits
        if let digitsString = queryValue("digits"), !digitsString.isEmpty {
            guard let digitsInt = Int(digitsString), let parsedDigits = OTPDigits(rawValue: digitsInt) else {
                throw OTPAuthURIError.invalidDigits
            }
            digits = parsedDigits
        } else {
            digits = .six
        }

        let period: Int
        if let periodString = queryValue("period"), !periodString.isEmpty {
            guard let parsedPeriod = Int(periodString), parsedPeriod > 0 else {
                throw OTPAuthURIError.invalidPeriod
            }
            period = parsedPeriod
        } else {
            period = AccountModel.defaultPeriod
        }

        // Label format: "/Issuer:AccountName" or "/AccountName"
        let rawPath = components.path.hasPrefix("/") ? String(components.path.dropFirst()) : components.path
        let labelIssuer: String
        let accountName: String
        if let colonIndex = rawPath.firstIndex(of: ":") {
            labelIssuer = String(rawPath[..<colonIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
            accountName = String(rawPath[rawPath.index(after: colonIndex)...]).trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            labelIssuer = ""
            accountName = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let queryIssuer = queryValue("issuer")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resolvedIssuer = !queryIssuer.isEmpty ? queryIssuer : labelIssuer

        let account = AccountModel(
            issuer: resolvedIssuer,
            accountName: accountName,
            algorithm: algorithm,
            digits: digits,
            period: period
        )

        return ParsedOTPAuthURI(
            account: account,
            base32Secret: rawSecret.uppercased().filter { !$0.isWhitespace && $0 != "-" },
            secretData: secretData
        )
    }
}
