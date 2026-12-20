import SwiftUI

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    let authService: BiometricAuthService
    @Binding var themeMode: AppThemeMode

    @State private var showAbout = false
    @State private var showPrivacy = false
    @State private var copiedHandle = false

    var body: some View {
        NavigationStack {
            ZStack {
                MonoTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        securitySection
                        appearanceSection
                        developerSection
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
                    Label("Theme", systemImage: "circle.lefthalf.filled")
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

    private var developerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Developer")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    Image("DeveloperPhoto")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 58, height: 58)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(MonoTheme.accent(for: colorScheme).opacity(0.35), lineWidth: 1.5)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text("Sovann Rotha")
                                .font(.headline)
                            Text("By ShotDi")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(MonoTheme.invertedAccent(for: colorScheme))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(MonoTheme.accent(for: colorScheme), in: Capsule())
                        }
                        Text("iOS & Swift Developer")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }

                Divider()

                developerInfoRow(icon: "person.text.rectangle", label: "Name", value: "Sovann Rotha")
                developerInfoRow(icon: "sparkles", label: "Age", value: "15")
                developerInfoRow(icon: "calendar", label: "Date of Birth", value: "10/09/2011")
                developerInfoRow(icon: "mappin.and.ellipse", label: "Location", value: "Battambang, Cambodia")

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Social Media")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        socialButton(title: "YouTube", systemImage: "play.rectangle.fill", urlString: "https://www.youtube.com")
                        socialButton(title: "TikTok", systemImage: "music.note", urlString: "https://www.tiktok.com")
                        socialButton(title: "Facebook", systemImage: "person.2.fill", urlString: "https://www.facebook.com")
                        socialButton(title: "X", systemImage: "bubble.left.fill", urlString: "https://x.com")
                    }

                    Button {
                        UIPasteboard.general.string = "ShotDi"
                        HapticManager.impact(.light)
                        withAnimation { copiedHandle = true }
                        Task {
                            try? await Task.sleep(for: .seconds(1.5))
                            withAnimation { copiedHandle = false }
                        }
                    } label: {
                        HStack {
                            Label(copiedHandle ? "Copied @ShotDi" : "Developer Tag: @ShotDi", systemImage: copiedHandle ? "checkmark" : "doc.on.doc")
                                .font(.caption.weight(.medium))
                            Spacer()
                            Text(copiedHandle ? "Copied" : "Copy")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(MonoTheme.accent(for: colorScheme))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(MonoTheme.subtleSurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 20)
        }
    }

    @ViewBuilder
    private func socialButton(title: String, systemImage: String, urlString: String) -> some View {
        if let url = URL(string: urlString) {
            Link(destination: url) {
                Label(title, systemImage: systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(MonoTheme.accent(for: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(MonoTheme.subtleSurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private func developerInfoRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .font(.subheadline)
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
                        Label("About Authenticator", systemImage: "info.circle")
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
            ScrollView {
                VStack(spacing: 18) {
                    Image("DeveloperPhoto")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 84, height: 84)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(MonoTheme.accent(for: colorScheme).opacity(0.4), lineWidth: 2)
                        )

                    VStack(spacing: 4) {
                        Text("Authenticator")
                            .font(.title2.weight(.bold))
                        Text("Version 1.0.0 · By ShotDi")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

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

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Developer Information")
                            .font(.headline)
                        Text("Built by Sovann Rotha (ShotDi)")
                            .font(.subheadline.weight(.medium))
                        Text("Age: 15 · Date of Birth: 10/09/2011")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Battambang, Cambodia")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .liquidGlassCard(cornerRadius: 20)
                }
                .padding(24)
            }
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

                    Text("Authenticator operates completely offline for authentication. Your TOTP secret keys are stored exclusively in Apple Keychain on your device and are never transmitted to any server.")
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
