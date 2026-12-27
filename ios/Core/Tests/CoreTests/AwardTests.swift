import Foundation
import Testing
@testable import Core

@Suite struct AwardTests {
    /// 2026-12-01, a Tuesday.
    let first = 20_788
    let workDays = WorkDays(mask: 0b0011111)!
    let good = DayTally(slots: 4, completed: 2, busySkips: 0)
    let bad = DayTally(slots: 4, completed: 1, busySkips: 0, lost: 3)

    func done(_ day: Int, squats: Int = 10, pushups: Int = 0, steps: Int = 0) -> DoneBreak {
        DoneBreak(day: day, endedAt: Date(timeIntervalSince1970: Double(day) * 86400), squats: squats, pushups: pushups, steps: steps)
    }

    /// `count` breaks on each day, and nothing known of the days.
    func history(_ counts: [Int], squats: Int = 10) -> History {
        let breaks = counts.enumerated().flatMap { day, count in (0..<count).map { _ in done(first + day, squats: squats) } }
        return History(breaks: breaks, days: [:], workDays: workDays, today: first + counts.count)
    }

    /// The work days of December 2026 up to `today`, of which `counted` count.
    func december(_ counted: Int, today: Int, from start: Int = 0, workDays: WorkDays = WorkDays(mask: 0b0011111)!) -> History {
        let all = (first + start...today).filter { workDays.contains(dayNumber: $0) }
        let days = Dictionary(uniqueKeysWithValues: all.enumerated().map { ($0.element, $0.offset < counted ? good : bad) })
        return History(breaks: all.map { done($0) }, days: days, workDays: workDays, today: today)
    }

    func months(_ history: History) -> [Award] {
        history.earned().map(\.award).filter { if case .month = $0 { true } else { false } }
    }

