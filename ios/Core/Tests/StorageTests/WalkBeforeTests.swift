import Core
import Foundation
import GRDB
import Testing
@testable import Storage

/// A walk of the last ten minutes, taken as the break.
extension StorageTests {
    private func ringing(_ minute: Int = 600, after seconds: Double = 0) throws -> (id: UUID, grace: GraceChange) {
        guard case .ringing(let id, let grace) = try contact(slotAlarmAgain(minute), after: seconds) else { throw CancellationError() }
        return (id, grace)
    }

    private func take(_ id: UUID, _ steps: Int = 140, at seconds: Double) throws -> [UUID]? {
        try store.finishAsWalked(id, steps: steps, now: at(seconds), calendar: calendar)
    }

    @Test func aWalkBeforeTheAlarmIsTheBreak() throws {
        _ = try slotAlarm()
        try finish([580])
        try store.setCountsWalks(true)
        let (id, grace) = try ringing()
        #expect(try store.timeBefore(id, now: at(5)) == DateInterval(start: at(-595), end: at(5)))
        #expect(try take(id, at: 8) == [grace.id])
        #expect(try take(id, at: 9) == nil)
        let walk = try #require(try store.record(id))
        #expect(walk.status == .completed && walk.isWalk && walk.walkedBefore && !walk.walkByHand)
        // No more than a walk of the app has, and no reps.
        #expect(walk.stepsDone == 100 && walk.squatsTarget == 0 && walk.squatsDone == 0)
        let day = try store.summary(now: at(20), calendar: calendar)
        #expect(day.completed == 2 && day.steps == 100 && day.reps == 10)
        let totals = try store.totals(now: at(20), calendar: calendar)
        #expect(totals.reps == 10 && totals.repStreak == 10 && totals.steps == 100)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE break_id IS NOT NULL") == 0)
        #expect(try store.openBreak() == nil)
    }

    @Test func offByItselfAndOnlyWithTheSwitch() throws {
        let (id, _) = try ring()
        #expect(try !store.countsWalks())
        #expect(try store.timeBefore(id, now: at(5)) == nil && take(id, at: 5) == nil)
        try store.setCountsWalks(true)
        #expect(try store.timeBefore(id, now: at(5)) != nil)
        // Another schedule leaves the switch alone.
        _ = try store.save(walks, system: store.registeredAlarmIDs(), now: at(6), calendar: calendar)
        #expect(try store.countsWalks())
        #expect(try store.record(id)?.status == .ringing)
    }

    @Test func tooFewStepsAreNoBreak() throws {
        let (id, _) = try ring()
        try store.setCountsWalks(true)
        #expect(try take(id, 99, at: 5) == nil)
        #expect(try store.record(id)?.squatsTarget == 10)
        #expect(try take(id, 100, at: 5) != nil)
    }

    /// Steps up to the end of a break that is done are not counted again.
    @Test func theSameStepsAreNotTwoBreaks() throws {
        _ = try slotAlarm()
        try store.setCountsWalks(true)
        let (first, _) = try ringing(580, after: -1200)
        #expect(try take(first, at: -1190) != nil)
        // An extra one does the same.
        let (second, _) = try ringing()
        #expect(try store.timeBefore(second, now: at(3)) == DateInterval(start: at(-597), end: at(3)))
        #expect(try take(second, at: 4) != nil)
        let (third, _) = try ringing(620, after: 1200)
        try store.db.write { try $0.execute(sql: "UPDATE breaks SET ended_at = ? WHERE id = ?", arguments: [self.at(1100).ms, second.uuidString]) }
        #expect(try store.timeBefore(third, now: at(1203)) == DateInterval(start: at(1100), end: at(1203)))
    }

    /// Reps that were counted would be lost, and nobody was called to an early one.
    @Test func notWithRepsInTheSetAndNotEarly() throws {
        _ = try slotAlarm()
        try store.setCountsWalks(true)
        let early = try begin(-300)
        #expect(try store.timeBefore(early, now: at(-290)) == nil && take(early, at: -290) == nil)
        _ = try store.saveReps(early, .squats, done: 10, now: at(-200), calendar: calendar)
        let (id, _) = try ringing(620, after: 1200)
        _ = try store.saveReps(id, .squats, done: 1, now: at(1210), calendar: calendar)
        #expect(try store.timeBefore(id, now: at(1211)) == nil && take(id, at: 1211) == nil)
        #expect(try store.record(id)?.squatsDone == 1)
        _ = try store.skipOpenBreaks(now: at(1220), calendar: calendar)
        #expect(try store.timeBefore(id, now: at(1221)) == nil && take(id, at: 1221) == nil)
    }

    /// Who is to walk and has just done so need not go again.
    @Test func alsoForABreakThatIsAWalk() throws {
        let (id, _) = try ringWalk()
        try store.setCountsWalks(true)
        _ = try steps(id, 12, at: 10)
        #expect(try take(id, at: 20) != nil)
        #expect(try store.record(id)?.stepsDone == 100)
    }

    /// As with every break that is done late.
    @Test func takenLateItMovesTheRestOfTheDay() throws {
        let (id, _) = try ring()
        try store.setCountsWalks(true)
        #expect(try take(id, at: 240) != nil)
        #expect(try value("SELECT next_at FROM shifts") == at(240 + 1200).ms)
    }

    /// What was asked for was not done, so it comes next. The walk had its turn.
    @Test func whatItReplacedKeepsItsTurn() throws {
        var turns = schedule
        turns.mission = .turns
        turns.turns = [.squats, .pushups]
        _ = try store.save(turns, system: [], now: at(-7200), calendar: calendar)
        try store.setCountsWalks(true)
        let (first, _) = try ringing()
        let asked = try #require(try store.record(first)).exercises
        #expect(asked.count == 1)
        #expect(try take(first, at: 5) != nil)
        let (second, _) = try ringing(620, after: 1200)
        #expect(try store.record(second)?.exercises == asked)
    }

    @Test func itGivesNoMedalForRepsOrForBeingQuick() throws {
        let day = Schedule(workDays: WorkDays(mask: tuesday)!, startMinute: 590, endMinute: 640, interval: 30)
        let alarms = try store.save(day, system: [], now: at(-7200), calendar: calendar).add
        try store.setCountsWalks(true)
        for alarm in alarms {
            let seconds = Double(alarm.minute - 600) * 60
            guard case .ringing(let id, _) = try contact(alarm.id, after: seconds) else { Issue.record("no break"); return }
            _ = try store.startMission(id, now: at(seconds + 2), calendar: calendar)
            #expect(try take(id, at: seconds + 5) != nil)
        }
        #expect(try store.summary(now: at(3000), calendar: calendar).streak.current == 1)
        #expect(try medals() == ["breaks_1", "perfect_week"])
    }

    @Test func aCopyBringsTheSwitch() throws {
        let (id, _) = try ring()
        try store.setCountsWalks(true)
        _ = try take(id, at: 5)
        let new = try BreakStore(DatabaseQueue())
        try new.putBack(HistoryCopy(store.copy()), now: at(100), calendar: calendar)
        #expect(try new.countsWalks() && new.record(id)?.walkedBefore == true)
    }
}
