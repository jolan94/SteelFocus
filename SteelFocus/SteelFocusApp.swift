import SwiftUI
import AppKit
import ServiceManagement

@main
struct SteelFocusApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appSettings = AppSettings.shared
    @StateObject private var blockListStore = BlockListStore.shared
    @StateObject private var sessionManager = FocusSessionManager.shared
    @StateObject private var blockEngine = BlockEngine.shared

    var body: some Scene {
        // No main window — this is a menu bar only app
        Settings {
            EmptyView()
        }
    }
}

// MARK: - AppDelegate (Menu Bar + Lifecycle)

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover = NSPopover()
    var onboardingWindow: NSWindow?

    private let appSettings = AppSettings.shared
    private let blockListStore = BlockListStore.shared
    private let sessionManager = FocusSessionManager.shared
    private let blockEngine = BlockEngine.shared

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide Dock icon
        NSApp.setActivationPolicy(.accessory)

        // Safety cleanup: /etc/hosts is a system file that survives app
        // uninstallation. If blocking is not supposed to be active, always
        // scrub any leftover SteelFocus entries so previously blocked sites
        // are immediately reachable.
        if !appSettings.isBlockingEnabled {
            _ = HostsFileManager.shared.removeBlocking()
        }

        // Setup popover
        setupPopover()

        // Setup status bar item
        setupStatusBarItem()

        // Start schedule monitor
        blockEngine.startScheduleMonitor()

        // Register as login item (respects user preference stored in AppSettings)
        syncLoginItem()

        // Show onboarding if first launch
        if !appSettings.hasCompletedOnboarding {
            showOnboarding()
        }
    }

    // MARK: - Popover Setup

    private func setupPopover() {
        let contentView = MenuBarPopoverView()
            .environmentObject(AppSettings.shared)
            .environmentObject(BlockListStore.shared)
            .environmentObject(FocusSessionManager.shared)
            .environmentObject(BlockEngine.shared)

        popover.contentViewController = NSHostingController(rootView: contentView)
        popover.animates = true
        popover.behavior = .transient
    }

    // MARK: - Status Bar

    private func setupStatusBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "shield.lefthalf.filled", accessibilityDescription: "SteelFocus")
            button.image?.isTemplate = true
            button.action = #selector(handleStatusBarClick)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }
        updateStatusIcon()

        // Update icon when blocking state changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateStatusIcon),
            name: UserDefaults.didChangeNotification,
            object: nil
        )
    }

    // Build right-click context menu
    private func makeContextMenu() -> NSMenu {
        let menu = NSMenu()

        // Status indicator (non-clickable)
        let statusTitle = AppSettings.shared.isBlockingEnabled ? "● Blocking Active" : "○ Blocking Off"
        let statusItem = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        menu.addItem(.separator())

        // Open popover
        menu.addItem(NSMenuItem(title: "Open SteelFocus", action: #selector(openPopover), keyEquivalent: ""))
        menu.items.last?.target = self

        return menu
    }

    @objc private func handleStatusBarClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp {
            // Right-click → show context menu
            popover.performClose(nil)
            statusItem?.menu = makeContextMenu()
            statusItem?.button?.performClick(nil)
            // Remove menu after click so left-click still works
            DispatchQueue.main.async { self.statusItem?.menu = nil }
        } else {
            // Left-click → toggle popover
            togglePopover()
        }
    }

    @objc private func openPopover() {
        if let button = statusItem?.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            if let button = statusItem?.button {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }

    @objc private func updateStatusIcon() {
        DispatchQueue.main.async {
            let isActive = AppSettings.shared.isBlockingEnabled
            let symbolName = isActive ? "shield.fill" : "shield.slash"
            self.statusItem?.button?.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "SteelFocus")
            self.statusItem?.button?.image?.isTemplate = true
        }
    }

    // MARK: - Onboarding

    private func showOnboarding() {
        let onboardingView = OnboardingView()
            .environmentObject(AppSettings.shared)

        let controller = NSHostingController(rootView: onboardingView)
        let window = NSWindow(contentViewController: controller)
        window.title = "Welcome to SteelFocus"
        window.styleMask = [.titled, .closable]
        window.center()
        window.isReleasedWhenClosed = false

        // Prevent closing until onboarding is done
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        onboardingWindow = window
    }

    func applicationWillTerminate(_ notification: Notification) {
        blockEngine.stopScheduleMonitor()
    }

    // MARK: - Login Item

    private func syncLoginItem() {
        // If user has never changed the setting, default to enabled (auto-start).
        // AppSettings.launchAtLogin defaults to true.
        LoginItemManager.shared.setEnabled(appSettings.launchAtLogin)
    }
}
