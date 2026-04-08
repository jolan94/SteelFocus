import Foundation

class AppSettings: ObservableObject {
    static let shared = AppSettings()

    // MARK: - Blocking state
    @Published var isBlockingEnabled: Bool {
        didSet { UserDefaults.standard.set(isBlockingEnabled, forKey: Keys.isBlockingEnabled) }
    }

    // MARK: - Password setup status
    @Published var isPasswordSet: Bool {
        didSet { UserDefaults.standard.set(isPasswordSet, forKey: Keys.isPasswordSet) }
    }

    // MARK: - Onboarding done
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding) }
    }

    // MARK: - Unlock delay (minutes)
    @Published var unlockDelayMinutes: Int {
        didSet { UserDefaults.standard.set(unlockDelayMinutes, forKey: Keys.unlockDelayMinutes) }
    }

    // MARK: - Unlock request timestamp (for delay enforcement)
    @Published var unlockRequestedAt: Date? {
        didSet {
            if let date = unlockRequestedAt {
                UserDefaults.standard.set(date.timeIntervalSince1970, forKey: Keys.unlockRequestedAt)
            } else {
                UserDefaults.standard.removeObject(forKey: Keys.unlockRequestedAt)
            }
        }
    }

    // MARK: - Schedule Windows (multiple named time blocks)
    @Published var scheduleWindows: [ScheduleWindow] {
        didSet { saveScheduleWindows() }
    }

    // MARK: - Launch at Login
    @Published var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: Keys.launchAtLogin)
        }
    }

    // MARK: - Computed helpers

    var unlockDelayRemaining: Int? {
        guard let requested = unlockRequestedAt else { return nil }
        let elapsed = Int(Date().timeIntervalSince(requested))
        let delay = unlockDelayMinutes * 60
        let remaining = delay - elapsed
        return remaining > 0 ? remaining : nil
    }

    /// Whether the current time falls within ANY enabled schedule window
    var isWithinAnySchedule: Bool {
        scheduleWindows.contains { $0.isCurrentlyActive }
    }

    // MARK: - Init

    init() {
        let d = UserDefaults.standard
        isBlockingEnabled = d.bool(forKey: Keys.isBlockingEnabled)
        isPasswordSet = d.bool(forKey: Keys.isPasswordSet)
        hasCompletedOnboarding = d.bool(forKey: Keys.hasCompletedOnboarding)
        unlockDelayMinutes = d.object(forKey: Keys.unlockDelayMinutes) as? Int ?? 5
        launchAtLogin = d.object(forKey: Keys.launchAtLogin) as? Bool ?? true
        if let ts = d.object(forKey: Keys.unlockRequestedAt) as? Double {
            unlockRequestedAt = Date(timeIntervalSince1970: ts)
        } else {
            unlockRequestedAt = nil
        }
        // Load schedule windows
        if let data = d.data(forKey: Keys.scheduleWindows),
           let windows = try? JSONDecoder().decode([ScheduleWindow].self, from: data) {
            scheduleWindows = windows
        } else {
            // Migrate from old single-window format if present
            scheduleWindows = AppSettings.migrateOldSchedule(from: d)
        }
    }

    // MARK: - Schedule CRUD

    func addScheduleWindow(_ window: ScheduleWindow) {
        scheduleWindows.append(window)
    }

    func removeScheduleWindow(at offsets: IndexSet) {
        scheduleWindows.remove(atOffsets: offsets)
    }

    func removeScheduleWindow(id: UUID) {
        scheduleWindows.removeAll { $0.id == id }
    }

    func updateScheduleWindow(_ window: ScheduleWindow) {
        if let idx = scheduleWindows.firstIndex(where: { $0.id == window.id }) {
            scheduleWindows[idx] = window
        }
    }

    // MARK: - Persistence

    private func saveScheduleWindows() {
        if let data = try? JSONEncoder().encode(scheduleWindows) {
            UserDefaults.standard.set(data, forKey: Keys.scheduleWindows)
        }
    }

    // MARK: - Migration from old single-window

    private static func migrateOldSchedule(from d: UserDefaults) -> [ScheduleWindow] {
        guard d.bool(forKey: "sf_schedule_enabled") else { return [] }
        let startH = d.object(forKey: "sf_schedule_start_h") as? Int ?? 9
        let startM = d.object(forKey: "sf_schedule_start_m") as? Int ?? 0
        let endH   = d.object(forKey: "sf_schedule_end_h") as? Int ?? 18
        let endM   = d.object(forKey: "sf_schedule_end_m") as? Int ?? 0
        let days   = d.array(forKey: "sf_schedule_days") as? [Int] ?? [2,3,4,5,6]
        return [ScheduleWindow(label: "Focus Block", startHour: startH, startMinute: startM,
                               endHour: endH, endMinute: endM,
                               activeDays: days, isEnabled: true)]
    }

    // MARK: - Keys

    private enum Keys {
        static let isBlockingEnabled    = "sf_blocking_enabled"
        static let isPasswordSet        = "sf_password_set"
        static let hasCompletedOnboarding = "sf_onboarding_done"
        static let unlockDelayMinutes   = "sf_unlock_delay_min"
        static let unlockRequestedAt    = "sf_unlock_requested_at"
        static let scheduleWindows      = "sf_schedule_windows_v2"
        static let launchAtLogin        = "sf_launch_at_login"
    }
}
