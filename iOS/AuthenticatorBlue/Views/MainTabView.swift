import SwiftUI

struct MainTabView: View {
    @Environment(\.colorScheme) private var colorScheme
    let store: AccountStore
    let authService: BiometricAuthService
    @Binding var themeMode: AppThemeMode

    var body: some View {
        TabView {
            HomeView(store: store)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            SecurityView(authService: authService)
                .tabItem {
                    Label("Security", systemImage: "checkmark.shield.fill")
                }

            BackupView(store: store)
                .tabItem {
                    Label("Backup", systemImage: "externaldrive.fill")
                }

            SettingsView(authService: authService, themeMode: $themeMode)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(MonoTheme.accent(for: colorScheme))
    }
}
