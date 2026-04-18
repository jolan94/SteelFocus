import SwiftUI
import Combine

struct MenuBarPopoverView: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var sessionManager: FocusSessionManager
    @EnvironmentObject var blockListStore: BlockListStore
    @EnvironmentObject var blockEngine: BlockEngine

    @State private var showingPasswordPrompt = false
    @State private var showingCustomSession = false
    @State private var customMinutes: Int = 60
    @State private var showSettings = false
    @State private var unlockPassword = ""
    @State private var unlockMessage = ""
    @State private var showUnlockResult = false
    @State private var newCustomURL = ""

    var body: some View {
        ZStack {
            // Background
            Color(hex: "#12121A")?.ignoresSafeArea() ?? Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerBar

                Divider().background(.white.opacity(0.08))

                // Active session banner
                if sessionManager.isSessionActive {
                    sessionBanner
                    Divider().background(.white.opacity(0.08))
                }

                ScrollView {
                    VStack(spacing: 16) {
                        // Master toggle
                        masterToggleCard

                        // Quick session buttons (only if no active session)
                        if !sessionManager.isSessionActive {
                            focusSessionCard
                        }

                        // Category toggles
                        categorySection

                        // Custom URL blocking
                        customURLSection

                        Spacer(minLength: 8)
                    }
                    .padding(16)
                }
            }
        }
        .frame(width: 320, height: 600)
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(appSettings)
                .environmentObject(blockListStore)
                .environmentObject(blockEngine)
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom))
                Text("SteelFocus")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            Spacer()
            Button(action: { showSettings = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Session Banner

    private var sessionBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom), lineWidth: 2)
                    .frame(width: 36, height: 36)
                Image(systemName: "timer")
                    .font(.system(size: 14))
                    .foregroundColor(.cyan)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Focus Session Active")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                Text(sessionManager.countdownString)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan)
            }

            Spacer()

            Button(action: { showingPasswordPrompt = true }) {
                Text("End")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.red.opacity(0.9))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.red.opacity(0.12))
                    .cornerRadius(6)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(.red.opacity(0.25)))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showingPasswordPrompt) {
                unlockPopover
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            LinearGradient(colors: [Color.cyan.opacity(0.08), Color.blue.opacity(0.05)],
                           startPoint: .leading, endPoint: .trailing)
        )
    }

    // MARK: - Unlock Popover

    private var unlockPopover: some View {
        VStack(spacing: 12) {
            Text("Enter password to end session")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)

            SecureField("Password", text: $unlockPassword)
                .textFieldStyle(.plain)
                .padding(8)
                .background(.white.opacity(0.08))
                .cornerRadius(8)
                .foregroundColor(.white)
                .frame(width: 180)

            if showUnlockResult {
                Text(unlockMessage)
                    .font(.caption)
                    .foregroundColor(unlockMessage == "Unlocked." ? .green : .red.opacity(0.9))
                    .multilineTextAlignment(.center)
            }

            Button("Unlock") {
                performUnlock()
            }
            .buttonStyle(.plain)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.black)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(Color.cyan)
            .cornerRadius(8)
        }
        .padding(16)
        .background(Color(hex: "#1A1A2E") ?? .black)
        .frame(width: 220)
    }

    private func performUnlock() {
        let result = blockEngine.requestUnlock(password: unlockPassword)
        unlockMessage = result.message
        showUnlockResult = true
        if case .grantedImmediately = result {
            _ = blockEngine.disableBlocking()
            sessionManager.endSession()
            showingPasswordPrompt = false
            unlockPassword = ""
            showUnlockResult = false
        }
    }

    // MARK: - Master Toggle Card

    private var masterToggleCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(appSettings.isBlockingEnabled
                          ? LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                          : LinearGradient(colors: [.gray.opacity(0.3), .gray.opacity(0.2)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 44, height: 44)

                Image(systemName: appSettings.isBlockingEnabled ? "shield.fill" : "shield.slash.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(appSettings.isBlockingEnabled ? .black : .white.opacity(0.4))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(appSettings.isBlockingEnabled ? "Blocking Active" : "Blocking Off")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Text(appSettings.isBlockingEnabled ? "All browsers are protected" : "Tap to start blocking")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { appSettings.isBlockingEnabled },
                set: { newValue in
                    if newValue {
                        _ = blockEngine.enableBlocking()
                    } else {
                        handleDisableAttempt()
                    }
                }
            ))
            .toggleStyle(.switch)
            .tint(.cyan)
            .labelsHidden()
        }
        .padding(14)
        .background(.white.opacity(0.05))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    appSettings.isBlockingEnabled
                        ? LinearGradient(colors: [.cyan.opacity(0.4), .blue.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        : LinearGradient(colors: [.white.opacity(0.06), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom)
                )
        )
    }

    private func handleDisableAttempt() {
        if appSettings.isPasswordSet {
            showingPasswordPrompt = true
        } else {
            _ = blockEngine.disableBlocking()
        }
    }

    // MARK: - Focus Session Card

    private var focusSessionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Focus Session")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.5))
                .padding(.horizontal, 2)

            HStack(spacing: 8) {
                ForEach([30, 60, 120], id: \.self) { mins in
                    quickSessionButton(minutes: mins)
                }
                customSessionButton
            }
        }
    }

    private func quickSessionButton(minutes: Int) -> some View {
        Button(action: { blockEngine.startFocusSession(minutes: minutes) }) {
            VStack(spacing: 4) {
                Text(minutes < 60 ? "\(minutes)m" : "\(minutes/60)h")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("focus")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(.white.opacity(0.07))
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.1)))
        }
        .buttonStyle(.plain)
    }

    private var customSessionButton: some View {
        Button(action: { showingCustomSession.toggle() }) {
            VStack(spacing: 4) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.cyan)
                Text("custom")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(.cyan.opacity(0.1))
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(.cyan.opacity(0.3)))
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showingCustomSession) {
            customSessionPopover
        }
    }

    private var customSessionPopover: some View {
        VStack(spacing: 14) {
            Text("Custom Duration")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)

            HStack {
                Stepper(value: $customMinutes, in: 5...480, step: 5) {
                    Text("\(customMinutes) minutes")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(.white)
                }
            }

            Button("Start \(customMinutes)m Focus") {
                blockEngine.startFocusSession(minutes: customMinutes)
                showingCustomSession = false
            }
            .buttonStyle(.plain)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.black)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(Color.cyan)
            .cornerRadius(8)
        }
        .padding(16)
        .background(Color(hex: "#1A1A2E") ?? .black)
        .frame(width: 220)
    }

    // MARK: - Category Section

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Block Categories")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.5))
                .padding(.horizontal, 2)

            ForEach(blockListStore.categories) { category in
                CategoryRow(category: category)
                    .environmentObject(blockListStore)
                    .environmentObject(blockEngine)
            }
        }
    }

    // MARK: - Custom URL Section

    private var customURLSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Custom URLs")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.5))
                .padding(.horizontal, 2)

            // Add URL input row
            HStack(spacing: 8) {
                TextField("e.g. reddit.com", text: $newCustomURL)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.white.opacity(0.07))
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.1)))
                    .onSubmit { addCustomURL() }

                Button(action: addCustomURL) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                        .frame(width: 28, height: 28)
                        .background(Color.cyan)
                        .cornerRadius(7)
                }
                .buttonStyle(.plain)
                .disabled(newCustomURL.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            // List of added custom domains
            if !blockListStore.settings.customDomains.isEmpty {
                VStack(spacing: 6) {
                    ForEach(blockListStore.settings.customDomains, id: \.self) { domain in
                        HStack(spacing: 10) {
                            Image(systemName: "link")
                                .font(.system(size: 11))
                                .foregroundColor(.orange.opacity(0.8))

                            Text(domain)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.85))
                                .lineLimit(1)

                            Spacer()

                            Button(action: {
                                blockListStore.removeCustomDomain(domain)
                                blockEngine.refreshIfActive()
                            }) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white.opacity(0.5))
                                    .frame(width: 18, height: 18)
                                    .background(.white.opacity(0.08))
                                    .cornerRadius(5)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.04))
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.orange.opacity(0.15)))
                    }
                }
            }
        }
    }

    private func addCustomURL() {
        let trimmed = newCustomURL.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        blockListStore.addCustomDomain(trimmed)
        blockEngine.refreshIfActive()
        newCustomURL = ""
    }
}

// MARK: - Category Row

struct CategoryRow: View {
    @EnvironmentObject var blockListStore: BlockListStore
    @EnvironmentObject var blockEngine: BlockEngine
    let category: BlockCategory

    var isEnabled: Bool { blockListStore.settings.enabledCategoryIds.contains(category.id) }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill((Color(hex: category.color) ?? .blue).opacity(0.15))
                    .frame(width: 32, height: 32)
                Image(systemName: category.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(hex: category.color) ?? .blue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(category.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                Text("\(category.domains.count) domains")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.4))
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { isEnabled },
                set: { _ in
                    blockListStore.toggleCategory(category.id)
                    blockEngine.refreshIfActive()
                }
            ))
            .toggleStyle(.switch)
            .tint(Color(hex: category.color) ?? .cyan)
            .labelsHidden()
        }
        .padding(10)
        .background(.white.opacity(isEnabled ? 0.06 : 0.03))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isEnabled
                        ? (Color(hex: category.color) ?? .cyan).opacity(0.2)
                        : Color.white.opacity(0.06))
        )
    }
}
