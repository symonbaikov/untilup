import Core
import SwiftUI

/// How the break ended.
struct DoneView: View {
    let model: AppModel
    let record: BreakRecord
    @AccessibilityFocusState private var titleFocused: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var mark = Size.medal

    @Environment(\.dynamicTypeSize) private var typeSize

    private var passed: Bool { record.status == .busySkip }
    /// Not after a pass: there is nothing to be glad about.
    private var hasBoar: Bool { !passed && !model.hidesBoar }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                if hasBoar {
                    // From edge to edge, and up to the top: a leap must not hit a line.
                    BoarStage(story: model.story, mane: model.mane, side: typeSize.isAccessibilitySize ? Size.boarSmall : Size.boar, over: Space.xxl * 2)
                        .padding(.horizontal, -Space.lg)
                } else {
                    Image(systemName: passed ? "calendar.circle.fill" : "checkmark.circle.fill").resizable().scaledToFit()
                        .frame(width: mark, height: mark)
                        .foregroundStyle(passed ? AppColor.textMuted : AppColor.success)
                        .accessibilityHidden(true)
                }
                Text(passed ? "Back to your meeting" : record.isWalk ? "Walk finished" : "Set finished").type(.title).accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                    .accessibilityIdentifier(hasBoar ? "done-\(model.story.rawValue)" : "done")
                if passed {
                    Notice(
                        title: "Meeting pass used",
                        message: model.hidesStreaks
                            ? "Passes left today: \(model.passesLeft)."
                            : "This break will not hurt your streak. Passes left today: \(model.passesLeft).")
                        .multilineTextAlignment(.leading)
                } else if record.walkByHand {
                    Text("You said you walked, so the break counts. The phone counted \(record.stepsDone) steps.")
                } else if record.isWalk {
                    Text("\(record.stepsDone) steps logged")
                } else {
                    ForEach(record.exercises, id: \.self) { Text($0.logged(record.done($0))) }
                    if record.byHand > 0 {
                        Text(model.hidesStreaks
                            ? "You counted \(record.byHand) yourself. They count for your day, but not for all-time reps and rep medals."
                            : "You counted \(record.byHand) yourself. They count for your day, but not for the rep streak, all-time reps and rep medals.")
                            .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    }
                }
                ForEach(model.newAwards, id: \.self) { medal in
                    Label {
                        Text("New medal: \(medal.award.title(medal.value))")
                    } icon: {
                        MedalPicture(award: medal.award, side: Size.medalRow)
                    }
                    .type(.bodyStrong)
                    .foregroundStyle(AppColor.onStreakSoft)
                    .panel(AppColor.streakSoft, radius: Radius.md)
                }
                if let gain = model.gain, !model.hidesStreaks { GainLine(gain: gain, streak: model.today.streak) }
                StatStrip {
                    if record.isWalk {
                        StatTile(value: "\(model.today.steps)", label: "Steps today", highlight: !passed)
                    } else {
                        StatTile(value: "\(model.today.reps)", label: "Reps today", highlight: !passed)
                    }
                    if !model.hidesStreaks {
                        StatTile(value: "\(model.today.streak.current)", label: "Day streak")
                    }
                }
            }
            .multilineTextAlignment(.center)
            .padding(Space.lg)
            .padding(.top, hasBoar ? 0 : Space.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            AppButton("Back to Today", fill: true) { model.leaveDone() }
                .padding(Space.lg)
                .background(AppColor.bg)
        }
        .screenStyle()
        .onAppear {
            titleFocused = true
            // Nobody looks at the phone while walking.
            if record.isWalk, !passed { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        }
    }
}

/// The day counts now, or is full. A line, no screen of its own: nobody has to tap for it.
private struct GainLine: View {
    let gain: AppModel.Gain
    let streak: DayStreak

    var body: some View {
        VStack(spacing: Space.xs) {
            switch gain {
            case .bolts:
                BoltRow(bolts: streak.bolts)
                Text("Bolts for the next freeze: \(streak.bolts) of \(DayStreak.boltsAFreeze)").type(.bodySm)
            case .freeze:
                Image(systemName: "snowflake").type(.title).foregroundStyle(AppColor.ice).accessibilityHidden(true)
                Text("Ten bolts made a freeze. In stock: \(streak.freezes)").type(.bodySm)
            }
        }
        .frame(maxWidth: .infinity)
        .panel(radius: Radius.md)
    }
}

extension Exercise {
    fileprivate func logged(_ count: Int) -> LocalizedStringKey {
        switch self {
        case .squats: "\(count) squats logged"
        case .pushups: "\(count) push-ups logged"
        }
    }
}
