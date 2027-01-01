import Core
import Foundation
import GRDB
import Testing
@testable import Storage

extension StorageTests {
    var walks: Schedule {
        var walks = schedule
        walks.mission = .walk
        return walks
    }

    /// The alarm at 10:00 is answered at once.
    func ringWalk() throws -> (id: UUID, grace: GraceChange) {
        _ = try store.save(walks, system: [], now: at(-7200), calendar: calendar)
        guard case .ringing(let id, let grace) = try contact(slotAlarmAgain(600), after: 0)
        else { throw CancellationError() }
        return (id, grace)
    }

    func steps(_ id: UUID, _ steps: Int, at seconds: Double, movesAlarm: Bool = true) throws -> RepResult {
        try store.saveSteps(id, steps: steps, movesAlarm: movesAlarm, now: at(seconds), calendar: calendar)
    }

    @Test func aWalkAsksForStepsAndNothingElse() throws {
        let (id, _) = try ringWalk()
        let walk = try #require(try store.record(id))
        #expect(walk.isWalk && walk.stepsTarget == 100)
        #expect(walk.exercises.isEmpty && walk.current == nil)
        // The camera has no say in it.
        #expect(try store.saveReps(id, .squats, done: 10, now: at(5), calendar: calendar) == .ignored)
        #expect(try store.record(id)?.status == .ringing)
    }

    /// Whoever stops the alarm and walks off need not open the app first.
    @Test func stepsCountFromTheFirstAnswer() throws {
        let (id, grace) = try ringWalk()
        #expect(try store.record(id)?.startedAt == slot)
        _ = try store.startMission(id, now: at(20), calendar: calendar)
        #expect(try store.record(id)?.startedAt == slot)
        _ = try contact(grace.id, after: 91)
        #expect(try store.record(id)?.startedAt == slot)
    }

    @Test func aSetStillStartsWithTheSet() throws {
        let (id, _) = try ring()
        #expect(try store.record(id)?.startedAt == nil)
        _ = try store.startMission(id, now: at(20), calendar: calendar)
        #expect(try store.record(id)?.startedAt == at(20))
        #expect(try store.record(id)?.walkTime(until: at(60)) == nil)
    }

    /// The phone reports late, in jumps, and corrects itself.
    @Test func aWalkIsDoneAtItsTargetHoweverTheStepsArrive() throws {
        let (id, _) = try ringWalk()
        _ = try store.startMission(id, now: at(5), calendar: calendar)
        #expect(try steps(id, 60, at: 40) != .ignored)
        #expect(try steps(id, 55, at: 42) == .saved(nil))
        #expect(try store.record(id)?.stepsDone == 60)
        guard case .completed(let cancel) = try steps(id, 137, at: 60) else { Issue.record("not completed"); return }
        #expect(cancel.count == 1)
        #expect(try store.record(id)?.stepsDone == 100)
        #expect(try steps(id, 140, at: 61) == .ignored)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE break_id IS NOT NULL") == 0)
    }

    @Test func onlyNewStepsMoveTheAlarm() throws {
        let (id, grace) = try ringWalk()
        #expect(try steps(id, 10, at: 10) == .saved(nil))  // moved less than 20 s ago
        #expect(try store.record(id)?.graceUntil == grace.at)
        #expect(try steps(id, 10, at: 50) == .saved(nil))  // standing still
        #expect(try store.record(id)?.graceUntil == grace.at)
        guard case .saved(let moved?) = try steps(id, 30, at: 50) else { Issue.record("not moved"); return }
        #expect(moved.at == at(140))
        #expect(moved.stale == [grace.id])
    }

    /// Steps are read before the alarm that rings is answered, and must not replace it.
    @Test func stepsReadWhileTheAlarmRingsLeaveItAlone() throws {
        let (id, grace) = try ringWalk()
        #expect(try steps(id, 40, at: 92, movesAlarm: false) == .saved(nil))
        guard case .ringing(id, let next) = try contact(grace.id, after: 92) else { Issue.record("not ringing"); return }
        #expect(next.at == at(182))
        #expect(try store.record(id)?.stepsDone == 40)
        #expect(try value("SELECT ring_count FROM breaks WHERE status = 'ringing'") == 2)
    }

    /// 100 steps with the phone locked, and the app opened only after the alarm fell silent.
    @Test func aWalkNobodySawIsFoundLater() throws {
        let (id, _) = try ringWalk()
        let time = try #require(try store.record(id)?.walkTime(until: at(400)))
        #expect(time.start == slot && time.end == at(400))
        guard case .completed = try steps(id, 100, at: 400) else { Issue.record("not completed"); return }
        #expect(try store.missAbandonedBreaks(now: at(400), calendar: calendar) == [])
        #expect(try store.record(id)?.status == .completed)
    }

