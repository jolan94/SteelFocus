import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var blockListStore: BlockListStore
    @EnvironmentObject var blockEngine: BlockEngine
    @Environment(\.dismiss) var dismiss

    @State private var selectedTab = 0
    @State private var showAddWindow = false
    @State private var windowToEdit: ScheduleWindow? = nil
    @State private var newCustomDomain = ""
    @State private var currentPw = ""
    @State private var newPw = ""
    @State private var confirmPw = ""
    @State private var passwordChangeMessage = ""

    private let tabs = ["Schedule", "Domains", "Security"]

    var body: some View {
        ZStack {
            (Color(hex: "#0D0D17") ?? .black).ignoresSafeArea()

            VStack(spacing: 0) {
                titleBar
                tabBar
                Divider().background(.white.opacity(0.08))

                Group {
                    switch selectedTab {
                    case 0: scheduleTab
                    case 1: domainsTab
                    case 2: securityTab
                    default: EmptyView()
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(width: 480, height: 560)
        .sheet(isPresented: $showAddWindow) {
            AddScheduleWindowSheet()
                .environmentObject(appSettings)
                .environmentObject(blockEngine)
        }
        .sheet(item: $windowToEdit) { window in
            AddScheduleWindowSheet(existingWindow: window)
                .environmentObject(appSettings)
                .environmentObject(blockEngine)
        }
    }

    // MARK: - Title Bar

    private var titleBar: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom))
                Text("SteelFocus Settings")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            Spacer()
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.3))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { idx in
                Button(action: { withAnimation(.easeInOut(duration: 0.2)) { selectedTab = idx } }) {
                    Text(tabs[idx])
                        .font(.system(size: 13, weight: selectedTab == idx ? .semibold : .regular))
                        .foregroundColor(selectedTab == idx ? .white : .white.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selectedTab == idx ? Color.white.opacity(0.08) : .clear)
                }
                .buttonStyle(.plain)
            }
        }
        .background(.white.opacity(0.04))
    }

    // MARK: - Schedule Tab

    private var scheduleTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Launch at Login
                settingsGroup("App Behavior") {
                    Toggle(isOn: Binding(
                        get: { appSettings.launchAtLogin },
                        set: { newValue in
                            appSettings.launchAtLogin = newValue
                            LoginItemManager.shared.setEnabled(newValue)
                        }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Launch at Login")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white)
                            Text("Automatically start SteelFocus when you log in")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.45))
                        }
                    }
                    .toggleStyle(.switch)
                    .tint(.cyan)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }

                // Blocking Schedule
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("BLOCKING SCHEDULE")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white.opacity(0.35))
                        Spacer()
                        Button(action: { showAddWindow = true }) {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("Add Block")
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.cyan.opacity(0.1))
                            .cornerRadius(6)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.cyan.opacity(0.3)))
                        }
                        .buttonStyle(.plain)
                    }

                    if appSettings.scheduleWindows.isEmpty {
                        emptyScheduleCard
                    } else {
                        ForEach(appSettings.scheduleWindows) { window in
                            ScheduleWindowCard(window: window,
                                              onEdit: { windowToEdit = window },
                                              onDelete: { appSettings.removeScheduleWindow(id: window.id)
                                                           blockEngine.evaluateSchedule() },
                                              onToggle: { newVal in
                                                  var updated = window
                                                  updated.isEnabled = newVal
                                                  appSettings.updateScheduleWindow(updated)
                                                  blockEngine.evaluateSchedule()
                                              })
                        }
                    }

                    // Quick presets
                    if appSettings.scheduleWindows.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("QUICK PRESETS")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white.opacity(0.25))
                            HStack(spacing: 8) {
                                presetButton("☀️ Morning", subtitle: "7–11 AM") {
                                    appSettings.addScheduleWindow(.morning())
                                    blockEngine.evaluateSchedule()
                                }
                                presetButton("🌙 Night", subtitle: "8 PM–12 AM") {
                                    appSettings.addScheduleWindow(.night())
                                    blockEngine.evaluateSchedule()
                                }
                                presetButton("💼 Work", subtitle: "9 AM–5 PM") {
                                    appSettings.addScheduleWindow(.workHours())
                                    blockEngine.evaluateSchedule()
                                }
                            }
                        }
                    }
                }

                // Unlock Delay
                settingsGroup("Unlock Delay") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Wait before disabling")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white)
                            Spacer()
                            Text("\(appSettings.unlockDelayMinutes) min")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(.cyan)
                        }
                        Slider(value: Binding(
                            get: { Double(appSettings.unlockDelayMinutes) },
                            set: { appSettings.unlockDelayMinutes = Int($0) }
                        ), in: 0...30, step: 1)
                        .tint(.cyan)
                        Text("After entering your password, blocking stays active for this long.")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }
            }
            .padding(16)
        }
    }

    private var emptyScheduleCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 28))
                .foregroundColor(.white.opacity(0.15))
            Text("No schedule blocks yet")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.3))
            Text("Add blocks for your vulnerable hours.\nSites stay blocked the entire time, automatically.")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.2))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(.white.opacity(0.03))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.07)))
    }

    private func presetButton(_ title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.4))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(.white.opacity(0.05))
            .cornerRadius(9)
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(.white.opacity(0.1)))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Domains Tab

    private var domainsTab: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                TextField("Add custom domain (e.g. reddit.com)", text: $newCustomDomain)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(.white.opacity(0.06))
                    .cornerRadius(8)
                    .foregroundColor(.white)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.1)))
                    .onSubmit { addDomain() }

                Button(action: addDomain) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.cyan)
                }
                .buttonStyle(.plain)
            }
            .padding(16)

            Divider().background(.white.opacity(0.08))

            ScrollView {
                VStack(spacing: 0) {
                    if blockListStore.settings.customDomains.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "globe.slash")
                                .font(.system(size: 32))
                                .foregroundColor(.white.opacity(0.2))
                            Text("No custom domains yet")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.35))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    } else {
                        ForEach(blockListStore.settings.customDomains, id: \.self) { domain in
                            HStack {
                                Image(systemName: "globe.slash")
                                    .font(.system(size: 13))
                                    .foregroundColor(.white.opacity(0.4))
                                Text(domain)
                                    .font(.system(size: 13, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.8))
                                Spacer()
                                Button(action: {
                                    blockListStore.removeCustomDomain(domain)
                                    blockEngine.refreshIfActive()
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 13))
                                        .foregroundColor(.red.opacity(0.6))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.03))

                            Divider().background(.white.opacity(0.05))
                        }
                    }
                }
            }
        }
    }

    private func addDomain() {
        guard !newCustomDomain.isEmpty else { return }
        blockListStore.addCustomDomain(newCustomDomain)
        blockEngine.refreshIfActive()
        newCustomDomain = ""
    }

    // MARK: - Security Tab

    private var securityTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                settingsGroup("Change Password") {
                    VStack(spacing: 10) {
                        SecureField("Current password", text: $currentPw)
                            .textFieldStyle(.plain)
                            .padding(10)
                            .background(.white.opacity(0.06))
                            .cornerRadius(8)
                            .foregroundColor(.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.1)))

                        SecureField("New password", text: $newPw)
                            .textFieldStyle(.plain)
                            .padding(10)
                            .background(.white.opacity(0.06))
                            .cornerRadius(8)
                            .foregroundColor(.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.1)))

                        SecureField("Confirm new password", text: $confirmPw)
                            .textFieldStyle(.plain)
                            .padding(10)
                            .background(.white.opacity(0.06))
                            .cornerRadius(8)
                            .foregroundColor(.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.1)))

                        if !passwordChangeMessage.isEmpty {
                            Text(passwordChangeMessage)
                                .font(.caption)
                                .foregroundColor(passwordChangeMessage.contains("success") ? .green : .red.opacity(0.9))
                        }

                        Button(action: changePassword) {
                            Text("Update Password")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.cyan)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }

                settingsGroup("Emergency Unlock") {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.shield")
                            .font(.system(size: 20))
                            .foregroundColor(.orange)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Emergency code was shown during setup")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white)
                            Text("If you forgot your password, use the 20-character code you saved during onboarding.")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.45))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }

                settingsGroup("About") {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("SteelFocus")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                            Text("Version 1.1 • /etc/hosts blocking")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.4))
                        }
                        Spacer()
                        Image(systemName: "shield.lefthalf.filled")
                            .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom))
                            .font(.system(size: 24))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }
            }
            .padding(16)
        }
    }

    private func changePassword() {
        guard newPw == confirmPw else { passwordChangeMessage = "New passwords don't match."; return }
        guard newPw.count >= 6 else { passwordChangeMessage = "Password must be at least 6 characters."; return }
        let success = PasswordService.shared.changePassword(current: currentPw, new: newPw)
        passwordChangeMessage = success ? "Password updated successfully!" : "Current password incorrect."
        if success { currentPw = ""; newPw = ""; confirmPw = "" }
    }

    // MARK: - Helper

    @ViewBuilder
    private func settingsGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.35))
                .padding(.horizontal, 4)
            content()
                .background(.white.opacity(0.04))
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.07)))
        }
    }
}

