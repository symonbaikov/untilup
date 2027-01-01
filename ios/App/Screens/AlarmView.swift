import Core
import SwiftUI

/// The alarm. The break is waiting, for a moment or for hours. The system's alert has been answered, or it still rings above the open app.
struct AlarmView: View {
    let model: AppModel
    let record: BreakRecord
    @AccessibilityFocusState private var titleFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Work is over: no alarm calls any more, and the user says whether the last one is still to be done.
    private var isOver: Bool { model.workEnds.map { $0 <= .now } ?? false }

    var body: some View {
        // Again when work ends, and every so often for "Waits since".
        TimelineView(.periodic(from: .now, by: 15)) { time in page(now: time.date) }
            .screenStyle()
            .onAppear { titleFocused = true }
            .task(id: record.id) { await model.lookForSteps() }
    }

    private func page(now: Date) -> some View {
        ScrollView {
            VStack(spacing: Space.md) {
                Text("Up you get").type(.title).accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                if now.timeIntervalSince(record.scheduledAt) >= 120, !record.isExtra {
                    Text("Waiting since \(record.scheduledAt.formatted(date: .omitted, time: .shortened))").type(.body).foregroundStyle(AppColor.textMuted)
                }
                if isOver {
                    Text("Your work day is over. Do the last break, or end the day: then it counts as skipped.").type(.body)
                }
                if record.isWalk {
                    Text("\(record.stepsTarget - record.stepsDone) steps to walk").type(.titleSm)
                    Text("Take the phone with you. It counts your steps.").type(.body)
                }
                ForEach(record.exercises, id: \.self) { exercise in
                    let left = record.target(exercise) - record.done(exercise)
                    if left > 0 {
                        Text(exercise.toDo(left)).type(.titleSm)
                        Text(exercise.placement).type(.body)
                    }
                }
                if record.exercises.count > 1, record.exercises.allSatisfy({ record.done($0) < record.target($0) }) {
                    Text("In any order. The camera sees which one you are doing.").type(.body)
                }
                if let steps = model.stepsBefore { StepsBefore(steps: steps) { model.countStepsBefore() } }
                // It cannot return while it still rings.
                if !model.isRinging, record.graceUntil != nil {
                    GraceText(until: record.graceUntil) {
                        record.isEarly(at: .now) ? "An alarm rings in \($0) s if you do not start" : "Alarm returns in \($0) s"
                    }
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
                // In the largest letters four buttons would leave no room for what there is to do.
                if typeSize.isAccessibilitySize { BreakExits(model: model, record: record, isOver: isOver).padding(.top, Space.md) }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(Space.lg)
            .padding(.top, Space.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Space.md) {
                AppButton(isOver ? "Do the last one" : record.isWalk ? "Start walking" : "Start the set", fill: true) { model.startSet() }
                if !typeSize.isAccessibilitySize { BreakExits(model: model, record: record, isOver: isOver) }
            }
            .padding(Space.lg)
            .background(AppColor.bg)
        }
    }
}

/// The user has just walked, so the break may be done already.
private struct StepsBefore: View {
    let steps: Int
    let onCount: () -> Void

    var body: some View {
        VStack(spacing: Space.sm) {
            Text("You have just walked").type(.bodyStrong).accessibilityAddTraits(.isHeader)
            Text("\(steps) steps in the last ten minutes.").type(.bodySm)
            AppButton("Count it as my break", kind: .secondary, fill: true, action: onCount)
        }
        .frame(maxWidth: .infinity)
        .panel()
        // It comes a moment after the screen.
        .onAppear { AccessibilityNotification.Announcement(String(localized: "You have just walked")).post() }
    }
}

/// Seconds until the alarm returns, ticking.
struct GraceText: View {
    let until: Date?
    let text: (Int) -> LocalizedStringKey

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { time in
            Text(text(until.secondsLeft(at: time.date))).monospacedDigit()
        }
    }
}

extension Date? {
    func secondsLeft(at now: Date) -> Int {
        max(0, Int((self?.timeIntervalSince(now) ?? 0).rounded(.up)))
    }
}

extension Exercise {
    func toDo(_ count: Int) -> LocalizedStringKey {
        switch self {
        case .squats: "\(count) squats to do"
        case .pushups: "\(count) push-ups to do"
        }
    }
}
