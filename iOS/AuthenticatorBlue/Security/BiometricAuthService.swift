import Foundation
import LocalAuthentication
import Observation
import SwiftUI

enum AutoLockTimeout: String, CaseIterable, Identifiable, Codable, Sendable {
    case immediate = "Immediately"
    case oneMinute = "After 1 Minute"
    case fiveMinutes = "After 5 Minutes"
    case never = "Never"

    var id: String { rawValue }

    var seconds: TimeInterval? {
        switch self {
        case .immediate: return 0
        case .oneMinute: return 60
        case .fiveMinutes: return 300
        case .never: return nil
        }
    }
}

@MainActor
@Observable
final class BiometricAuthService {
    private static let enabledKey = "AuthenticatorBlue.faceIDEnabled"
    private static let timeoutKey = "AuthenticatorBlue.autoLockTimeout"

    var isFaceIDEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isFaceIDEnabled, forKey: Self.enabledKey)
            if !isFaceIDEnabled {
                isLocked = false
            }
        }
    }

    var autoLockTimeout: AutoLockTimeout {
        didSet {
            UserDefaults.standard.set(autoLockTimeout.rawValue, forKey: Self.timeoutKey)
        }
    }

    var isLocked: Bool
    var isAuthenticating = false
    var authError: String?

    private var backgroundedAt: Date?

    init() {
        let enabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        let savedTimeoutRaw = UserDefaults.standard.string(forKey: Self.timeoutKey) ?? AutoLockTimeout.oneMinute.rawValue
        let timeout = AutoLockTimeout(rawValue: savedTimeoutRaw) ?? .oneMinute

        self.isFaceIDEnabled = enabled
        self.autoLockTimeout = timeout
        self.isLocked = enabled
    }

    var biometricTypeLabel: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "Passcode"
        }
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Passcode"
        }
    }

    func authenticate() async {
        guard isFaceIDEnabled, !isAuthenticating else { return }
        isAuthenticating = true
        authError = nil
        defer { isAuthenticating = false }

        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            authError = error?.localizedDescription ?? "Device authentication is unavailable."
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Unlock Authenticator Blue to view your verification codes."
            )
            if success {
                isLocked = false
                backgroundedAt = nil
            }
        } catch {
            authError = error.localizedDescription
        }
    }

    func handleScenePhaseChange(_ phase: ScenePhase) {
        guard isFaceIDEnabled else { return }

        switch phase {
        case .background:
            backgroundedAt = Date()
            if autoLockTimeout == .immediate {
                isLocked = true
            }
        case .active:
            if let backgroundedAt, let timeoutSeconds = autoLockTimeout.seconds {
                if Date().timeIntervalSince(backgroundedAt) >= timeoutSeconds {
                    isLocked = true
                }
            }
            self.backgroundedAt = nil
        case .inactive:
            break
        @unknown default:
            break
        }
    }
}
