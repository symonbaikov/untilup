import Testing
@testable import Core

@Suite struct DayStreakTests {
    let good = DayTally(slots: 4, completed: 2, busySkips: 0)
    let bad = DayTally(slots: 4, completed: 1, busySkips: 0)
    let off = DayTally(slots: 0, completed: 0, busySkips: 0)

    @Test func halfOfTheBreaksAndOneRealSet() {
        #expect(good.counts)
        #expect(!bad.counts)
        #expect(DayTally(slots: 4, completed: 1, busySkips: 1).counts)
        #expect(!DayTally(slots: 4, completed: 0, busySkips: 2).counts)
        #expect(!DayTally(slots: 5, completed: 2, busySkips: 0).counts)
        #expect(!off.counts)
    }

    /// In a row up to today, all in one month: 2026-12-01 is day 20788.
    func streak(_ past: [DayTally], today: DayTally, first: Int = 20_788, freezesFrom start: Int? = nil) -> DayStreak {
        let days = Dictionary(uniqueKeysWithValues: (past + [today]).enumerated().map { ($0.offset + first, $0.element) })
        return DayStreak(days: days, today: first + past.count, freezesFrom: start)
    }

    let full = DayTally(slots: 4, completed: 3, busySkips: 1)
    /// So late that all of the past has the old rule.
    let never = 30_000

    @Test func daysOffNeitherAddNorBreak() {
        #expect(streak([good, off, off, good], today: off) == DayStreak(current: 2, best: 2, bolts: 2))
    }

    @Test func aFreezeKeepsTheStreakAndTheSecondMissedDayEndsIt() {
        #expect(streak([good, good, bad, good], today: off)
            == DayStreak(current: 3, best: 3, freezes: 0, bolts: 3, frozen: [20_790], frozenNow: [20_790]))
        // The next streak has nothing frozen behind it.
        #expect(streak([good, good, bad, good, bad, good], today: off)
            == DayStreak(current: 1, best: 3, freezes: 0, bolts: 4, frozen: [20_790]))
    }

    @Test func aFreezeIsKeptWhenThereIsNoStreakAndForDaysOff() {
        #expect(streak([bad, bad], today: bad) == DayStreak())
        #expect(streak([bad, good, bad, good], today: off).frozen == [20_790])
        #expect(streak([good, bad], today: bad).frozen == [20_789])
        let left = DayTally(slots: 4, completed: 0, busySkips: 0, lost: 1, isOff: true)
        #expect(streak([good, left, off], today: bad) == DayStreak(current: 1, best: 1, bolts: 1))
    }

    @Test func tenBoltsAreAFreezeAndTwoAreTheMost() {
        #expect(streak(Array(repeating: good, count: 9), today: off) == DayStreak(current: 9, best: 9, bolts: 9))
        #expect(streak(Array(repeating: good, count: 10), today: off) == DayStreak(current: 10, best: 10, freezes: 2))
        // Two for a full day. The eleventh is not lost.
        #expect(streak([good] + Array(repeating: full, count: 5), today: off) == DayStreak(current: 6, best: 6, freezes: 2, bolts: 1))
        // Nothing is added to a full stock.
        #expect(streak(Array(repeating: full, count: 30), today: off) == DayStreak(current: 30, best: 30, freezes: 2))
        // After a freeze is used they count again.
        let used = streak(Array(repeating: full, count: 5) + [bad, bad, full], today: off)
        #expect(used == DayStreak(current: 6, best: 6, freezes: 0, bolts: 2, frozen: [20_793, 20_794], frozenNow: [20_793, 20_794]))
    }

    @Test func bothFreezesUsedAndTheThirdDayEndsIt() {
        let past = Array(repeating: full, count: 5) + [bad, bad, bad]
        #expect(streak(past, today: off) == DayStreak(current: 0, best: 5, freezes: 0, frozen: [20_793, 20_794]))
    }

    @Test func todayGivesItsBoltsAtOnce() {
        #expect(streak([good], today: bad).worth == 11)
        #expect(streak([good], today: good).worth == 12)
        #expect(streak([good], today: full).worth == 13)
    }

    /// The rule before the freezes: one missed day a month passes.
    @Test func daysBeforeTheFreezesKeepTheOldRule() {
        #expect(streak([full, good, bad, good], today: off, freezesFrom: never) == DayStreak(current: 3, best: 3))
        #expect(streak([good, good, bad, good, bad, good], today: off, freezesFrom: never) == DayStreak(current: 1, best: 3))
        // From 2026-12-30: one bad day on the 31st, one on January 1.
        #expect(streak([good, bad, bad, good], today: off, first: 20_817, freezesFrom: never) == DayStreak(current: 2, best: 2))
    }

    @Test func theFreezesBeginInTheMiddle() {
        // The month's day is used, then the first freeze, and nothing is left for the third.
        #expect(streak([good, bad, good, bad, good], today: off, freezesFrom: 20_790)
            == DayStreak(current: 3, best: 3, freezes: 0, bolts: 2, frozen: [20_791], frozenNow: [20_791]))
        #expect(streak([good, bad, good, bad, good, bad], today: off, freezesFrom: 20_790).current == 0)
    }

    @Test func todayAddsButCannotBreak() {
        #expect(streak([good, good], today: bad) == DayStreak(current: 2, best: 2, bolts: 2))
        #expect(streak([good, good], today: good) == DayStreak(current: 3, best: 3, bolts: 3))
        #expect(streak([], today: bad) == DayStreak())
    }

    /// A freeze saves the streak and nothing else.
    @Test func aFrozenDayIsMissedForTheWeek() {
        // 2026-12-07 to 2026-12-11, a Monday to a Friday.
        let days = Dictionary(uniqueKeysWithValues: [full, bad, full, full].enumerated().map { ($0.offset + 20_794, $0.element) })
        let week = Week(today: 20_797, workDays: WorkDays(mask: 31)!, days: days, frozen: [20_795])
        #expect(week.marks == [.counted, .frozen, .counted, .counted, .upcoming, .rest, .rest])
        #expect(week.goal.state == .missed && week.goal.done == 3)
    }

    /// The schedule changed during the day. What was left then is enough.
    @Test func theRestOfADayIsEnough() {
        func day(_ rest: DayTally.Rest?, completed: Int = 2) -> DayTally {
            DayTally(slots: 8, completed: completed, busySkips: 0, lost: 8 - completed, rest: rest)
        }
        #expect(!day(nil).counts)
        #expect(day(.init(slots: 2, answered: 2)).counts)
        #expect(!day(.init(slots: 3, answered: 2)).counts)
        #expect(!day(.init(slots: 0, answered: 0)).counts)
        // Only passes
        #expect(!day(.init(slots: 2, answered: 2), completed: 0).counts)
        // The clean week still needs every break
        #expect(!day(.init(slots: 2, answered: 2)).isPerfect)
    }

    @Test func aDayThatEndsInTimeOffNeverBreaksTheStreak() {
        let left = DayTally(slots: 4, completed: 0, busySkips: 0, lost: 1, isOff: true)
        #expect(streak([good, left, good], today: off) == DayStreak(current: 2, best: 2, bolts: 2))
        let done = DayTally(slots: 4, completed: 4, busySkips: 0, isOff: true)
        #expect(streak([good, done], today: off) == DayStreak(current: 2, best: 2, bolts: 3))
    }
}
