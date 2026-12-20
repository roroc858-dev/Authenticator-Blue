import SwiftUI
import AuthenticatorBlueCore

struct AddAccountView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    let store: AccountStore

    @State private var showQRScanner = false
    @State private var showManualForm = false

    @State private var issuer = ""
    @State private var accountName = ""
    @State private var setupKey = ""
    @State private var algorithm: OTPAlgorithm = .sha1
    @State private var digits: OTPDigits = .six
    @State private var period: Int = 30
    @State private var errorMessage: String?

    private let presets = ["Google", "Facebook", "Discord", "Microsoft"]

    var body: some View {
        NavigationStack {
            ZStack {
                MonoTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        if !showManualForm {
                            scanQRCard
                            manualEntryOptionCard
                            popularServicesCard
                        } else {
                            manualEntryForm
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle(showManualForm ? "Enter Setup Key" : "Add Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(showManualForm ? "Back" : "Close") {
                        if showManualForm {
                            withAnimation { showManualForm = false }
                        } else {
                            dismiss()
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showQRScanner) {
                QRScannerView { scannedURI in
                    handleScannedURI(scannedURI)
                }
            }
            .alert("Unable to Add Account", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var scanQRCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 46))
                .foregroundStyle(MonoTheme.accent(for: colorScheme))

            Text("Scan QR Code")
                .font(.title3.weight(.semibold))

            Text("Scan a QR code from your service to add an account automatically.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showQRScanner = true
            } label: {
                Text("Scan QR Code")
                    .font(.headline)
                    .foregroundStyle(MonoTheme.invertedAccent(for: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(MonoTheme.accent(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(22)
        .liquidGlassCard(cornerRadius: 22)
    }

    private var manualEntryOptionCard: some View {
        Button {
            withAnimation { showManualForm = true }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "keyboard")
                    .font(.title3)
                    .foregroundStyle(MonoTheme.accent(for: colorScheme))
                    .frame(width: 40, height: 40)
                    .background(MonoTheme.subtleSurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Enter Manually")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Input setup key manually")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 18)
        }
    }

    private var popularServicesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Popular Services")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                ForEach(presets, id: \.self) { service in
                    Button {
                        issuer = service
                        withAnimation { showManualForm = true }
                    } label: {
                        VStack(spacing: 8) {
                            ServiceIconView(issuer: service, size: 44)
                            Text(service)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.primary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .liquidGlassCard(cornerRadius: 16)
                    }
                }
            }
        }
    }

    private var manualEntryForm: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                labeledField("Issuer (Service)", placeholder: "e.g. Google, Facebook", text: $issuer)
                labeledField("Account Name", placeholder: "e.g. you@example.com", text: $accountName)
                labeledField("Setup Key (Base32)", placeholder: "JBSWY3DPEHPK3PXP", text: $setupKey, autocapitalization: .characters)
            }
            .padding(18)
            .liquidGlassCard(cornerRadius: 20)

            VStack(spacing: 12) {
                HStack {
                    Text("Algorithm")
                    Spacer()
                    Picker("Algorithm", selection: $algorithm) {
                        ForEach(OTPAlgorithm.allCases, id: \.self) { alg in
                            Text("HMAC-\(alg.rawValue)").tag(alg)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Divider()

                HStack {
                    Text("Digits")
                    Spacer()
                    Picker("Digits", selection: $digits) {
                        Text("6 digits").tag(OTPDigits.six)
                        Text("8 digits").tag(OTPDigits.eight)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 170)
                }

                Divider()

                HStack {
                    Text("Time Period")
                    Spacer()
                    Picker("Time Period", selection: $period) {
                        Text("30s").tag(30)
                        Text("60s").tag(60)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 130)
                }
            }
            .padding(18)
            .liquidGlassCard(cornerRadius: 20)

            Button {
                saveManualAccount()
            } label: {
                Text("Add Account")
                    .font(.headline)
                    .foregroundStyle(MonoTheme.invertedAccent(for: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(MonoTheme.accent(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(setupKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || accountName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(setupKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || accountName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1.0)
        }
    }

    private func labeledField(
        _ title: String,
        placeholder: String,
        text: Binding<String>,
        autocapitalization: TextInputAutocapitalization = .never
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            TextField(placeholder, text: text)
                .textInputAutocapitalization(autocapitalization)
                .autocorrectionDisabled()
                .padding(12)
                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func saveManualAccount() {
        do {
            try store.addAccount(
                issuer: issuer,
                accountName: accountName,
                base32Secret: setupKey,
                algorithm: algorithm,
                digits: digits,
                period: period
            )
            HapticManager.notification(.success)
            dismiss()
        } catch {
            HapticManager.notification(.error)
            errorMessage = "Invalid Base32 setup key. Please check the key and try again."
        }
    }

    private func handleScannedURI(_ uri: String) {
        do {
            try store.addFromOTPAuthURI(uri)
            HapticManager.notification(.success)
            dismiss()
        } catch {
            HapticManager.notification(.error)
            errorMessage = "Invalid or unsupported QR code. Only standard otpauth://totp/ QR codes are supported."
        }
    }
}
