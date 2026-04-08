import SwiftUI

struct AddScheduleWindowSheet: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var blockEngine: BlockEngine
    @Environment(\.dismiss) var dismiss

    // Editing an existing window (nil = creating new)
    var existingWindow: ScheduleWindow? = nil

    @State private var label: String = ""
    @State private var startHour: Int = 7
    @State private var startMinute: Int = 0
    @State private var endHour: Int = 11
    @State private var endMinute: Int = 0
    @State private var activeDays: Set<Int> = [1,2,3,4,5,6,7]

    private let dayNames = ["S", "M", "T", "W", "T", "F", "S"]
    private let dayFullNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    var body: some View {
        ZStack {
            (Color(hex: "#0D0D17") ?? .black).ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text(existingWindow == nil ? "New Time Block" : "Edit Time Block")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.white.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                Divider().background(.white.opacity(0.08))

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {

                        // Label
                        fieldGroup("Label") {
                            TextField("e.g. Morning Focus", text: $label)
                                .textFieldStyle(.plain)
                                .padding(10)
                                .background(.white.opacity(0.07))
                                .cornerRadius(8)
                                .foregroundColor(.white)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.1)))
                        }

                        // Time Range
                        fieldGroup("Time Range") {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Start")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.white.opacity(0.4))
                                    timePicker(hour: $startHour, minute: $startMinute)
                                }

                                Image(systemName: "arrow.right")
                                    .foregroundColor(.white.opacity(0.3))
                                    .padding(.top, 16)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("End")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.white.opacity(0.4))
                                    timePicker(hour: $endHour, minute: $endMinute)
                                }

                                Spacer()
                            }
                            .padding(.horizontal, 4)
                        }

                        // Days
                        fieldGroup("Active Days") {
                            HStack(spacing: 6) {
                                ForEach(0..<7) { i in
                                    let weekday = i + 1
                                    let isActive = activeDays.contains(weekday)
                                    Button(action: {
                                        if isActive { activeDays.remove(weekday) }
                                        else { activeDays.insert(weekday) }
                                    }) {
                                        Text(dayFullNames[i])
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(isActive ? .black : .white.opacity(0.5))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(isActive ? Color.cyan : Color.white.opacity(0.07))
                                            .cornerRadius(7)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Quick day presets
                        HStack(spacing: 8) {
                            dayPreset("Weekdays", days: [2,3,4,5,6])
                            dayPreset("Weekends", days: [1,7])
                            dayPreset("Every Day", days: [1,2,3,4,5,6,7])
                        }
                    }
                    .padding(20)
                }

                Divider().background(.white.opacity(0.08))

                // Save Button
                Button(action: save) {
                    Text(existingWindow == nil ? "Add Block" : "Save Changes")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            label.trimmingCharacters(in: .whitespaces).isEmpty || activeDays.isEmpty
                            ? Color.cyan.opacity(0.4) : Color.cyan
                        )
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
                .disabled(label.trimmingCharacters(in: .whitespaces).isEmpty || activeDays.isEmpty)
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
        }
        .frame(width: 400, height: 460)
        .onAppear {
            if let w = existingWindow {
                label = w.label
                startHour = w.startHour
                startMinute = w.startMinute
                endHour = w.endHour
                endMinute = w.endMinute
                activeDays = Set(w.activeDays)
            }
        }
    }

    // MARK: - Time Picker

    private func timePicker(hour: Binding<Int>, minute: Binding<Int>) -> some View {
        HStack(spacing: 4) {
            Picker("", selection: hour) {
                ForEach(0..<24, id: \.self) { h in
                    let period = h < 12 ? "AM" : "PM"
                    let display = h == 0 ? 12 : (h > 12 ? h - 12 : h)
                    Text(String(format: "%d %@", display, period)).tag(h)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(width: 80)
            .background(.white.opacity(0.07))
            .cornerRadius(6)

            Text(":")
                .foregroundColor(.white.opacity(0.4))

            Picker("", selection: minute) {
                ForEach([0, 15, 30, 45], id: \.self) { m in
                    Text(String(format: "%02d", m)).tag(m)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(width: 60)
            .background(.white.opacity(0.07))
            .cornerRadius(6)
        }
    }

    // MARK: - Helper Views

    @ViewBuilder
    private func fieldGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.35))
            content()
        }
    }

    private func dayPreset(_ label: String, days: [Int]) -> some View {
        Button(action: { activeDays = Set(days) }) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.white.opacity(0.07))
                .cornerRadius(6)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.1)))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Save

    private func save() {
        let trimmed = label.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !activeDays.isEmpty else { return }

        if let existing = existingWindow {
            var updated = existing
            updated.label = trimmed
            updated.startHour = startHour
            updated.startMinute = startMinute
            updated.endHour = endHour
            updated.endMinute = endMinute
            updated.activeDays = Array(activeDays).sorted()
            appSettings.updateScheduleWindow(updated)
        } else {
            let window = ScheduleWindow(
                label: trimmed,
                startHour: startHour,
                startMinute: startMinute,
                endHour: endHour,
                endMinute: endMinute,
                activeDays: Array(activeDays).sorted(),
                isEnabled: true
            )
            appSettings.addScheduleWindow(window)
        }
        blockEngine.evaluateSchedule()
        dismiss()
    }
}
