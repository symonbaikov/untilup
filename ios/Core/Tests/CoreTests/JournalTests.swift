import Testing
@testable import Core

@Suite struct JournalTests {
    /// 2026-12-24, a Thursday.
    let today = 20_811

    func day(_ done: Int, of slots: Int = 8, passed: Int = 0, off: Bool = false, extra: Int = 0) -> Journal.Day {
        .init(
            tally: DayTally(slots: slots, completed: done, busySkips: passed, lost: slots - done - passed, isOff: off),
            breaks: done + extra, squats: done * 10)
    }

    /// Days before today, today being 0.
    func journal(_ days: [Int: Journal.Day], at shift: Int = 0) -> Journal {
        Journal(days: Dictionary(uniqueKeysWithValues: days.map { (today + $0.key, $0.value) }), today: today + shift)
    }

    @Test func aDayHasFourLevels() {
        #expect(day(0).level == .none)
        #expect(day(3).level == .started)
        #expect(day(4).level == .counted)
        #expect(day(6, passed: 2).level == .full)
        // On a day off, or beyond what is due.
        #expect(day(0, of: 0, extra: 1).level == .started)
        #expect(day(8, extra: 1).extra == 1)
        #expect(Journal.Day().level == .none)
    }

    @Test func aSumLeavesOutRepsCountedByHand() {
        var byHand = day(4)
        byHand.seenSquats = 30
        let sum = journal([-1: day(2), 0: byHand]).sum(today - 1..<today + 1)
        #expect(sum.breaks == 6 && sum.squats == 50 && sum.days == 1)
        #expect(sum.best?.day == today && sum.best?.breaks == 4)
    }

    @Test func theFirstOfEqualDaysIsTheBest() {
        #expect(journal([-2: day(5), -1: day(5)]).sum(today - 7..<today).best?.day == today - 2)
        #expect(journal([:]).sum(today - 7..<today).best == nil)
    }

    @Test func moreMeansMoreThanInAsManyDays() {
        // Last Thursday is -7. Its Friday is not in yet.
        let days = [-10: day(4), -7: day(4), -6: day(8), -3: day(5), 0: day(5)]
        #expect(journal(days).more(in: .week) == 2)
        #expect(journal(days, at: 1).more(in: .week) == nil)
    }

    @Test func lessOrUnfairIsNotSaid() {
        #expect(journal([-10: day(5), 0: day(5)]).more(in: .week) == nil)
        #expect(journal([-10: day(6), 0: day(5)]).more(in: .week) == nil)
        // The app came on a Tuesday.
        #expect(journal([-9: day(1), 0: day(5)]).more(in: .week) == nil)
        // Time off, last week or this one.
        #expect(journal([-10: day(1), -8: day(0, of: 0, off: true), 0: day(5)]).more(in: .week) == nil)
        #expect(journal([-10: day(1), -2: day(0, of: 0, off: true), 0: day(5)]).more(in: .week) == nil)
        // Nothing was done.
        #expect(journal([-10: day(0), 0: day(5)]).more(in: .week) == nil)
    }

    @Test func monthsAreComparedToTheSameDay() {
        let first = Month(year: 2026, number: 11).days.lowerBound - today
        let days = [first: day(2), first + 23: day(2), first + 24: day(8), 0: day(5)]
        #expect(journal(days).more(in: .month) == 1)
        // The 31st against a month of 30 days.
        #expect(journal(days, at: 7).more(in: .month) == nil)
    }

    @Test func aMonthIsCutIntoWeeks() {
        let weeks = Month(year: 2026, number: 12).weeks
        #expect(weeks.map(\.count) == [6, 7, 7, 7, 4])
        #expect(weeks.first?.lowerBound == Month(year: 2026, number: 12).days.lowerBound)
        #expect(Month(year: 2026, number: 12).gap == 1 && Month(year: 2027, number: 2).gap == 0)
        #expect(weeks.last?.upperBound == Month(year: 2027, number: 1).days.lowerBound)
    }

    @Test func monthsBeginWithTheFirstBreak() {
        #expect(journal([:]).months == [Month(year: 2026, number: 12)])
        #expect(journal([-40: day(1), 0: day(1)]).months.map(\.number) == [11, 12])
        // Time off alone is no start.
        #expect(journal([-40: day(0, of: 0, off: true)]).months.count == 1)
    }

    @Test func lastWeekIsTheWholeWeek() {
        let journal = journal([-11: day(8), -10: day(4), -4: day(3), -3: day(8)])
        #expect(journal.lastWeek?.days == today - 10..<today - 3)
        #expect(journal.lastWeek?.sum.breaks == 7)
        #expect(self.journal([-3: day(8)]).lastWeek == nil)
    }

    @Test func aYearIsLookedBackOnAroundItsEnd() {
        let days = Dictionary(uniqueKeysWithValues: (1...12).map { (-$0 - 20, day(8)) })
        #expect(journal(days).yearInReview?.number == 2026)
        #expect(journal(days, at: -10).yearInReview == nil)  // the 14th
        #expect(journal(days, at: -9).yearInReview != nil)
        #expect(journal(days, at: 38).yearInReview?.number == 2026)  // 31 January
        #expect(journal(days, at: 39).yearInReview == nil)
        #expect(journal(days.filter { $0.key < -23 }).yearInReview == nil)  // nine days
        let year = journal(days).year(2026)
        #expect(year?.bestMonth.number == 11 && year?.bestMonthDays == 9)  // 22 to 30 November
        #expect(year?.since == today - 32)
        #expect(journal(days).year(2027) == nil)
    }

    @Test func aDayTellsWhatIsLeftUntilItCounts() {
        func left(_ slots: Int, _ done: Int, passed: Int = 0, lost: Int = 0, rest: DayTally.Rest? = nil) -> Int? {
            DayTally(slots: slots, completed: done, busySkips: passed, lost: lost, rest: rest).left
        }
        #expect(left(8, 0) == 4)
        #expect(left(7, 1) == 3)
        #expect(left(8, 4) == nil)
        #expect(left(0, 0) == nil)
        // Passes alone are not enough.
        #expect(left(4, 0, passed: 2) == 1)
        // Too few left to come.
        #expect(left(8, 1, lost: 5) == nil)
        // After a change of the schedule all that was left is enough.
        #expect(left(8, 1, lost: 5, rest: .init(slots: 2, answered: 0)) == 2)
    }

    /// Doing exactly what is left makes the day count, one less does not.
    @Test func whatIsLeftIsWhatTheRuleAsksFor() {
        for slots in 1...9 {
            for done in 0...slots {
                for passed in 0...slots - done {
                    var tally = DayTally(slots: slots, completed: done, busySkips: passed)
                    guard let left = tally.left else {
                        #expect(tally.counts || done + passed == slots)
                        continue
                    }
                    tally.completed += left - 1
                    #expect(!tally.counts)
                    tally.completed += 1
                    #expect(tally.counts)
                }
            }
        }
    }

    @Test func squatsAreHeight() {
        #expect(Award.Climb.storeys(of: 120) == 16)
        #expect(Award.Climb.storeys(of: 7) == 0)
        #expect(Award.Climb.passed(by: 824) == nil)
        #expect(Award.Climb.passed(by: 825) == .eiffelTower)
        #expect(Award.Climb.passed(by: 2070) == .burjKhalifa)
    }
}
