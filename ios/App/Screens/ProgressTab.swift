import Core
import Storage
import SwiftUI

/// Progress: today, the month, the week, last week in short, streaks, all time.
struct ProgressTab: View {
    let model: AppModel
    @State private var showsRules = false
    @State private var year: Journal.Year?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Page(title: "Progress") {
            TodayCard(model: model)
            if let journal = model.totals.journal {
                if let year = Self.review(journal) { YearCard(year: year) { self.year = year } }
                MonthCalendar(journal: journal, frozen: model.hidesStreaks ? [] : Set(model.today.streak.frozen))
                BreakBars(journal: journal)
                if let week = journal.lastWeek { WeekCard(days: week.days, sum: week.sum, medals: medals(in: week.days)) }
            }
            if !model.hidesStreaks { streaks }
            section("All time") {
                StatTile(value: model.totals.reps.formatted(), label: "Reps")
                if model.totals.steps > 0 {
                    StatTile(value: model.totals.steps.formatted(), label: "Steps in breaks")
                }
            }
            rules
        }
        .sheet(item: $year) { year in
            if let journal = model.totals.journal {
                YearReview(year: year, journal: journal, medals: medals(inYear: year.number))
            }
        }
    }

    /// Demo data shows it only with `-year YES`, the year most of its three weeks are in: on 1 January this one is still empty.
    private static func review(_ journal: Journal) -> Journal.Year? {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "year") { return journal.year(Month(containing: journal.today - 11).year, atLeast: 0) }
        if UserDefaults.standard.string(forKey: "demo") != nil { return nil }
        #endif
        return journal.yearInReview
    }

    private func medals(in days: Range<Int>) -> [GivenAward] {
        model.totals.awards.filter { days.contains($0.at.dayNumber) }.newestOfEachRecord
    }

    private func medals(inYear year: Int) -> [GivenAward] {
        model.totals.awards.filter { Month(containing: $0.at.dayNumber).year == year }.newestOfEachRecord
    }

    @ViewBuilder private var streaks: some View {
        let streak = model.today.streak
        section("Day streak") {
            StatTile(value: "\(streak.current)", label: "Current", highlight: true)
            StatTile(value: "\(streak.best)", label: "Best")
        }
        if streak.best == 0 {
            Text("Finish half of a day's breaks to start a streak.").type(.bodySm).foregroundStyle(AppColor.textMuted)
        }
        FreezePanel(streak: streak)
        section("Rep streak") {
            StatTile(value: model.totals.repStreak.formatted(), label: "Current")
            StatTile(value: model.totals.bestRepStreak.formatted(), label: "Best")
        }
    }

    /// Long, so only for those who ask.
    private var rules: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: Motion.base)) { showsRules.toggle() }
            } label: {
                HStack(spacing: Space.xs) {
                    Text("How this is counted").type(.bodyStrong, control: true)
                    Image(systemName: "chevron.down").fontWeight(.bold)
                        .rotationEffect(.degrees(showsRules ? 180 : 0)).accessibilityHidden(true)
                }
                .frame(minHeight: Size.touch).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppColor.accentInk)
            .accessibilityValue(showsRules ? Text("Open") : Text("Closed"))
            if showsRules {
                Group {
                    if model.hidesStreaks {
                        Text("A day counts when you finish at least half of its breaks.")
                    } else {
                        Text("A day counts when you finish at least half of its breaks. Days off do not break the streak. If you change the schedule during the day, doing all that is left is enough too.")
                        Text("A day that counts gives a bolt, a full day two. Ten bolts make a freeze, and you can have two. A missed work day uses one by itself, and the streak stays.")
                    }
                    Text("A full day has every break done or passed.")
                    if !model.hidesStreaks {
                        Text("Reps in a row until you skip or miss a break. A pass is fine, and so is a walk. Reps you counted yourself are left out.")
                    }
                }
                .type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder tiles: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(title).type(.titleSm).accessibilityAddTraits(.isHeader)
            StatStrip(tiles: tiles)
        }
    }
}

/// The ring, and how far the day is.
private struct TodayCard: View {
    let model: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize

