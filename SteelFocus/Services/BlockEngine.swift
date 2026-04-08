import Foundation
import Combine

class BlockEngine: ObservableObject {
    static let shared = BlockEngine()

    private let settings = AppSettings.shared
    private let blockListStore = BlockListStore.shared
    private let hostsManager = HostsFileManager.shared
    private let sessionManager = FocusSessionManager.shared

    private var scheduleTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    init() {
        // When a focus session expires naturally, decide whether to keep
        // blocking (if inside a schedule window) or disable it.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSessionExpired),
            name: .focusSessionExpiredNaturally,
            object: nil
        )
    }

    // MARK: - Enable / Disable blocking

    @discardableResult
    func enableBlocking() -> Bool {
        let domains = blockListStore.allBlockedDomains
        guard !domains.isEmpty else { return false }
        let success = hostsManager.applyBlocking(domains: domains)
        if success {
            DispatchQueue.main.async {
                self.settings.isBlockingEnabled = true
            }
        }
        return success
    }

    @discardableResult
    func disableBlocking() -> Bool {
        let success = hostsManager.removeBlocking()
        if success {
            DispatchQueue.main.async {
                self.settings.isBlockingEnabled = false
            }
        }
        return success
    }

    /// Refresh the hosts file if blocking is active (e.g. after changing block lists)
    func refreshIfActive() {
        if settings.isBlockingEnabled {
            _ = enableBlocking()
        }
    }

    // MARK: - Session Management

    func startFocusSession(minutes: Int) {
        sessionManager.startSession(minutes: minutes)
        _ = enableBlocking()
    }

    // MARK: - Smart Timer Expiry Handler

    @objc private func handleSessionExpired() {
        // If we're inside a schedule window, let the schedule keep blocking.
        // Only disable blocking if we're NOT in any schedule window.
        DispatchQueue.main.async {
            if self.settings.isWithinAnySchedule {
                // Schedule takes over — blocking stays on
                print("[BlockEngine] Timer expired inside schedule window — keeping blocking active.")
            } else {
                // No schedule coverage — turn off blocking
                print("[BlockEngine] Timer expired outside schedule — disabling blocking.")
                _ = self.disableBlocking()
            }
        }
    }

    // MARK: - Schedule Monitor

    func startScheduleMonitor() {
        scheduleTimer?.invalidate()
        scheduleTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.evaluateSchedule()
        }
        evaluateSchedule()
    }

    func stopScheduleMonitor() {
        scheduleTimer?.invalidate()
        scheduleTimer = nil
    }

    func evaluateSchedule() {
        // Don't interfere while a focus session is running
        guard !sessionManager.isSessionActive else { return }

        let shouldBlock = settings.isWithinAnySchedule
        if shouldBlock && !settings.isBlockingEnabled {
            _ = enableBlocking()
        } else if !shouldBlock && settings.isBlockingEnabled {
            _ = disableBlocking()
        }
    }

    // MARK: - Unlock Delay

    func requestUnlock(password: String) -> UnlockRequestResult {
        guard PasswordService.shared.verifyPassword(password) else {
            return .wrongPassword
        }

        if settings.unlockDelayMinutes == 0 {
            return .grantedImmediately
        }

        // If already requested, check if delay has elapsed
        if let requested = settings.unlockRequestedAt {
            let elapsed = Int(Date().timeIntervalSince(requested))
            let delay = settings.unlockDelayMinutes * 60
            if elapsed >= delay {
                settings.unlockRequestedAt = nil
                return .grantedImmediately
            } else {
                return .delayInProgress(remaining: delay - elapsed)
            }
        }

        // Start delay countdown
        settings.unlockRequestedAt = Date()
        return .delayStarted(seconds: settings.unlockDelayMinutes * 60)
    }

    var canEndSession: Bool {
        settings.unlockDelayRemaining == nil
    }
}

enum UnlockRequestResult {
    case wrongPassword
    case grantedImmediately
    case delayStarted(seconds: Int)
    case delayInProgress(remaining: Int)

    var message: String {
        switch self {
        case .wrongPassword: return "Incorrect password."
        case .grantedImmediately: return "Unlocked."
        case .delayStarted(let s):
            let m = s / 60
            return "Unlock delay started. Changes allowed in \(m) minute\(m == 1 ? "" : "s")."
        case .delayInProgress(let r):
            let m = r / 60
            let s = r % 60
            return "Unlock pending. \(m)m \(s)s remaining."
        }
    }
}