// MARK: - Schedule Window Card

struct ScheduleWindowCard: View {
    let window: ScheduleWindow
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onToggle: (Bool) -> Void

    private let dayNames = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        HStack(spacing: 12) {
            // Active indicator
            Circle()
                .fill(window.isCurrentlyActive ? Color.cyan : Color.white.opacity(0.15))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 4) {
                // Label + time
                HStack(spacing: 6) {
                    Text(window.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Text("·")
                        .foregroundColor(.white.opacity(0.3))
                    Text(window.timeRangeString)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                }

                // Day pills
                HStack(spacing: 3) {
                    ForEach(0..<7) { i in
                        let weekday = i + 1
                        let active = window.activeDays.contains(weekday)
                        Text(dayNames[i])
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(active ? .black : .white.opacity(0.2))
                            .frame(width: 18, height: 18)
                            .background(active ? Color.cyan.opacity(0.8) : Color.white.opacity(0.05))
                            .cornerRadius(4)
                    }

                    if window.isCurrentlyActive {
                        Text("ACTIVE NOW")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(.cyan.opacity(0.12))
                            .cornerRadius(4)
                    }
                }
            }

            Spacer()

            // Toggle + Edit + Delete
            HStack(spacing: 8) {
                Toggle("", isOn: Binding(get: { window.isEnabled }, set: onToggle))
                    .toggleStyle(.switch)
                    .tint(.cyan)
                    .labelsHidden()

                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.4))
                }
                .buttonStyle(.plain)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(.red.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(window.isEnabled ? .white.opacity(0.05) : .white.opacity(0.02))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(window.isCurrentlyActive ? Color.cyan.opacity(0.25) : Color.white.opacity(0.07))
        )
    }
}