    @Test func monthsFollowTheCalendar() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        for day in stride(from: -800, through: 40_000, by: 1) {
            let c = calendar.dateComponents([.year, .month], from: Date(timeIntervalSince1970: Double(day) * 86400))
            let month = Month(containing: day)
            guard month.year == c.year, month.number == c.month, month.days.contains(day)
            else { Issue.record("day \(day)"); return }
        }
        #expect(Month(year: 2028, number: 2).days.count == 29)
        #expect(Month(year: 2026, number: 12).next == Month(year: 2027, number: 1))
    }

    @Test func codesReadBack() {
        let all: [Award] = Award.repSteps.map { .reps($0) } + Award.breakSteps.map { .breaks($0) }
            + Award.Climb.allCases.map { .climb($0) } + Award.Walk.allCases.map { .walk($0) } + Award.Lift.allCases.map { .lift($0) }
            + [.month(Month(year: 2026, number: 12)), .cleanWeek, .fourWeeks, .bestDay(20_810), .bestWeek(20_808),
               .backAgain, .afterMeeting, .firstRing, .ahead, .lightning, .inSpite, .allInOne, .dayOff, .overcoming]
        #expect(Set(all.map(\.code)).count == all.count)
        for award in all { #expect(Award(code: award.code) == award) }
        // As on phones since the first version
        #expect(Award(code: "reps_100") == .reps(100))
        #expect(Award(code: "perfect_week") == .cleanWeek && Award(code: "four_weeks") == .fourWeeks)
        for code in ["", "reps_", "reps_x", "month_2026", "climb_k2", "lift_ant", "something"] { #expect(Award(code: code) == nil) }
    }

    @Test func weights() {
        #expect(Award.Lift.allCases.map(\.pushups) == [50, 150, 875, 3000])
        #expect(Award.Lift.allCases.map(\.kilograms) == [2000, 6000, 35_000, 120_000])
    }

    /// Ten push-ups a break: the car comes with the fifth, and only push-ups are weighed.
    @Test func pushupsAddUpToACar() {
        func lifts(_ count: Int, squats: Int = 0) -> [Award] {
            History(breaks: (0..<count).map { done(first + $0, squats: squats, pushups: 10) }, days: [:], workDays: workDays, today: first + 20)
                .earned().map(\.award).filter { if case .lift = $0 { true } else { false } }
        }
        #expect(lifts(4, squats: 10) == [])
        #expect(lifts(5) == [.lift(.car)])
        #expect(lifts(15) == [.lift(.car), .lift(.elephant)])
        let some = History(breaks: [done(first, squats: 0, pushups: 10)], days: [:], workDays: workDays, today: first)
        #expect(some.next(given: [], moves: [.walk]).contains(.init(.lift(.car), done: 10, total: 50)))
        #expect(some.next(given: [.lift(.car)], moves: [.pushups]).contains(.init(.lift(.elephant), done: 10, total: 150)))
        // Nobody who only squats is asked for push-ups.
        #expect(!history([4]).next(given: [], moves: [.squats]).contains { $0.award == .lift(.car) })
    }

    @Test func heightsAndDistances() {
        #expect(Award.Climb.allCases.map(\.squats) == [825, 2070, 12015, 22123])
        #expect(Award.Walk.allCases.map(\.steps) == [14286, 30140])
    }

    @Test func aTotalIsReachedWithOneBreak() {
        let history = self.history([4, 4, 4])
        let ten = history.earned().first { $0.award == .breaks(10) }
        #expect(ten?.by?.id == history.breaks[9].id)
        #expect(history.earned().contains { $0.award == .reps(100) && $0.by?.id == history.breaks[9].id })
        // Two at once
        let big = self.history([1], squats: 600).earned().map(\.award)
        #expect(big.contains(.reps(100)) && big.contains(.reps(500)) && !big.contains(.reps(1000)))
    }

    @Test func aRecordNeedsDaysToBeat() {
        func days(_ counts: [Int]) -> [Int] {
            self.history(counts).earned().compactMap { if case .bestDay(let day) = $0.award { day - first } else { nil } }
        }
        #expect(days([1, 2, 3, 4, 5]) == [])
        #expect(days([1, 2, 3, 2, 1, 4]) == [5])
        #expect(days([3, 3, 3, 3, 3, 3, 3]) == [])  // as good is not better
        #expect(days([3, 3, 3, 3, 3, 4, 4, 5]) == [5, 7])
        #expect(days([3, 0, 3, 0, 3, 0, 4]) == [])  // days without a break are none
        let history = self.history([3, 3, 3, 3, 3, 6])
        let record = history.earned().first { $0.award == .bestDay(first + 5) }
        #expect(record?.by?.id == history.breaks[18].id)  // the fourth of that day
        #expect(history.value(of: .bestDay(first + 5)) == 6)
    }

    @Test func aRecordWeekNeedsWeeksToBeat() {
        // Mondays 2026-12-07, 14 and 21
        func weeks(_ reps: [Int]) -> [Int] {
            let breaks = reps.enumerated().map { done(first + 6 + $0.offset * 7, squats: $0.element) }
            return History(breaks: breaks, days: [:], workDays: workDays, today: first + 30).earned()
                .compactMap { if case .bestWeek(let monday) = $0.award { (monday - first - 6) / 7 } else { nil } }
        }
        #expect(weeks([10, 20]) == [])
        #expect(weeks([10, 20, 30]) == [2])
        #expect(weeks([10, 0, 30]) == [])  // a week of walks only
    }

    /// December 2026 has 23 work days, so 12 are needed.
    @Test func aMonthNeedsHalfOfItsWorkDays() {
        let month = Award.month(Month(year: 2026, number: 12))
        #expect(months(december(11, today: first + 30)) == [])
        #expect(months(december(12, today: first + 30)) == [month])
        // In any order, and as soon as it is so.
        #expect(months(december(12, today: first + 15)) == [month])
        #expect(months(december(11, today: first + 14)) == [])
        // Set up on the 21st: nine work days are left.
        #expect(months(december(9, today: first + 30, from: 20)) == [])
        #expect(months(december(4, today: first + 30, workDays: WorkDays(mask: 1)!)) == [month])  // four Mondays, two needed
    }

    @Test func timeOffIsNoReasonForAMedal() {
        var days = december(3, today: first + 2).days
        for day in first + 3...first + 30 { days[day] = DayTally(slots: 0, completed: 0, busySkips: 0, isOff: true) }
        let history = History(breaks: [], days: days, workDays: workDays, today: first + 30)
        #expect(months(history) == [])
    }

    @Test func theNextMonthWhenThisOneIsOutOfReach() {
        func next(_ history: History, given: Set<Award> = []) -> History.Goal? {
            history.next(given: given, moves: [.squats]).first { if case .month = $0.award { true } else { false } }
        }
        let december = Award.month(Month(year: 2026, number: 12)), january = Award.month(Month(year: 2027, number: 1))
        #expect(next(self.december(3, today: first + 7)) == .init(december, done: 3, total: 12))
        #expect(next(self.december(0, today: first + 20)) == .init(january, done: 0, total: 11))
        #expect(next(self.december(12, today: first + 20), given: [december]) == .init(january, done: 0, total: 11))
    }

    @Test func backAgainAfterAWeekWithoutABreak() {
        func back(_ active: [Int], _ days: [Int: DayTally]) -> Int? {
            let history = History(
                breaks: active.map { done(first + $0) },
                days: Dictionary(uniqueKeysWithValues: days.map { (first + $0.key, $0.value) }), workDays: workDays,
                today: first + 30)
            return history.earned().first { $0.award == .backAgain }?.by.map { $0.day - first }
        }
        #expect(back([0, 8], [0: good, 8: good]) == 8)
        #expect(back([0, 7], [0: good, 7: good]) == nil)  // six days between
        #expect(back([0], [0: good]) == nil)
        // One break on the first day back, a real day after it.
        #expect(back([0, 8, 9], [0: good, 8: bad, 9: good]) == 9)
    }

    @Test func onlyTheNextOfEachKind() {
        let history = self.history([4, 4, 4])  // 12 breaks, 120 squats
        let given: Set<Award> = [.breaks(1), .breaks(10), .reps(100)]
        let goals = history.next(given: given, moves: [.squats])
        #expect(goals.map(\.award) == [
            .breaks(25), .reps(500), .climb(.eiffelTower), .ahead, .fourWeeks, .month(Month(year: 2026, number: 12)),
        ])
        #expect(goals[0] == .init(.breaks(25), done: 12, total: 25) && goals[0].left == 13)
        // Who walks is asked for steps and not for reps.
        let walker = History(breaks: [done(first, squats: 0, steps: 100)], days: [:], workDays: workDays, today: first)
        #expect(walker.next(given: [.breaks(1)], moves: [.walk]).map(\.award).prefix(2) == [.breaks(10), .walk(.tenKilometres)])
        #expect(!walker.next(given: [], moves: [.walk]).contains { $0.award == .reps(100) || $0.award == .climb(.eiffelTower) })
        // A walk starts with the answer to its alarm: nothing to be quick with.
        #expect(history.next(given: [.ahead, .firstRing], moves: [.squats]).contains { $0.award == .lightning })
        #expect(!walker.next(given: [.ahead, .firstRing], moves: [.walk]).contains { $0.award == .lightning })
        // The last one of a kind leaves nothing.
        let all = Set(Award.breakSteps.map { Award.breaks($0) })
        #expect(!history.next(given: all, moves: [.squats]).contains { if case .breaks = $0.award { true } else { false } })
    }

    /// `done` makes a break of the schedule; this one is on top of it.
    private func extra(_ day: Int, _ moves: Set<Move> = [.squats]) -> DoneBreak {
        DoneBreak(day: day, endedAt: Date(timeIntervalSince1970: Double(day) * 86400), isExtra: true, moves: moves)
    }

    @Test func aBreakOnADayOffIsByChoice() {
        let weekend = (first...first + 6).first { !workDays.contains(dayNumber: $0) }!
        func given(_ one: DoneBreak, _ days: [Int: DayTally] = [:]) -> Bool {
            History(breaks: [one], days: days, workDays: workDays, today: first + 20).earned().contains { $0.award == .dayOff && $0.by == one }
        }
        #expect(given(extra(weekend)))
        // It was a work day then, whatever the schedule says today.
        #expect(!given(extra(weekend), [weekend: good]))
        #expect(!given(extra(first)))
        #expect(!given(done(weekend)))
        // Time off, in the middle of the week.
        var off = DayTally(slots: 0, completed: 0, busySkips: 0)
        off.isOff = true
        #expect(given(extra(first), [first: off]))
    }

    @Test func allThreeInOneDay() {
        func by(_ breaks: [DoneBreak]) -> DoneBreak? {
            History(breaks: breaks, days: [:], workDays: workDays, today: first + 20).earned().first { $0.award == .allInOne }?.by
        }
        let last = extra(first, [.walk])
        #expect(by([extra(first, [.squats, .pushups]), last, extra(first, [.walk])]) == last)
        #expect(by([extra(first), extra(first, [.pushups]), last]) == last)
        #expect(by([extra(first), extra(first, [.pushups]), extra(first + 1, [.walk])]) == nil)
    }

    /// Only what this user can get, and one after the other.
    @Test func theSpecialOnesComeInTurn() {
        let before: Set<Award> = [.ahead, .firstRing, .lightning, .afterMeeting]
        func next(_ given: Set<Award>, _ moves: Set<Move>, _ days: WorkDays) -> Award? {
            let all: [Award] = [.inSpite, .dayOff, .allInOne]
            return History(breaks: [], days: [:], workDays: days, today: first).next(given: before.union(given), moves: moves).map(\.award).first(where: all.contains)
        }
        #expect(next([], [.squats, .pushups, .walk], workDays) == .inSpite)
        #expect(next([.inSpite], [.squats, .pushups, .walk], workDays) == .dayOff)
        #expect(next([.inSpite], [.squats, .pushups, .walk], .everyDay) == .allInOne)
        #expect(next([], [.squats], .everyDay) == nil)
        #expect(next([], [.walk], workDays) == .dayOff)
    }

    @Test("of several the one that took longest is shown large")
    func largest() {
        #expect(Award.largest(of: []) == nil)
        #expect(Award.largest(of: [.firstRing, .reps(100), .breaks(10)]) == .reps(100))
        #expect(Award.largest(of: [.bestDay(5), .bestWeek(3)]) == .bestWeek(3))
        #expect(Award.largest(of: [.bestDay(5), .breaks(1)]) == .breaks(1))
        #expect(Award.largest(of: [.reps(10_000), .climb(.everest)]) == .climb(.everest))
        #expect(Award.largest(of: [.cleanWeek, .lift(.car), .walk(.tenKilometres)]) == .lift(.car))
        #expect(Award.largest(of: [.lightning, .reps(100)]) == .lightning)
        #expect(Award.largest(of: [.climb(.everest), .overcoming]) == .overcoming)
        // The first of equals.
        #expect(Award.largest(of: [.ahead, .firstRing]) == .ahead)
    }
}
