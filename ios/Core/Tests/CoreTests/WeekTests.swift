import Testing
@testable import Core

@Suite struct WeekTests {
    /// 2026-12-21, a Monday.
    let monday = 20_808
    let workDays = WorkDays(mask: 0b0011111)!
    let perfect = DayTally(slots: 4, completed: 3, busySkips: 1)
    let good = DayTally(slots: 4, completed: 2, busySkips: 0, lost: 2)
    let bad = DayTally(slots: 4, completed: 1, busySkips: 0, lost: 3)

    func week(_ today: Int, _ days: [Int: DayTally]) -> Week {
        Week(today: monday + today, workDays: workDays, days: shifted(days))
    }

    func shifted(_ days: [Int: DayTally]) -> [Int: DayTally] {
        Dictionary(uniqueKeysWithValues: days.map { ($0.key + monday, $0.value) })
    }

    @Test func marksFollowTheWeek() {
        let pending = DayTally(slots: 4, completed: 1, busySkips: 0)
        #expect(
            week(2, [0: good, 1: bad, 2: pending]).marks
                == [.counted, .notCounted, .today, .upcoming, .upcoming, .rest, .rest])
        #expect(week(2, [2: good]).marks.prefix(3) == [.rest, .rest, .counted])
        // Sunday, a day off
        #expect(week(6, [4: good]).marks.suffix(3) == [.counted, .rest, .rest])
        // Last week does not show
        #expect(week(0, [-1: good, -3: good]).marks.first == .rest)
    }

    @Test func theGoalNeedsEveryBreakOfEveryWorkDay() {
        let pending = DayTally(slots: 4, completed: 1, busySkips: 0)
        #expect(week(1, [0: perfect, 1: pending]).goal == .init(done: 1, total: 5, state: .open))
        #expect(week(1, [0: good, 1: pending]).goal == .init(done: 0, total: 5, state: .missed))
        #expect(week(1, [0: perfect, 1: good]).goal.state == .missed)
        #expect(week(1, [1: pending]).goal.state == .missed)  // set up on a Tuesday
        let all = [0: perfect, 1: perfect, 2: perfect, 3: perfect, 4: perfect]
        #expect(week(4, all).goal == .init(done: 5, total: 5, state: .reached))
        #expect(week(6, all).goal.state == .reached)
        #expect(week(3, all.filter { $0.key < 4 }).goal == .init(done: 4, total: 5, state: .open))
        // Passes alone are no clean day
        #expect(!DayTally(slots: 2, completed: 0, busySkips: 2).isPerfect)
    }

    @Test func runOfWeeks() {
        func run(_ today: Int, _ days: [Int: DayTally]) -> Int {
            Week.run(today: monday + today, workDays: workDays, days: shifted(days)).best
        }
        var days: [Int: DayTally] = [:]
        for week in -3...0 { for day in 0..<5 { days[week * 7 + day] = good } }
        #expect(run(4, days) == 4)
        #expect(run(6, days) == 4)
        #expect(run(3, days.filter { $0.key < 4 }) == 3)  // Friday is still to come
        days[4] = DayTally(slots: 4, completed: 1, busySkips: 0)
        #expect(run(4, days) == 3)
        days[4] = good
        days[-10] = bad
        #expect(run(4, days) == 2)
        // A week without breaks is skipped over
        days[-10] = good
        for day in -7 ..< -2 { days[day] = nil }
        #expect(run(4, days) == 3)
    }

    @Test func timeOffIsLeftOutOfTheGoal() {
        let away = DayTally(slots: 0, completed: 0, busySkips: 0, isOff: true)
        let leaving = DayTally(slots: 1, completed: 0, busySkips: 0, lost: 1, isOff: true)
        // Monday and Tuesday away, back on Wednesday
        #expect(week(2, [0: away, 1: away, 2: perfect]).goal == .init(done: 1, total: 3, state: .open))
        #expect(week(4, [0: away, 1: away, 2: perfect, 3: perfect, 4: perfect]).goal.state == .reached)
        // Left on Thursday after a missed alarm
        #expect(week(4, [0: perfect, 1: perfect, 2: perfect, 3: leaving, 4: away]).goal.state == .reached)
        #expect(week(3, [0: perfect, 1: perfect, 2: perfect, 3: leaving]).marks[3] == .rest)
        // A break missed on a day at work still ends it
        #expect(week(2, [0: away, 1: good, 2: perfect]).goal.state == .missed)
        // Two days of five are no clean week
        #expect(week(4, [0: perfect, 1: perfect, 2: away, 3: away, 4: away]).goal
            == .init(done: 2, total: 2, state: .missed))
        #expect(week(1, [0: away, 1: away]).goal.state == .open)
        #expect(week(2, [0: away, 1: away, 2: away]).goal.state == .missed)  // out of reach already
        #expect(week(6, [0: away, 1: away, 2: away, 3: away, 4: away]).goal.total == 0)
    }

    @Test func timeOffDoesNotEndARunOfWeeks() {
        var days: [Int: DayTally] = [:]
        for week in -3...0 { for day in 0..<5 { days[week * 7 + day] = good } }
        days[-9] = DayTally(slots: 2, completed: 0, busySkips: 0, lost: 2, isOff: true)
        days[-8] = DayTally(slots: 0, completed: 0, busySkips: 0, isOff: true)
        #expect(Week.run(today: monday + 4, workDays: workDays, days: shifted(days)) == (4, 4))
    }
}
