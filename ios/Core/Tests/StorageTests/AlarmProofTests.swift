import Core
import Foundation
import GRDB
import Testing
@testable import Storage

extension StorageTests {
    func proof(_ seconds: Double, system: Set<UUID>? = nil) throws -> AlarmProof {
        try store.proof(system: system ?? store.registeredAlarmIDs(), now: at(seconds), calendar: calendar)
    }

    @Test func theNextAlarmIsOneTheSystemHas() throws {
        let ten = try slotAlarm()
        #expect(try proof(-60).next == slot)
        #expect(try proof(0).next == at(1200))
        // After the last slot: tomorrow at 9:40.
        #expect(try proof(3000).next == at(86400 - 1200))
        #expect(try proof(-60, system: []).next == nil)
        let rest = try store.registeredAlarmIDs().subtracting([ten])
        #expect(try proof(-60, system: rest).next == at(1200))
    }

    @Test func theAnsweredAlarmIsRemembered() throws {
        #expect(try proof(0).lastAnswer == nil)
        let (id, grace) = try ring()
        #expect(try proof(1).lastAnswer == slot)
        #expect(try proof(1).next == grace.at)
        _ = try contact(grace.id, after: 91)
        #expect(try proof(92).lastAnswer == at(91))
        #expect(try store.record(id)?.status == .ringing)
    }

    @Test func aTestAlarmOpensNoBreakAndSurvivesARepair() throws {
        _ = try slotAlarm()
        try forgetTheFirst(0)
        try finish([600])
        let first = try store.startTest(now: at(100))
        let test = try store.startTest(now: at(110))
        #expect(test.stale == [first.id])
        #expect(try proof(111).test == at(170))
        #expect(try proof(111).next == at(1200))
        #expect(try repair(111) == SlotChanges(add: [], cancel: []))
        #expect(try contact(test.id, after: 171) == .test)
        #expect(try store.openBreak() == nil)
        let after = try proof(172)
        #expect(after.lastAnswer == at(171))
        #expect(after.lastWasTest)
        #expect(after.test == nil)
        #expect(try contact(test.id, after: 173) == .ignored)
    }

    @Test func aTestNobodyAnsweredIsForgottenLater() throws {
        _ = try slotAlarm()
        let test = try store.startTest(now: at(100))
        try repair(170)
        #expect(try proof(171).test == at(160))
        #expect(try repair(500).cancel == [test.id])
        #expect(try proof(501).test == nil)
    }

    /// The version on the phone, in the middle of a set.
    @Test func theSecondVersionIsUpgraded() throws {
        let db = try DatabaseQueue()
        try Migrations.migrator.migrate(db, upTo: "v2")
        let open = "00000000-0000-0000-0000-000000000002", grace = "00000000-0000-0000-0000-000000000003"
        try db.write { db in
            try db.execute(sql: """
                INSERT INTO schedule VALUES ('s', 1, 127, 560, 660, 20, 'squats', 1, \(at(-86400).ms), \(at(-86400).ms), NULL);
                INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target,
                  pushups_target, squats_done, ring_count, grace_until, created_at, updated_at)
                VALUES ('00000000-0000-0000-0000-000000000001', 'slot', \(at(-1200).ms), '2026-12-22', 'GMT',
                    'completed', 10, 0, 10, 1, NULL, \(at(-1200).ms), 0),
                  ('\(open)', 'slot', \(slot.ms), '2026-12-22', 'GMT', 'mission', 10, 0, 4, 1, \(at(90).ms),
                    \(slot.ms), 0);
                INSERT INTO medal_awards VALUES ('m', 'reps_100', '\(open)', 1, 1, 1);
                INSERT INTO alarm_registrations VALUES
                  ('00000000-0000-0000-0000-000000000004', 'slot', 600, 127, NULL, NULL, 0, 0),
                  ('\(grace)', 'grace', NULL, NULL, '\(open)', \(at(90).ms), 0, 0);
                """)
        }
        let new = try BreakStore(db)
        #expect(try new.registeredAlarmIDs().count == 2)
        #expect(try new.openBreak()?.squatsDone == 4)
        #expect(try new.totals(now: at(1), calendar: calendar).reps == 10)
        #expect(try new.proof(system: [], now: at(1), calendar: calendar).lastAnswer == slot)
        guard case .completed(let cancel) = try new.saveReps(
            UUID(uuidString: open)!, .squats, done: 10, now: at(30), calendar: calendar)
        else { Issue.record("not completed"); return }
        #expect(cancel == [UUID(uuidString: grace)!])
        #expect(try db.read { try String.fetchAll($0, sql: "PRAGMA foreign_key_check") }.isEmpty)
    }
}
