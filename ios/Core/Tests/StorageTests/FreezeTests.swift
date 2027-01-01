import Core
import Foundation
import GRDB
import Testing
@testable import Storage

/// Bolts and freezes. The days are the last part of 2026-12, every one a work day with four breaks.
extension StorageTests {
    private var all: [Int] { [580, 600, 620, 640] }

    private func streak(_ store: BreakStore? = nil, evening day: Double) throws -> DayStreak {
        try (store ?? self.store).summary(now: at(day * 86400 + 7200), calendar: calendar).streak
    }

    private func pass(to day: Double) throws {
        try store.recordMissedSlots(rings: false, now: at(day * 86400 + 7200), calendar: calendar)
    }

    @Test func aMissedDayUsesTheFirstFreezeAndIsShownOnce() throws {
        _ = try slotAlarm()
        try finish(all)
        try finish([580], day: 1)
        try pass(to: 1)
        // Not before the day is over.
        #expect(try streak(evening: 1) == DayStreak(current: 1, best: 1, bolts: 2))
        #expect(try store.newFreezes(now: at(86400 + 7200), calendar: calendar).isEmpty)

        let morning = at(2 * 86400 - 7200), number = 20_810
        let after = try store.summary(now: morning, calendar: calendar).streak
        #expect(after == DayStreak(current: 1, best: 1, freezes: 0, bolts: 2, frozen: [number], frozenNow: [number]))
        #expect(try store.newFreezes(now: morning, calendar: calendar) == [number])
        #expect(try store.totals(now: morning, calendar: calendar).week?.marks.contains(.frozen) == true)
        try store.setFreezesShown(upTo: number)
        #expect(try store.newFreezes(now: morning, calendar: calendar).isEmpty)
        // An older one does not undo it.
        try store.setFreezesShown(upTo: 5)
        #expect(try store.newFreezes(now: morning, calendar: calendar).isEmpty)
        // Another schedule keeps the mark.
        _ = try store.save(schedule, system: store.registeredAlarmIDs(), now: morning, calendar: calendar)
        #expect(try store.newFreezes(now: morning, calendar: calendar).isEmpty)
    }

    @Test func aFreezeOfAStreakThatBrokeIsNotShown() throws {
        _ = try slotAlarm()
        try finish(all)
        try pass(to: 2)
        let morning = at(3 * 86400 - 7200)
        #expect(try store.summary(now: morning, calendar: calendar).streak.current == 0)
        #expect(try store.newFreezes(now: morning, calendar: calendar).isEmpty)
    }

    /// The version on the phone. What was missed under the old rule stays forgiven, and no freeze is gone for it.
    @Test func theFifthVersionIsUpgraded() throws {
        let db = try DatabaseQueue()
        try Migrations.migrator.migrate(db, upTo: "v5")
        let now = Date.now, today = calendar.startOfDay(for: now)
        var local = Calendar(identifier: .gregorian)
        local.timeZone = .current
        try db.write { db in
            try db.execute(sql: """
                INSERT INTO schedule (id, work_days, start_minute, end_minute, interval_min, mission, created_at, updated_at)
                VALUES ('s', 127, 560, 660, 20, 'squats', 0, 0)
                """)
            for (ago, status) in [(4, "completed"), (3, "missed"), (2, "completed"), (1, "completed")] {
                let due = calendar.date(byAdding: .day, value: -ago, to: today)!.addingTimeInterval(36000)
                try db.execute(
                    sql: """
                        INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target,
                          pushups_target, squats_done, created_at, updated_at)
                        VALUES (?, 'slot', ?, ?, 'GMT', ?, 10, 0, 10, 0, 0)
                        """,
                    arguments: [UUID().uuidString, due.ms, calendar.localDate(due), status])
            }
        }
        let new = try BreakStore(db)
        let start = try db.read { try String.fetchOne($0, sql: "SELECT freezes_from FROM schedule") }
        #expect(start == local.localDate(now) || start == local.localDate(.now))
        #expect(try new.summary(now: today.addingTimeInterval(60), calendar: calendar).streak == DayStreak(current: 3, best: 3))
        #expect(try new.newFreezes(now: now, calendar: calendar).isEmpty)
    }
}
