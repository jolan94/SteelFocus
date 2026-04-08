import Foundation
import Combine

struct FocusSessionData: Codable {
    let startDate: Date
    let endDate: Date

    var remainingSeconds: Int {
        max(0, Int(endDate.timeIntervalSinceNow))
    }

    var isActive: Bool {
        Date() < endDate
    }

    var progressFraction: Double {
        let total = endDate.timeIntervalSince(startDate)
        let elapsed = Date().timeIntervalSince(startDate)
        return min(1.0, elapsed / total)
    }
}

class FocusSessionManager: ObservableObject {
    static let shared = FocusSessionManager()

    @Published var activeSession: FocusSessionData?
    @Published var remainingSeconds: Int = 0

    private var timer: AnyCancellable?
    private let key = "steelfocus_active_session"

    init() {
        loadSession()
        startTick()
    }

    // MARK: - Public API

    func startSession(minutes: Int) {
        let now = Date()
        let session = FocusSessionData(
            startDate: now,
            endDate: now.addingTimeInterval(Double(minutes * 60))
        )
        activeSession = session
        remainingSeconds = session.remainingSeconds
        saveSession(session)
        startTick()
    }

    func endSession() {
        activeSession = nil
        remainingSeconds = 0
        UserDefaults.standard.removeObject(forKey: key)
    }

    var isSessionActive: Bool {
        activeSession?.isActive == true
    }

    // Human-readable countdown string: "1h 23m 45s"
    var countdownString: String {
        let s = remainingSeconds
        if s <= 0 { return "Done" }
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if h > 0 {
            return String(format: "%dh %02dm %02ds", h, m, sec)
        } else if m > 0 {
            return String(format: "%dm %02ds", m, sec)
        } else {
            return "\(sec)s"
        }
    }

    // MARK: - Internal

    private func startTick() {
        timer?.cancel()
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if let session = self.activeSession {
                    if session.isActive {
                        self.remainingSeconds = session.remainingSeconds
                    } else {
                        // Timer expired naturally — let BlockEngine decide whether to keep blocking
                        self.endSession()
                        NotificationCenter.default.post(name: .focusSessionExpiredNaturally, object: nil)
                    }
                }
            }
    }

    private func saveSession(_ session: FocusSessionData) {
        if let data = try? JSONEncoder().encode(session) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func loadSession() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let session = try? JSONDecoder().decode(FocusSessionData.self, from: data),
              session.isActive else {
            activeSession = nil
            return
        }
        activeSession = session
        remainingSeconds = session.remainingSeconds
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let focusSessionExpiredNaturally = Notification.Name("sf_focus_session_expired_naturally")
}
