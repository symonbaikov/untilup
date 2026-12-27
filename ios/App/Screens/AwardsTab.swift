import Core
import Storage
import SwiftUI

/// Awards: this week's goal, the medals, and the next one of each kind.
struct AwardsTab: View {
    let model: AppModel
    @State private var open: AwardSheet.Content?
    /// Three in a row on the narrowest phone.
    @ScaledMetric(relativeTo: .body) private var column = Size.medalColumn

    var body: some View {
        Page(title: "Awards") {
            if let goal = model.totals.week?.goal, goal.total > 0 {
                ChallengeCard(
                    label: "This week", title: "Clean sweep", detail: "Finish or pass every break this week.",
                    done: goal.done, total: goal.total, progress: progress(goal))
            }
            if !medals.isEmpty {
                heading("Medals: \(medals.count)")
                FlowLayout {
                    ForEach(medals, id: \.self) { medal in
                        Medal(
                            award: medal.award, figure: medal.award.figure(medal.value), name: medal.award.name,
                            title: medal.award.title(medal.value)
                        ) { open = .given(medal) }
                        .frame(width: column)
                    }
                }
            }
            heading("Next")
            VStack(alignment: .leading, spacing: Space.md) {
                ForEach(model.totals.goals, id: \.award) { goal in
                    GoalRow(
                        award: goal.award, title: goal.award.title().startingBig, left: goal.toGo, done: goal.done,
                        total: goal.total
                    ) { open = .goal(goal) }
                }
            }
            .panel()
            Text("A new best day or best week earns a medal too, every time.")
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
        }
        #if DEBUG
        .onAppear {
            guard let code = Demo.openMedal else { return }
            open = medals.first { $0.award.code.hasPrefix(code) }.map { .given($0) }
                ?? model.totals.goals.first { $0.award.code.hasPrefix(code) }.map { .goal($0) }
        }
        #endif
        .sheet(item: $open) { AwardSheet(content: $0, earlier: earlier(than: $0)) }
    }

    /// Of each record only the newest: the ones before it are on its sheet.
    private var medals: [GivenAward] { model.totals.awards.newestOfEachRecord }

    private func earlier(than content: AwardSheet.Content) -> [GivenAward] {
        guard case .given(let medal) = content, let record = medal.award.record else { return [] }
        return model.totals.awards.filter { $0.award.record == record && $0 != medal }
    }

    private func heading(_ text: LocalizedStringKey) -> some View {
        Text(text).type(.titleSm).accessibilityAddTraits(.isHeader)
    }

    private func progress(_ goal: Week.Goal) -> LocalizedStringKey {
        switch goal.state {
        case .open: "\(goal.done) of \(goal.total) work days"
        case .reached: "Every work day done. Earned."
        case .missed: "\(goal.done) of \(goal.total) work days. A new week starts on Monday."
        }
    }
}

/// When a medal was earned and what for, or what is left to it.
struct AwardSheet: View {
    enum Content: Identifiable {
        case given(GivenAward), goal(History.Goal)

        var award: Award {
            switch self {
            case .given(let medal): medal.award
            case .goal(let goal): goal.award
            }
        }
        var id: String { award.code }
    }

    let content: Content
    /// Records this one beat, the newest first.
    let earlier: [GivenAward]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                switch content {
                case .given(let medal):
                    TurningMedal(award: medal.award, engraving: medal.at.formatted(date: .numeric, time: .omitted))
                    text(medal.award.title(medal.value), medal.award.reason)
                    Text("Earned on \(medal.at.formatted(date: .long, time: .omitted))").type(.bodyStrong)
                    if !earlier.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text("Before that").type(.label).foregroundStyle(AppColor.textMuted)
                            ForEach(earlier, id: \.self) { old in
                                HStack {
                                    Text(old.at, format: .dateTime.day().month().year())
                                    Spacer()
                                    Text(verbatim: (old.value ?? 0).formatted()).type(.bodyStrong)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .panel()
                    }
                case .goal(let goal):
                    TurningMedal(award: goal.award)
                    text(goal.award.title(), goal.award.reason)
                    ProgressTrack(done: goal.done, total: goal.total).accessibilityHidden(true)
                    Text(verbatim: goal.toGo).type(.bodyStrong)
                }
            }
            .multilineTextAlignment(.center)
            .padding(Space.lg)
            .padding(.top, Space.md)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            AppButton("Got it", fill: true) { dismiss() }.padding(Space.lg).background(AppColor.bg)
        }
        .screenStyle()
        // Half a screen would hide larger text behind the button.
        .presentationDetents([.large])
    }

    @ViewBuilder private func text(_ title: String, _ reason: LocalizedStringKey) -> some View {
        Text(verbatim: title.startingBig).type(.titleSm).accessibilityAddTraits(.isHeader)
        Text(reason).foregroundStyle(AppColor.textMuted)
    }
}

extension Award {
    /// The kind of record, of which only the newest is shown.
    var record: String? {
        switch self {
        case .bestDay: "day"
        case .bestWeek: "week"
        default: nil
        }
    }

    /// The big line under a medal: a number, or a name that needs none.
    func figure(_ value: Int?) -> String {
        switch self {
        case .reps(let count), .breaks(let count): count.formatted()
        case .walk(.tenKilometres): Self.length(10, .kilometers)
        case .cleanWeek: 1.formatted()
        case .fourWeeks: 4.formatted()
        case .month(let month): month.date.formatted(Date.gmt.month(.wide)).startingBig
        case .bestDay, .bestWeek: (value ?? 0).formatted()
        case .climb, .walk, .lift, .backAgain, .afterMeeting, .firstRing, .ahead, .lightning, .inSpite, .allInOne, .dayOff, .overcoming: title().startingBig
        }
    }