    /// 11:06, and work is over at 11:00: steps are kept, and do not set an alarm.
    @Test func stepsAfterWorkCountWithoutASound() throws {
        let (id, _) = try ringWalk()
        #expect(try steps(id, 60, at: 4000) == .saved(nil))
        #expect(try store.missAbandonedBreaks(now: at(4000), calendar: calendar).count == 1)
        #expect(try store.record(id)?.status == .ringing)
        #expect(try store.summary(now: at(4001), calendar: calendar).steps == 0)
        #expect(try steps(id, 100, at: 5000) == .completed(cancel: []))
    }

    @Test func stepsAreNoReps() throws {
        _ = try slotAlarm()
        try finish([580])
        let ids = try store.registeredAlarmIDs()
        _ = try store.save(walks, system: ids, now: at(-600), calendar: calendar)
        guard case .ringing(let id, _) = try contact(slotAlarmAgain(600), after: 0) else { Issue.record("no alarm"); return }
        _ = try steps(id, 100, at: 60)
        _ = try store.save(schedule, system: store.registeredAlarmIDs(), now: at(100), calendar: calendar)
        try finish([620])
        let day = try store.summary(now: at(1300), calendar: calendar)
        #expect(day.completed == 3)
        #expect(day.reps == 20)
        #expect(day.steps == 100)
        let totals = try store.totals(now: at(1300), calendar: calendar)
        #expect(totals.reps == 20)
        #expect(totals.steps == 100)
        // A walk neither ends the rep streak nor adds to it.
        #expect(totals.repStreak == 20)
    }

    @Test func aDayOfWalksCountsAndGivesNoRepMedal() throws {
        let day = Schedule(workDays: WorkDays(mask: tuesday)!, startMinute: 590, endMinute: 640, interval: 30, mission: .walk)
        for alarm in try store.save(day, system: [], now: at(-7200), calendar: calendar).add {
            let now = at(Double(alarm.minute - 600) * 60)
            guard case .ringing(let id, _) = try store.recordContact(alarmID: alarm.id, now: now, calendar: calendar)
            else { Issue.record("no break"); return }
            _ = try store.saveSteps(id, steps: 100, now: now.addingTimeInterval(60), calendar: calendar)
        }
        #expect(try store.summary(now: at(3000), calendar: calendar).streak.current == 1)
        #expect(try medals() == ["breaks_1", "perfect_week"])
    }

    /// It is the break that is done. What the phone counted stays, and reps lose nothing.
    @Test func saidWalkedFinishesTheBreakAndInventsNoSteps() throws {
        _ = try slotAlarm()
        try finish([580])
        _ = try store.save(walks, system: store.registeredAlarmIDs(), now: at(-600), calendar: calendar)
        guard case .ringing(let id, let grace) = try contact(slotAlarmAgain(600), after: 0)
        else { Issue.record("no alarm"); return }
        _ = try steps(id, 12, at: 10)
        #expect(try store.finishWalkByHand(id, now: at(70), calendar: calendar) == [grace.id])
        #expect(try store.finishWalkByHand(id, now: at(71), calendar: calendar) == nil)
        let walk = try #require(try store.record(id))
        #expect(walk.status == .completed && walk.walkByHand && walk.stepsDone == 12 && walk.byHand == 0)
        let day = try store.summary(now: at(80), calendar: calendar)
        #expect(day.completed == 2 && day.steps == 12)
        let totals = try store.totals(now: at(80), calendar: calendar)
        #expect(totals.reps == 10 && totals.repStreak == 10)
    }

    @Test func aSetCannotBeFinishedAsAWalk() throws {
        let (id, _) = try ring()
        #expect(try store.finishWalkByHand(id, now: at(70), calendar: calendar) == nil)
        #expect(try steps(id, 100, at: 70) == .ignored)
        #expect(try store.record(id)?.status == .ringing)
    }

    /// The break due after a meeting follows the schedule to another exercise.
    @Test func theBreakAfterAHoldBecomesAWalk() throws {
        _ = try slotAlarm()
        _ = try store.beginHold(minutes: 30, now: at(-290), calendar: calendar)
        #expect(try value("SELECT squats_target FROM breaks WHERE status = 'scheduled'") == 10)
        _ = try store.save(walks, system: store.registeredAlarmIDs(), now: at(-280), calendar: calendar)
        #expect(try value("SELECT steps_target FROM breaks WHERE status = 'scheduled'") == 100)
        #expect(try value("SELECT count(*) FROM breaks WHERE status = 'scheduled'") == 1)
    }

