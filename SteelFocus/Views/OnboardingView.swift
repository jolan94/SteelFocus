import SwiftUI
import ServiceManagement

struct OnboardingView: View {
    @EnvironmentObject var appSettings: AppSettings
    @State private var step: Step = .welcome
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var passwordError = ""
    @State private var emergencyCode = ""
    @State private var codeCopied = false
    @State private var wiggle = false

    enum Step { case welcome, setPassword, emergencyCode, done }

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [Color(hex: "#0F0C29") ?? .black,
                         Color(hex: "#302B63") ?? .purple,
                         Color(hex: "#24243e") ?? .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                switch step {
                case .welcome:
                    welcomeStep
                case .setPassword:
                    passwordStep
                case .emergencyCode:
                    emergencyCodeStep
                case .done:
                    doneStep
                }
            }
            .padding(40)
        }
        .frame(width: 560, height: 480)
    }

    // MARK: - Step 1: Welcome

    private var welcomeStep: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 72))
                .foregroundStyle(
                    LinearGradient(colors: [.cyan, .purple], startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: .cyan.opacity(0.5), radius: 20)

            VStack(spacing: 8) {
                Text("Welcome to SteelFocus")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("Block distracting websites system‑wide.\nYour willpower, reinforced.")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 24) {
                featurePill(icon: "globe.slash", label: "All Browsers")
                featurePill(icon: "lock.fill", label: "Password Lock")
                featurePill(icon: "calendar.badge.clock", label: "Schedules")
            }

            Spacer()

            primaryButton("Get Started →") {
                withAnimation(.spring()) { step = .setPassword }
            }
        }
    }

    // MARK: - Step 2: Set Password

    private var passwordStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "key.fill")
                .font(.system(size: 48))
                .foregroundStyle(LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom))
                .shadow(color: .orange.opacity(0.5), radius: 16)

            VStack(spacing: 6) {
                Text("Set a Master Password")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Required to disable blocking or change settings.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
            }

            VStack(spacing: 12) {
                SecureField("New password", text: $password)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(.white.opacity(0.08))
                    .cornerRadius(10)
                    .foregroundColor(.white)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.15)))

                SecureField("Confirm password", text: $confirmPassword)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(.white.opacity(0.08))
                    .cornerRadius(10)
                    .foregroundColor(.white)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.15)))

                if !passwordError.isEmpty {
                    Text(passwordError)
                        .font(.caption)
                        .foregroundColor(.red.opacity(0.9))
                        .modifier(WiggleModifier(animate: $wiggle))
                }
            }

            Spacer()

            primaryButton("Continue →") {
                validateAndSetPassword()
            }
        }
    }

    // MARK: - Step 3: Emergency Code

    private var emergencyCodeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "exclamationmark.shield.fill")
                .font(.system(size: 48))
                .foregroundStyle(LinearGradient(colors: [.red, .orange], startPoint: .top, endPoint: .bottom))
                .shadow(color: .red.opacity(0.5), radius: 16)

            VStack(spacing: 6) {
                Text("Save Your Emergency Code")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("If you forget your password, this is the only way in.\nStore it somewhere safe — this screen won't appear again.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }

            Text(emergencyCode)
                .font(.system(size: 20, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(.white.opacity(0.06))
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.12)))

            Button(action: copyCode) {
                HStack(spacing: 8) {
                    Image(systemName: codeCopied ? "checkmark" : "doc.on.doc")
                    Text(codeCopied ? "Copied!" : "Copy to Clipboard")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(.white.opacity(0.08))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)

            Spacer()

            primaryButton("I've Saved It — Let's Go") {
                withAnimation(.spring()) { step = .done }
            }
        }
        .onAppear {
            emergencyCode = PasswordService.shared.generateAndSaveEmergencyCode()
        }
    }

    // MARK: - Step 4: Done

    private var doneStep: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 72))
                .foregroundStyle(LinearGradient(colors: [.green, .cyan], startPoint: .top, endPoint: .bottom))
                .shadow(color: .green.opacity(0.5), radius: 20)

            VStack(spacing: 8) {
                Text("You're All Set!")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("SteelFocus is ready. Tap the menu bar icon\nto start blocking or set up a schedule.")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
            }

            Spacer()

            primaryButton("Open SteelFocus") {
                appSettings.hasCompletedOnboarding = true
                appSettings.isPasswordSet = true
                // Auto-register as a login item on first launch
                appSettings.launchAtLogin = true
                LoginItemManager.shared.setEnabled(true)
            }
        }
    }

    // MARK: - Helpers

    private func validateAndSetPassword() {
        guard password.count >= 6 else {
            passwordError = "Password must be at least 6 characters."
            shake(); return
        }
        guard password == confirmPassword else {
            passwordError = "Passwords don't match."
            shake(); return
        }
        _ = PasswordService.shared.setPassword(password)
        withAnimation(.spring()) { step = .emergencyCode }
    }

    private func shake() {
        wiggle = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) { wiggle = true }
    }

    private func copyCode() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(emergencyCode, forType: .string)
        withAnimation { codeCopied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { codeCopied = false }
        }
    }

    private func featurePill(icon: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.cyan)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(width: 90, height: 65)
        .background(.white.opacity(0.05))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.1)))
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Wiggle Animation

struct WiggleModifier: ViewModifier {
    @Binding var animate: Bool

    func body(content: Content) -> some View {
        content
            .offset(x: animate ? -4 : 0)
            .animation(
                animate ? .easeInOut(duration: 0.07).repeatCount(4, autoreverses: true) : .default,
                value: animate
            )
    }
}
