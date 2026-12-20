import SwiftUI

@main
struct AuthenticatorBlueApp: App {
    @Environment(\.scenePhase) private var scenePhase

    @State private var store = AccountStore()
    @State private var authService = BiometricAuthService()
    @AppStorage("AuthenticatorBlue.themeMode") private var themeModeRaw = AppThemeMode.dark.rawValue

    private var themeModeBinding: Binding<AppThemeMode> {
        Binding(
            get: { AppThemeMode(rawValue: themeModeRaw) ?? .dark },
            set: { themeModeRaw = $0.rawValue }
        )
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabView(
                    store: store,
                    authService: authService,
                    themeMode: themeModeBinding
                )

                // Hide sensitive codes in app switcher or when Face ID lock is active
                if authService.isLocked {
                    LockScreenView(authService: authService)
                        .transition(.opacity)
                } else if scenePhase != .active {
                    BlueTheme.backgroundGradient(for: .dark)
                        .ignoresSafeArea()
                        .overlay {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 54))
                                .foregroundStyle(BlueTheme.secondaryBlue)
                        }
                }
            }
            .preferredColorScheme(themeModeBinding.wrappedValue.colorScheme)
            .onChange(of: scenePhase) { _, newPhase in
                authService.handleScenePhaseChange(newPhase)
            }
        }
    }
}