    @Test func checksKeepWalksAndSetsApart() {
        let columns = """
            INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target,
              pushups_target, steps_target, steps_done, walk_by_hand, created_at, updated_at)
            VALUES ('a', 'slot', 1, '2026-12-22', 'GMT',
            """
        #expect(rejects("\(columns) 'scheduled', 10, 0, 100, 0, 0, 0, 0)"))
        #expect(rejects("\(columns) 'scheduled', 10, 0, 0, 5, 0, 0, 0)"))
        #expect(rejects("\(columns) 'completed', 0, 0, 100, 99, 0, 0, 0)"))
        #expect(!rejects("\(columns) 'completed', 0, 0, 100, 99, 1, 0, 0)"))
    }

    /// The version on the phone, in the middle of a set, with everything that points at a break.
    @Test func theThirdVersionIsUpgraded() throws {
        let db = try DatabaseQueue()
        try Migrations.migrator.migrate(db, upTo: "v3")
        let done = "00000000-0000-0000-0000-000000000001", open = "00000000-0000-0000-0000-000000000002"
        let grace = "00000000-0000-0000-0000-000000000003"
        try db.write { db in
            try db.execute(sql: """
                INSERT INTO schedule VALUES ('s', 1, 127, 560, 660, 20, 'both', 1, 5, \(at(-86400).ms), 7, 1);
                INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target,
                  pushups_target, squats_done, pushups_done, by_hand, ring_count, grace_until, started_at, created_at, updated_at)
                VALUES ('\(done)', 'slot', \(at(-1200).ms), '2026-12-22', 'GMT', 'completed', 10, 10, 10, 10, 3, 1, NULL,
                    \(at(-1190).ms), \(at(-1200).ms), 0),
                  ('\(open)', 'slot', \(slot.ms), '2026-12-22', 'GMT', 'mission', 10, 0, 4, 0, 0, 1, \(at(90).ms),
                    \(at(9).ms), \(slot.ms), 0);
                INSERT INTO medal_awards VALUES ('m', 'reps_100', '\(done)', 1, 1, 1);
                INSERT INTO alarm_registrations VALUES ('\(grace)', 'grace', NULL, NULL, '\(open)', \(at(90).ms), 0, 0);
                """)
        }
        func shape() throws -> [String] {
            try db.read { try String.fetchAll($0, sql: """
                SELECT type || ' ' || name || ' ' || tbl_name FROM sqlite_master
                WHERE name NOT LIKE 'sqlite_%' ORDER BY 1
                """) }
        }
        let before = try shape()
        let new = try BreakStore(db)
        // Later versions add five tables and lose nothing.
        #expect(try shape() == (before + ["table file_home file_home", "table gaps gaps", "table paces paces", "table shifts shifts", "table stories stories"]).sorted())
        #expect(try db.read { try String.fetchAll($0, sql: "PRAGMA foreign_key_check") }.isEmpty)
        #expect(try db.read { try String.fetchOne($0, sql: "SELECT break_id FROM medal_awards") } == done)
        #expect(try db.read { try String.fetchOne($0, sql: "SELECT break_id FROM alarm_registrations") } == open)
        #expect(try db.read { try Row.fetchOne($0, sql: "SELECT starts_at, waits_for_events, created_at FROM schedule") }
            == ["starts_at": 7, "waits_for_events": 1, "created_at": 5])
        #expect(try new.schedule()?.mission == .both)
        #expect(try new.record(UUID(uuidString: done)!)?.byHand == 3)
        #expect(try new.totals(now: at(1), calendar: calendar).reps == 17)
        let set = try #require(try new.openBreak())
        #expect(set.squatsDone == 4 && set.startedAt == at(9) && !set.isWalk)
        guard case .completed(let cancel) = try new.saveReps(
            UUID(uuidString: open)!, .squats, done: 10, now: at(30), calendar: calendar)
        else { Issue.record("not completed"); return }
        #expect(cancel == [UUID(uuidString: grace)!])
        // Deleting a break still takes its alarm along and leaves its medals: this one was begun ten seconds after its alarm.
        try db.write { try $0.execute(sql: "DELETE FROM breaks WHERE id = ?", arguments: [done]) }
        #expect(try db.read { try Int.fetchOne($0, sql: "SELECT count(*) FROM medal_awards WHERE break_id IS NULL") } == 3)
    }
}
