import Foundation

/// A single named blocking window (e.g. "Morning Focus", "Night Wind-down")
struct ScheduleWindow: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var label: String
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var activeDays: [Int]   // 1=Sun, 2=Mon, … 7=Sat  (Array for Codable simplicity)
    var isEnabled: Bool

    // MARK: - Factories (quick presets)

    static func morning() -> ScheduleWindow {
        ScheduleWindow(label: "Morning", startHour: 7, startMinute: 0,
                       endHour: 11, endMinute: 0,
                       activeDays: [1,2,3,4,5,6,7], isEnabled: true)
    }

    static func night() -> ScheduleWindow {
        ScheduleWindow(label: "Night", startHour: 20, startMinute: 0,
                       endHour: 23, endMinute: 59,
                       activeDays: [1,2,3,4,5,6,7], isEnabled: true)
    }

    static func workHours() -> ScheduleWindow {
        ScheduleWindow(label: "Work Hours", startHour: 9, startMinute: 0,
                       endHour: 17, endMinute: 0,
                       activeDays: [2,3,4,5,6], isEnabled: true)
    }

    // MARK: - Active check

    /// Whether the current time falls within this window (and the window is enabled)
    var isCurrentlyActive: Bool {
        guard isEnabled else { return false }
        let cal = Calendar.current
        let now = Date()
        let weekday = cal.component(.weekday, from: now)
        guard activeDays.contains(weekday) else { return false }
        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let current = hour * 60 + minute
        let start = startHour * 60 + startMinute
        let end = endHour * 60 + endMinute
        // Handle midnight-crossing windows (e.g. 22:00 → 01:00)
        if start <= end {
            return current >= start && current < end
        } else {
            return current >= start || current < end
        }
    }

    // MARK: - Display helpers

    var timeRangeString: String {
        let s = formattedTime(hour: startHour, minute: startMinute)
        let e = formattedTime(hour: endHour, minute: endMinute)
        return "\(s) → \(e)"
    }

    private func formattedTime(hour: Int, minute: Int) -> String {
        let period = hour < 12 ? "AM" : "PM"
        let h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
        return String(format: "%d:%02d %@", h, minute, period)
    }
}
