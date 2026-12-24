import Core
import SwiftUI

/// The schedule. First run, and again from Settings.
struct ScheduleView: View {
    let model: AppModel
    @State private var days: Int
    @State private var start: Int
    @State private var end: Int
    @State private var interval: Int
    @State private var mission: Mission
    @State private var saving = false
    @State private var goesOn = false
    @State private var refused = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    init(model: AppModel) {
        self.model = model
        let saved = model.schedule
        _days = State(initialValue: saved?.workDays.mask ?? 0b0011111)
        _start = State(initialValue: saved?.startMinute ?? 9 * 60)
        _end = State(initialValue: saved?.endMinute ?? 17 * 60)
        _interval = State(initialValue: saved?.interval ?? 45)
        _mission = State(initialValue: saved?.mission ?? .squats)
    }

    private var isFirstRun: Bool { model.schedule == nil }

    /// nil while a field is wrong.
    private var draft: Schedule? {
        guard let workDays = WorkDays(mask: days) else { return nil }
        let schedule = Schedule(
            workDays: workDays, startMinute: start, endMinute: end, interval: interval,
            mission: mission, enabled: model.schedule?.enabled ?? true)
        return schedule.hasBreaks ? schedule : nil
    }

    var body: some View {
        Page(title: isFirstRun ? "When do you work?" : "Schedule") {
            section("Work days") {
                DayToggles(names: Weekday.shortNames, mask: $days)
                if days == 0 {
                    Text("Pick at least one day.").type(.bodySm).foregroundStyle(AppColor.danger)
                }
            }
            section("Work hours") {
                TimeField(label: "Starts", minute: $start)
                TimeField(
                    label: "Ends", minute: $end,
                    error: end - start > interval ? nil : "Make the day longer than one interval.")
            }
            section("A break every") {
                ChoiceChips(label: "A break every", options: Schedule.intervals, selection: $interval) {
                    String(localized: "\($0) min")
                }
            }
            section("At each break") {
                ChoiceChips(label: "At each break", options: Mission.allCases, selection: $mission) {
                    String(localized: $0.name)
                }
                if mission == .walk {
                    Text("The phone counts your steps, so take it with you. No camera.")
                        .type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
            }
            if let slots = draft?.slotMinutes, let first = slots.first {
                Text("\(slots.count) breaks a day with \(mission.reps). The first is at \(first.clockTime).")
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
            if model.today.isFinished {
                Text("Today is done and counts. A new schedule starts tomorrow.")
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
            if refused {
                PermissionCard(
                    icon: "alarm", title: "Alarms",
                    why: "Alarms are off, so no break can ring. Turn them on in Settings.",
                    status: .denied
                ) { openURL(URL(string: UIApplication.openSettingsURLString)!) }
            }
            AppButton(isFirstRun ? "Continue" : "Save", fill: true, loading: saving) {
                if isFirstRun { goesOn = true } else { save() }
            }
            .disabled(draft == nil)
        }
        #if DEBUG
        .task {
            guard Demo.current == .permissions else { return }
            try? await Task.sleep(for: .seconds(1.5))
            goesOn = true
        }
        #endif
        .navigationDestination(isPresented: $goesOn) {
            if let draft { PermissionsView(model: model, schedule: draft) }
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(title).type(.titleSm).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func save() {
        guard let draft else { return }
        saving = true
        Task {
            refused = !(await model.save(draft))
            await model.askToCount(draft.mission)
            saving = false
            if !refused, model.error == nil { dismiss() }
        }
    }
}

extension Mission {
    fileprivate var name: LocalizedStringResource {
        switch self {
        case .squats: "Squats"
        case .pushups: "Push-ups"
        case .both: "Both"
        case .walk: "Walk"
        }
    }

    /// What one break asks for, inside a sentence.
    var reps: String {
        switch self {
        case .squats: String(localized: "\(squatsTarget) squats")
        case .pushups: String(localized: "\(pushupsTarget) push-ups")
        case .both: String(localized: "\(squatsTarget) squats and \(pushupsTarget) push-ups")
        case .walk: String(localized: "\(stepsTarget) steps")
        }
    }
}

enum Weekday {
    /// Monday first.
    static let shortNames = mondayFirst(Calendar.current.shortStandaloneWeekdaySymbols)
    static let fullNames = mondayFirst(Calendar.current.standaloneWeekdaySymbols)
    /// One letter, for a column. Not the first of the name: Spanish writes X for Wednesday.
    static let initials = mondayFirst(Calendar.current.veryShortStandaloneWeekdaySymbols)

    private static func mondayFirst(_ names: [String]) -> [String] { Array(names[1...]) + [names[0]] }
}

extension Int {
    /// Minute of the day, in the phone's 12 or 24 hour style.
    var clockTime: String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = .gmt
        return Date(timeIntervalSinceReferenceDate: Double(self * 60)).formatted(style)
    }
}
