import Core
import Storage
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
    /// The new medal shown large. Not after a pass: no fanfare on the way into a meeting. It stands in the panel below then.
    private var medal: GivenAward? {
        guard !passed else { return nil }
        let largest = Award.largest(of: model.newAwards.map(\.award))
        return model.newAwards.first { $0.award == largest }
    }
    @State private var hasLanded = false

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                if let medal {
                    MedalScene(medal: medal, story: hasBoar ? model.story : nil, mane: model.mane, isSmall: typeSize.isAccessibilitySize) { hasLanded = true }
                    VStack(spacing: Space.xxs) {
                        Text("New medal: \(medal.award.title(medal.value))").type(.title).accessibilityAddTraits(.isHeader)
                        Text(medal.award.reason).foregroundStyle(AppColor.textMuted)
                    }
                    .opacity(hasLanded ? 1 : 0)
                } else if hasBoar {
                    // From edge to edge, and up to the top: a leap must not hit a line.
                    BoarStage(story: model.story, mane: model.mane, side: typeSize.isAccessibilitySize ? Size.boarSmall : Size.boar, over: Space.xxl * 2)
                        .padding(.horizontal, -Space.lg)
                } else {
                    Image(systemName: passed ? "bell.slash.circle.fill" : "checkmark.circle.fill").resizable().scaledToFit()
                        .frame(width: mark, height: mark)
                        .foregroundStyle(passed ? AppColor.textMuted : AppColor.success)
                        .accessibilityHidden(true)
                }
                Text(passed ? "No problem" : record.isWalk ? "Walk finished" : "Set finished").type(medal == nil ? .title : .titleSm).accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                    .accessibilityIdentifier(hasBoar ? "done-\(model.story.rawValue)" : "done")
                if passed {
                    Notice(
                        title: "Pass used",
                        message: model.hidesStreaks
                            ? "Passes left today: \(model.passesLeft)."
                            : "This break will not hurt your streak. Passes left today: \(model.passesLeft).")
                        .multilineTextAlignment(.leading)
                } else if record.walkByHand {
                    Text("You said you walked, so the break counts. The phone counted \(record.stepsDone) steps.")
                } else if record.walkedBefore {
                    Text("You had just walked, so the break counts. \(record.stepsDone) steps logged.")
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
                // Said, since a late one moves the rest of the day, and some of it past the end of work.
                if !record.isExtra, model.today.upcoming.isEmpty, model.today.hold == nil {
                    Text("That was the last break today.").type(.bodySm).foregroundStyle(AppColor.textMuted)
                }
                let others = model.newAwards.filter { $0 != medal }
                if !others.isEmpty {
                    // Side by side they are seen without scrolling, unless the letters are large.
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.md)) : AnyLayout(HStackLayout(alignment: .top, spacing: Space.sm))
                    layout {
                        ForEach(others, id: \.self) { one in
                            VStack(spacing: Space.xs) {
                                MedalPicture(award: one.award, side: Size.medalRow)
                                Text("New medal: \(one.award.title(one.value))").type(.bodySmStrong)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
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
            .padding(.top, medal != nil || hasBoar ? 0 : Space.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            AppButton("Back to Today", fill: true) { model.leaveDone() }
                .padding(Space.lg)
                .background(AppColor.bg)
        }
        .nightSky(medal != nil)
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
