import Core
import Foundation
import GRDB

/// A phone set up from a backup. The rule is in docs/rules.md.
extension BreakStore {
    /// `number` is the one the file system gave the file. A copy has another one, also on the same
    /// phone. Then the breaks since the backup are neither done nor missed: nobody knows.
    func settle(in number: Int64, now: Date, calendar: Calendar) throws {
        try db.write { db in
            let old = try Int64.fetchOne(db, sql: "SELECT file_number FROM file_home")
            guard old != number else { return }
            // The first time there is nothing to compare with.
            if old != nil { try Self.noteGap(now: now, calendar: calendar, db) }
            try db.execute(sql: "INSERT OR REPLACE INTO file_home VALUES (1, ?)", arguments: [number])
        }
    }

    private static func noteGap(now: Date, calendar: Calendar, _ db: Database) throws {
        var unknown = try passedSlots(before: now, calendar: calendar, db)
        // Open or put off when the backup was made. How they ended nobody knows either.
        let open = try Row.fetchAll(
            db, sql: """
                SELECT id, source, scheduled_at FROM breaks WHERE (status = 'scheduled' AND scheduled_at < ?)
                  OR (status IN ('ringing', 'mission') AND coalesce(grace_until, scheduled_at) < ?)
                """, arguments: [now.ms, now.addingTimeInterval(-Grace.missedAfter).ms])
        for row in open {
            let id: String = row["id"], due = Date(ms: row["scheduled_at"])
            if row["source"] == "slot", due < now { unknown.append(due) }
            try db.execute(sql: "DELETE FROM alarm_registrations WHERE break_id = ?", arguments: [id])
            try db.execute(sql: "DELETE FROM breaks WHERE id = ?", arguments: [id])
        }
        guard let first = unknown.min(), let last = unknown.max() else { return }
        let start = calendar.localDate(first)
        // What is left of today is a day of its own. An earlier day was longer than what is known of it.
        let isKnown = try start < calendar.localDate(now) && Bool.fetchOne(
            db, sql: "SELECT EXISTS (SELECT 1 FROM breaks WHERE source = 'slot' AND local_date = ?)", arguments: [start])!
        try db.execute(
            sql: "INSERT INTO gaps (id, start_date, end_date, unknown, ended_at) VALUES (?, ?, ?, ?, ?)",
            arguments: [
                UUID().uuidString, start, calendar.localDate(last),
                isKnown ? unknown.count { calendar.localDate($0) == start } : 0, now.ms,
            ])
    }

    /// The last time a backup was put back, for the log.
    public func lastRestore() throws -> Date? {
        try db.read { try Int64.fetchOne($0, sql: "SELECT max(ended_at) FROM gaps").map(Date.init(ms:)) }
    }
}
