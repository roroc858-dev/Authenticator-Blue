# Authenticator Blue

A local-only, privacy-first native iOS authenticator application built with Swift 6 and SwiftUI (iOS 26+ Liquid Glass).

## Project Structure

- `Package.swift` — Swift Package Manager manifest for `AuthenticatorBlueCore`.
- `Sources/AuthenticatorBlueCore/` — Cross-platform Swift 6 authentication engine and domain models (buildable and testable on Windows, macOS, and Linux).
- `Tests/AuthenticatorBlueCoreTests/` — Unit tests for `AuthenticatorBlueCore`.
- `iOS/AuthenticatorBlue/` — Native iOS 26+ app target (SwiftUI, Liquid Glass, Keychain, Face ID, Camera QR scanning). Built and run in Xcode on macOS.

## Development on Windows

Only `AuthenticatorBlueCore` and `AuthenticatorBlueCoreTests` are built and tested on Windows using the Swift toolchain:

```powershell
swift build
swift test
```

Apple-specific frameworks (`SwiftUI`, `Security`/Keychain, `LocalAuthentication`/Face ID, `AVFoundation`/Camera, `CryptoKit`) live exclusively under `iOS/AuthenticatorBlue/` and must be compiled and verified in Xcode on macOS.
