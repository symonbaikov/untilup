import Core
import SwiftUI

/// Today.
struct TodayView: View {
    let model: AppModel
    @Environment(\.openURL) private var openURL
    @Environment(\.calendar) private var calendar
    @State private var asksHowLong = false

    var body: some View {
        Page(title: "Today") {
            if let schedule = model.schedule {
                notice(schedule)
                if let freeze = model.freeze {
                    FrozenStreakCard(
                        streak: model.today.streak.current, days: freeze.days, left: model.today.streak.freezes,
                        isNew: !freeze.isShown, onClose: model.closeFreeze)
                        .boar(model.hidesBoar ? nil : .thaw, mane: model.mane, isOld: freeze.isShown)
                        .onAppear(perform: model.noteFreezeShown)
                }
                if schedule.enabled {
                    TimelineView(.periodic(from: .now, by: 1)) { time in
                        if let hold = model.today.hold, hold.until > time.date {
                            HoldCard(hold: hold) { Task { await model.endHold() } }
                        } else {
                            let isWorkDay = !schedule.slots(on: time.date, calendar: calendar).isEmpty
                            let content = content(isWorkDay: isWorkDay, now: time.date)
                            CountdownCard(
                                content: content, next: schedule.mission == .turns ? model.today.next?.reps : nil,
                                extra: model.today.next?.isWalk == true ? "Take an extra walk" : "Do an extra set", onStart: start)
                                // One boar is enough: he may be coming out of the ice above.
                                .boar(content.isQuiet && !model.hidesBoar && model.freeze == nil ? .sleep : nil, mane: model.mane)
                        }
                    }
                    if start != nil, model.today.hold == nil, !model.today.upcoming.isEmpty {
                        VStack(spacing: Space.xs) {
                            AppButton("Don't ring for now", kind: .secondary, fill: true) { asksHowLong = true }
                                .holdDialog(model, isPresented: $asksHowLong)
                            Text("For a meeting, a meal or a trip.").type(.bodySm).foregroundStyle(AppColor.textMuted)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                if let week = model.totals.week {
                    WeekStrip(days: week.marks.indices.map {
                        .init(name: Weekday.fullNames[$0], initial: Weekday.initials[$0], mark: model.hidesStreaks && week.marks[$0] == .frozen ? .notCounted : week.marks[$0])
                    })
                }
                StatStrip {
                    let hasBreaks = schedule.enabled && model.today.slots > 0
                    if hasBreaks {
                        StatTile(value: "\(model.today.completed)/\(model.today.slots)", label: "Breaks")
                    }
                    if walks {
                        StatTile(value: "\(model.today.steps)", label: "Steps")
                    }
                    if schedule.moves != [.walk], hasBreaks || model.today.reps > 0 {
                        StatTile(value: "\(model.today.reps)", label: "Reps")
                    }
                    if !model.hidesStreaks {
                        StatTile(value: "\(model.today.streak.current)", label: "Day streak")
                    }
                }
                if schedule.enabled {
                    Text("\(schedule.reps) every \(schedule.interval) minutes")
                        .type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
            }
        }
    }

    /// Also after a walk just taken, though breaks are sets.
    private var walks: Bool { model.schedule?.moves.contains(.walk) == true || model.today.steps > 0 }

    /// Without alarms nothing could call the user back to the set.
    private var start: (() -> Void)? {
        model.alarmAccess == .granted ? { Task { await model.beginEarly() } } : nil
    }

    @ViewBuilder private func notice(_ schedule: Schedule) -> some View {
        if !schedule.enabled {
            Notice(
                title: "Time off",
                message: model.hidesStreaks
                    ? "Nothing rings until you are back." : "Nothing rings until you are back. Your day streak waits.",
               
                icon: "beach.umbrella", action: "I'm back"
            ) {
                Task { if !(await model.setTimeOff(false)) { openSettings() } }
            }
            .boar(model.hidesBoar || model.freeze != nil ? nil : .sleep, mane: model.mane)
        } else if model.alarmAccess == .denied {
            Notice(
                title: "Alarms are not allowed",
                message: "No break can ring until you allow alarms for this app in Settings.",
                action: "Open Settings", onAction: openSettings)
        } else if model.alarmAccess == .needed {
            // Another phone, filled from a backup: the history is there, the alarms and the permission are not.
            Notice(
                title: "No alarm is set", message: "No break can ring until you allow alarms on this phone.",
                action: "Allow"
            ) { save(schedule) }
        } else if model.missingAlarms > 0 {
            Notice(
                title: "Some alarms are not set", message: "A break may not ring.",
                action: "Set them again"
            ) { save(schedule) }
        } else if model.alarmsRestored {
            AlarmsRestoredBanner { model.alarmsRestored = false }
        }
    }

    private func content(isWorkDay: Bool, now: Date) -> CountdownCard.Content {
        // One that has come waits. No other is counted down to, not even in the second before its page is there.
        if model.today.waiting != nil { return .due }
        if model.today.startsTomorrow { return .startsTomorrow }
        if !isWorkDay, model.today.upcoming.isEmpty { return .restDay }
        // Where alarms are not allowed nobody is called, and the next one follows.
        let rings = model.alarmAccess == .granted
        guard let next = model.today.upcoming.first(where: { rings || $0 > now }) else { return .noneLeft }
        guard next > now else { return .due }
        let left = Duration.seconds(next.timeIntervalSince(now).rounded(.up))
        return .counting(
            left.formatted(.time(pattern: left >= .seconds(3600) ? .hourMinuteSecond : .minuteSecond)))
    }

    private func save(_ schedule: Schedule) {
        Task { if !(await model.save(schedule)) { openSettings() } }
    }

    private func openSettings() { openURL(URL(string: UIApplication.openSettingsURLString)!) }
}
