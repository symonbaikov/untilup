import Core
import Foundation
import GRDB

/// After a break that was answered late the rest of the day moves, so that the next one comes a full interval later.
/// The rule is in docs/rules.md.
extension BreakStore {
    /// So much less than an interval is enough: the breaks stay where the schedule has them.
    static let late: Double = 120

    /// Called when `id` is answered: done, skipped or passed. What was planned while it waited is no break any more. Returns the alarms of breaks that are gone; `repair` sets the new ones.
    static func shiftRest(after id: UUID, now: Date, calendar: Calendar, _ db: Database) throws -> [UUID] {
        guard let schedule = try schedule(db), schedule.enabled, let done = try record(id, db), !done.isExtra else { return [] }
        let due = done.scheduledAt, interval = Double(schedule.interval) * 60, next = wholeMinute(now.addingTimeInterval(interval))
        let planned = try upcoming(schedule, now: due, calendar: calendar, db).first
        // After a hold the plan has a gap: a slot soon after it was held too.
        let waited = try Bool.fetchOne(db, sql: "SELECT EXISTS (SELECT 1 FROM holds WHERE ends_at = ? AND covers_until > ends_at)", arguments: [due.ms])!
        guard waited && now >= due || planned.map({ $0.timeIntervalSince(now) < interval - late }) == true,
            let end = workEnd(schedule, on: due, calendar: calendar), end > due
        else { return [] }
        try db.execute(sql: "INSERT OR REPLACE INTO shifts VALUES (?, ?, ?)", arguments: [due.ms, next.ms, end.ms])
        let before = try dueAlarms(db)
        // One that rang while this one was being done.
        try db.execute(
            sql: "DELETE FROM breaks WHERE status = 'scheduled' AND scheduled_at > ? AND scheduled_at <= ?",
            arguments: [due.ms, now.ms])
        try matchDues(schedule, now: now, calendar: calendar, db)
        return Array(before.subtracting(try dueAlarms(db)))
    }

    /// Other hours, or time off: the schedule begins anew.
    static func dropShifts(now: Date, _ db: Database) throws {
        try db.execute(sql: "DELETE FROM shifts WHERE ends_at > ?", arguments: [now.ms])
    }

    /// The breaks that took the place of the slots, on the day of `date`.
    static func shifted(_ schedule: Schedule, on date: Date, _ db: Database) throws -> [Date] {
        guard schedule.enabled, let row = try Row.fetchOne(
            db, sql: "SELECT next_at, ends_at FROM shifts WHERE ends_at > ? ORDER BY after_at DESC LIMIT 1", arguments: [date.ms])
        else { return [] }
        let first: Int64 = row["next_at"], end: Int64 = row["ends_at"]
        return stride(from: first, to: end, by: schedule.interval * 60_000).map(Date.init(ms:))
    }

    /// Whether this slot of the schedule moved away.
    static func isShifted(_ slot: Date, _ db: Database) throws -> Bool {
        try Bool.fetchOne(
            db, sql: "SELECT EXISTS (SELECT 1 FROM shifts WHERE after_at < ?1 AND ends_at > ?1)", arguments: [slot.ms])!
    }

    /// Alarms of breaks that moved. None of those that wait for the end of a hold.
    public func movedAlarmIDs() throws -> Set<UUID> {
        try db.read { db in
            Set(try String.fetchAll(
                db, sql: """
                    SELECT id FROM alarm_registrations WHERE kind = 'due'
                      AND fire_at NOT IN (SELECT ends_at FROM holds WHERE covers_until > ends_at)
                    """).compactMap(UUID.init))
        }
    }

    private static func dueAlarms(_ db: Database) throws -> Set<UUID> {
        Set(try String.fetchAll(db, sql: "SELECT id FROM alarm_registrations WHERE kind = 'due'").compactMap(UUID.init))
    }
}