    private var tally: DayTally? { model.totals.journal.map { $0[$0.today].tally } }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.sm)) : AnyLayout(HStackLayout(spacing: Space.md))
        layout {
            if model.today.slots > 0 { DayRing(done: model.today.completed, total: model.today.slots) }
            VStack(alignment: .leading, spacing: Space.xxs) {
                state.type(.titleSm)
                if typeSize.isAccessibilitySize, model.today.slots > 0 {
                    Text("\(model.today.completed) of \(model.today.slots) breaks").type(.bodySm).accessibilityHidden(true)
                }
                if !onlyWalks {
                    Fact(value: "\(model.today.squats)", label: "Squats")
                    Fact(value: "\(model.today.pushups)", label: "Push-ups")
                }
                if onlyWalks || model.today.steps > 0 { Fact(value: "\(model.today.steps)", label: "Steps") }
            }
        }
        .panel()
    }

    private var state: Text {
        guard let tally, tally.slots > 0 else {
            if model.schedule?.enabled == false { return Text("Time off") }
            return model.today.startsTomorrow ? Text("Today") : Text("Rest day")
        }
        if tally.isPerfect { return Text("Full day") }
        if tally.counts { return Text("The day counts") }
        return tally.left.map { Text("\($0) more and the day counts") } ?? Text("Today")
    }

    private var onlyWalks: Bool { model.schedule?.moves == [.walk] && model.today.reps == 0 }
}

/// Last week in short. Dark in both schemes, so that it stands out.
struct WeekCard: View {
    let days: Range<Int>
    let sum: Journal.Sum
    let medals: [GivenAward]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Last week").type(.titleSm).accessibilityAddTraits(.isHeader)
                Text(verbatim: days.dates(.wide)).type(.bodySm).foregroundStyle(AppColor.textMuted)
            }
            Rising { progress in
                HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                    CountingNumber(Double(sum.breaks) * progress).type(.display).foregroundStyle(AppColor.accentInk)
                    Text("Breaks").type(.body)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Breaks: \(sum.breaks)"))
            MoveRows(sum: sum)
            if let best = sum.best {
                FactRow(
                    label: "Best day",
                    value: "\(best.day.dayDate.formatted(Date.gmt.weekday(.wide)).startingBig), \(best.breaks.breaks)")
            }
            MedalRow(medals: medals)
        }
        .panel()
        .foregroundStyle(AppColor.text)
        .environment(\.colorScheme, .dark)
    }
}

/// Reps and steps, and what they are like: storeys climbed, kilometres walked.
struct MoveRows: View {
    let sum: Journal.Sum

    var body: some View {
        if sum.squats > 0 {
            let storeys = Award.Climb.storeys(of: sum.squats)
            FactRow(
                label: "Squats", value: sum.squats.formatted(),
                detail: storeys > 0 ? "About \(storeys) floors up" : nil)
        }
        if sum.pushups > 0 { FactRow(label: "Push-ups", value: sum.pushups.formatted()) }
        if sum.steps > 0 {
            FactRow(
                label: "Steps", value: sum.steps.formatted(),
                detail: "About \(Award.length(Double(sum.steps * Award.Walk.centimetresAStep) / 100_000, .kilometers)) on foot")
        }
    }
}

/// Medals as pictures. How many is said.
struct MedalRow: View {
    let medals: [GivenAward]

    var body: some View {
        if !medals.isEmpty {
            VStack(alignment: .leading, spacing: Space.xs) {
                Divider().overlay(AppColor.border)
                Text("Medals: \(medals.count)").type(.bodySm).foregroundStyle(AppColor.textMuted)
                FlowLayout { ForEach(medals, id: \.self) { MedalPicture(award: $0.award, side: Size.medalRow) } }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

extension [GivenAward] {
    /// Of each record only the newest.
    var newestOfEachRecord: [GivenAward] {
        var records: Set<String> = []
        return filter { medal in medal.award.record.map { records.insert($0).inserted } ?? true }
    }
}

extension Int {
    var breaks: String { String(localized: "\(self) breaks") }
    var days: String { String(localized: "\(self) days") }
}

extension Date {
    /// The day on this phone's calendar, numbered from 1970-01-01.
    var dayNumber: Int {
        let seconds = timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: self))
        return Int((seconds / 86400).rounded(.down))
    }
}