    /// The small line below it.
    var name: String? {
        switch self {
        case .reps: String(localized: "reps")
        case .breaks(1): String(localized: "break")
        case .breaks: String(localized: "breaks")
        case .climb(let climb): Self.length(Double(climb.metres), .meters)
        case .walk(.tenKilometres): String(localized: "on foot")
        case .walk(.halfMarathon): Self.length(21.1, .kilometers)
        case .lift(let lift): Self.mass(lift.kilograms)
        case .month(let month): month.date.formatted(Date.gmt.year())
        case .cleanWeek: String(localized: "clean week")
        case .fourWeeks: String(localized: "week run")
        case .bestDay: String(localized: "best day")
        case .bestWeek: String(localized: "best week")
        case .backAgain, .afterMeeting, .firstRing, .ahead, .lightning, .inSpite, .allInOne, .dayOff, .overcoming: nil
        }
    }

    /// In one line, as it stands in a sentence.
    func title(_ value: Int? = nil) -> String {
        switch self {
        case .climb(.eiffelTower): String(localized: "Eiffel Tower")
        case .climb(.burjKhalifa): String(localized: "Burj Khalifa")
        case .climb(.montBlanc): String(localized: "Mont Blanc")
        case .climb(.everest): String(localized: "Everest")
        case .walk(.halfMarathon): String(localized: "half marathon")
        case .lift(.car): String(localized: "car")
        case .lift(.elephant): String(localized: "elephant")
        case .lift(.brachiosaurus): String(localized: "dinosaur")
        case .lift(.blueWhale): String(localized: "blue whale")
        case .month(let month): month.date.formatted(Date.gmt.month(.wide).year())
        case .bestDay: String(localized: "best day, \(value ?? 0) breaks")
        case .bestWeek: String(localized: "best week, \(value ?? 0) reps")
        case .backAgain: String(localized: "back again")
        case .afterMeeting: String(localized: "after the meeting")
        case .firstRing: String(localized: "first ring")
        case .ahead: String(localized: "ahead")
        case .lightning: String(localized: "lightning")
        case .inSpite: String(localized: "pushed through")
        case .allInOne: String(localized: "all in one day")
        case .dayOff: String(localized: "by choice")
        case .overcoming: String(localized: "overcoming")
        case .reps, .breaks, .walk, .cleanWeek, .fourWeeks: "\(figure(value)) \(name ?? "")"
        }
    }

    var reason: LocalizedStringKey {
        switch self {
        case .reps: "All reps the camera has counted."
        case .breaks: "All breaks you have done: sets, walks and extra ones."
        case .climb: "All your squats added up, at about 40 cm each. Only those the camera counted."
        case .walk: "All your steps in breaks added up, at about 70 cm each."
        case .lift: "All your push-ups added up, at about 40 kg each. Only those the camera counted."
        case .month: "At least half of the month's work days, in any order."
        case .cleanWeek: "Every break of a week done or passed. Time off is left out, up to half of the week."
        case .fourWeeks: "Four weeks in a row with at least half of each day's breaks. Time off is left out."
        case .bestDay: "More breaks in one day than ever before."
        case .bestWeek: "More reps in one week than ever before. Only those the camera counted."
        case .backAgain: "You are back, and the first day is done."
        case .afterMeeting: "A break that waited for the end of your meeting, done after it."
        case .firstRing: "Ten breaks for which the alarm had to ring only once."
        case .ahead: "Five breaks done before their alarm."
        case .lightning: "A set begun within ten seconds of its alarm."
        case .inSpite: "The last push-ups were hard, and you finished them."
        case .allInOne: "Squats, push-ups and a walk in one day."
        case .dayOff: "A break on a day off."
        case .overcoming: "Seven days of 20 push-ups every 20 minutes, each day quicker and easier than the one before."
        }
    }

    /// Always metric: the heights are known by it, and no phrase needs another version.
    static func length(_ value: Double, _ unit: UnitLength) -> String {
        Measurement(value: value, unit: unit).formatted(
            .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...1))))
    }

    /// In tonnes from the first one on.
    static func mass(_ kilograms: Int) -> String {
        let large = kilograms >= 1000
        return Measurement(value: large ? Double(kilograms) / 1000 : Double(kilograms), unit: large ? UnitMass.metricTons : .kilograms).formatted(
            .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...1))))
    }
}

extension History.Goal {
    var toGo: String {
        switch award {
        case .reps: String(localized: "\(left) reps to go")
        case .climb: String(localized: "About \(Award.length(Double(left * Award.Climb.centimetresASquat / 100), .meters)) to go")
        case .walk: String(localized: "About \(Award.length(Double(left * Award.Walk.centimetresAStep) / 100_000, .kilometers)) to go")
        case .lift: String(localized: "About \(Award.mass(left * Award.Lift.kilogramsAPushup)) to go")
        case .month: String(localized: "\(left) days to go")
        case .cleanWeek, .fourWeeks: String(localized: "\(left) weeks to go")
        case .breaks, .bestDay, .bestWeek, .backAgain, .afterMeeting, .firstRing, .ahead, .lightning, .inSpite, .allInOne, .dayOff, .overcoming:
            String(localized: "\(left) breaks to go")
        }
    }
}

extension Month {
    var date: Date { days.lowerBound.dayDate }
}

extension Int {
    /// Midnight in Greenwich of a day numbered from 1970-01-01. To be written with `Date.gmt`.
    var dayDate: Date { Date(timeIntervalSince1970: Double(self) * 86400) }
}

extension Date {
    /// For days numbered without a time zone.
    static let gmt = FormatStyle(timeZone: .gmt)
}

extension String {
    /// For a line of its own. In a sentence the same words begin small.
    var startingBig: String { prefix(1).localizedUppercase + dropFirst() }
}
