import SwiftUI

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    let authService: BiometricAuthService
    @Binding var themeMode: AppThemeMode

    @State private var showAbout = false
    @State private var showPrivacy = false

    var body: some View {
        NavigationStack {
            ZStack {
                BlueTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        securitySection
                        appearanceSection
                        aboutSection
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showAbout) {
                aboutSheet
            }
            .sheet(isPresented: $showPrivacy) {
                privacySheet
            }
        }
    }

    private var securitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Security")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            VStack(spacing: 14) {
                Toggle(isOn: Binding(
                    get: { authService.isFaceIDEnabled },
                    set: { authService.isFaceIDEnabled = $0 }
                )) {
                    Label("\(authService.biometricTypeLabel) Lock", systemImage: "faceid")
                }

                if authService.isFaceIDEnabled {
                    Divider()
                    HStack {
                        Label("Auto-Lock", systemImage: "timer")
                        Spacer()
                        Picker("Auto-Lock", selection: Binding(
                            get: { authService.autoLockTimeout },
                            set: { authService.autoLockTimeout = $0 }
                        )) {
                            ForEach(AutoLockTimeout.allCases) { timeout in
                                Text(timeout.rawValue).tag(timeout)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 20)
        }
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Appearance")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                HStack {
                    Label("Theme", systemImage: "moon.stars.fill")
                    Spacer()
                    Picker("Theme", selection: $themeMode) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 190)
                }
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 20)
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("About")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                Button {
                    showAbout = true
                } label: {
                    HStack {
                        Label("About Authenticator Blue", systemImage: "info.circle")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                }
                .buttonStyle(.plain)

                Divider()
                    .padding(.horizontal, 16)

                Button {
                    showPrivacy = true
                } label: {
                    HStack {
                        Label("Privacy Information", systemImage: "hand.raised.fill")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                }
                .buttonStyle(.plain)
            }
            .liquidGlassCard(cornerRadius: 20)
        }
    }

    private var aboutSheet: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(BlueTheme.secondaryBlue)

                Text("Authenticator Blue")
                    .font(.title2.weight(.bold))
                Text("Version 1.0.0")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 10) {
                    Label("100% Local Storage (Keychain)", systemImage: "checkmark.circle.fill")
                    Label("RFC 6238 TOTP (SHA-1, SHA-256, SHA-512)", systemImage: "checkmark.circle.fill")
                    Label("Face ID & Auto-Lock Protection", systemImage: "checkmark.circle.fill")
                    Label("AES-256-GCM Encrypted Backup", systemImage: "checkmark.circle.fill")
                }
                .font(.subheadline)
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .liquidGlassCard(cornerRadius: 20)

                Spacer()
            }
            .padding(24)
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showAbout = false }
                }
            }
        }
    }

    private var privacySheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Privacy First, By Design")
                        .font(.title3.weight(.bold))

                    Text("Authenticator Blue operates completely offline for authentication. Your TOTP secret keys are stored exclusively in Apple Keychain on your device and are never transmitted to any server.")
                    Text("No analytics, tracking SDKs, or telemetry are included in this application. Encrypted backups are created locally using a password you choose and are never uploaded unless you explicitly save them to a cloud folder such as iCloud Drive.")
                }
                .font(.subheadline)
                .padding(24)
            }
            .navigationTitle("Privacy Information")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showPrivacy = false }
                }
            }
        }
    }
}
