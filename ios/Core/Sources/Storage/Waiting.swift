import Core
import Foundation
import GRDB

/// A break that has come waits until it is answered. The app does not run when an alarm fires, so nobody tells us that one is
/// due: it is worked out from the clock and the history at every look. The rule is in docs/rules.md.
extension BreakStore {
    /// One that rang shortly before midnight lives on for so long.
    static let afterMidnight: Double = 3600
    /// Who has just answered is not called again by the next alarm within this time.
    static let clear: Double = 300

    /// When the work day is over that `date` is in.
    static func workEnd(_ schedule: Schedule, on date: Date, calendar: Calendar) -> Date? {
        let day = calendar.startOfDay(for: date), end = schedule.endMinute
        return end < 1440
            ? calendar.date(bySettingHour: end / 60, minute: end % 60, second: 0, of: day) : calendar.date(byAdding: .day, value: 1, to: day)
    }

    /// The day of this break goes on. `touched`: the last time somebody was at it.
    static func isAlive(_ due: Date, touched: Date? = nil, now: Date, calendar: Calendar) -> Bool {
        calendar.localDate(due) == calendar.localDate(now) || now.timeIntervalSince(max(due, touched ?? due)) < afterMidnight
    }

    /// The first one that has come and has no answer, while no break is open.
    static func waitingSlot(now: Date, calendar: Calendar, _ db: Database) throws -> Date? {
        guard try schedule(db)?.enabled == true else { return nil }
        let planned = try Int64.fetchAll(
            db, sql: "SELECT scheduled_at FROM breaks WHERE status = 'scheduled' AND scheduled_at <= ?", arguments: [now.ms]).map(Date.init(ms:))
        let slots = try passedSlots(before: now.addingTimeInterval(0.001), calendar: calendar, db)
        return (planned + slots).filter { isAlive($0, now: now, calendar: calendar) }.min()
    }

    /// Since when a break waits, open or not. One begun early does not.
    static func waiting(now: Date, calendar: Calendar, _ db: Database) throws -> Date? {
        if let open = try openRecord(db) { return open.isEarly(at: now) ? nil : open.scheduledAt }
        return try waitingSlot(now: now, calendar: calendar, db)
    }

    /// Makes the one that waits the open one. What rang since then has only reminded of it.
    static func openWaiting(now: Date, calendar: Calendar, _ db: Database) throws -> UUID? {
        if let open = try openRecord(db) { return open.isEarly(at: now) ? nil : open.id }
        try fillDeadSlots(now: now, calendar: calendar, db)
        guard let schedule = try schedule(db), let due = try waitingSlot(now: now, calendar: calendar, db) else { return nil }
        guard let id = try String.fetchOne(db, sql: "SELECT id FROM breaks WHERE scheduled_at = ?", arguments: [due.ms]).flatMap(UUID.init) else {
            return try addBreak(due, source: "slot", status: .ringing, schedule: schedule, now: now, calendar: calendar, db)
        }
        try settlePlan(of: id, db)
        try db.execute(sql: "UPDATE breaks SET status = 'ringing', updated_at = ? WHERE id = ?", arguments: [now.ms, id.uuidString])
        return id
    }

    /// The user looks at the app, whatever brought them: the break that waits is on, and its alarm returns.
    /// `.alreadyHandled` when that is still to come, `.ignored` when no break waits.
    public func arrive(now: Date = .now, calendar: Calendar = .current) throws -> ContactResult {
        try db.write { try Self.arrive(now: now, calendar: calendar, $0) }
    }

    static func arrive(now: Date, calendar: Calendar, _ db: Database) throws -> ContactResult {
        guard let id = try openWaiting(now: now, calendar: calendar, db), let record = try record(id, db) else { return .ignored }
        if let grace = record.graceUntil, grace > now { return .alreadyHandled(breakID: id) }
        try db.execute(sql: "UPDATE breaks SET status = 'ringing' WHERE id = ?", arguments: [id.uuidString])
        try noteAnswer(to: id, now: now, db)
        return try callBack(id, now: now, calendar: calendar, db)
    }

    /// Who stops the alarm may walk off at once, without opening the app.
    static func noteAnswer(to id: UUID, now: Date, _ db: Database) throws {
        try db.execute(
            sql: "UPDATE breaks SET started_at = ? WHERE id = ? AND steps_target > 0 AND started_at IS NULL", arguments: [now.ms, id.uuidString])
    }

    /// The alarm of an open break returns. Not after work and not in a hold: the break waits without a sound.
    static func callBack(_ id: UUID, now: Date, calendar: Calendar, _ db: Database) throws -> ContactResult {
        try keepClear(after: id, now: now, calendar: calendar, db)
        guard try mayRing(id, now: now, calendar: calendar, db) else { return .quiet(breakID: id, cancel: try silence(id, now: now, db)) }
        return .ringing(breakID: id, grace: try setGrace(of: id, now: now, db))
    }

    static func mayRing(_ id: UUID, now: Date, calendar: Calendar, _ db: Database) throws -> Bool {
        guard let record = try record(id, db), !record.isEarly(at: now) else { return true }
        let held = try Bool.fetchOne(db, sql: "SELECT EXISTS (SELECT 1 FROM holds WHERE starts_at <= ?1 AND ends_at > ?1)", arguments: [now.ms])!
        guard !held, let schedule = try schedule(db), let end = workEnd(schedule, on: record.scheduledAt, calendar: calendar) else { return !held }
        // After work only when the user wanted it so.
        return now < end || record.scheduledAt > end
    }

    /// Nobody came. The break waits on.
    static func silence(_ id: UUID, now: Date, _ db: Database) throws -> [UUID] {
        try db.execute(
            sql: "UPDATE breaks SET status = 'ringing', grace_until = NULL, updated_at = ? WHERE id = ?", arguments: [now.ms, id.uuidString])
        return try dropGrace(of: id, db)
    }

    /// The next alarm must not ring into the set. `needsRepair` finds the ones that moved.
    static func keepClear(after id: UUID, now: Date, calendar: Calendar, _ db: Database) throws {
        guard let schedule = try schedule(db), let next = try upcoming(schedule, now: now, calendar: calendar, db).first,
            next.timeIntervalSince(now) < clear
        else { return }
        _ = try shiftRest(after: id, now: now, calendar: calendar, db)
    }

    /// Breaks of days that are over and that nobody answered. Of each day the first is missed: the others were never due,
    /// as it waited.
    static func fillDeadSlots(now: Date, calendar: Calendar, _ db: Database) throws {
        guard let schedule = try schedule(db) else { return }
        let planned = try Int64.fetchAll(
            db, sql: "SELECT scheduled_at FROM breaks WHERE status = 'scheduled' AND scheduled_at < ?", arguments: [now.ms]).map(Date.init(ms:))
        let dead = try (planned + passedSlots(before: now, calendar: calendar, db)).filter { !isAlive($0, now: now, calendar: calendar) }
        for due in Dictionary(grouping: dead, by: calendar.localDate).values.compactMap({ $0.min() }).sorted() {
            if try exists(due, db) {
                try db.execute(
                    sql: "UPDATE breaks SET status = 'missed', ended_at = ?1, updated_at = ?1 WHERE scheduled_at = ?2", arguments: [now.ms, due.ms])
            } else {
                _ = try addBreak(due, source: "slot", status: .missed, schedule: schedule, now: now, calendar: calendar, db)
            }
            try forgetRest(after: due, until: now, calendar: calendar, db)
        }
    }

    /// Nothing of that work day comes after this one any more, and what was planned until now is no break.
    static func forgetRest(after due: Date, until now: Date, calendar: Calendar, _ db: Database) throws {
        guard let schedule = try schedule(db), let end = workEnd(schedule, on: due, calendar: calendar), end > due else { return }
        try db.execute(sql: "INSERT OR REPLACE INTO shifts VALUES (?, ?, ?)", arguments: [due.ms, end.ms, end.ms])
        try db.execute(
            sql: "DELETE FROM breaks WHERE status = 'scheduled' AND scheduled_at > ? AND scheduled_at <= ? AND local_date = ?",
            arguments: [due.ms, now.ms, calendar.localDate(due)])
    }

    /// When the work day of this break is over. nil for an extra one, and for one the user wanted after work.
    public func workEnd(for id: UUID, calendar: Calendar = .current) throws -> Date? {
        try db.read { db in
            guard let schedule = try Self.schedule(db), let record = try Self.record(id, db), !record.isExtra,
                let end = Self.workEnd(schedule, on: record.scheduledAt, calendar: calendar), record.scheduledAt <= end
            else { return nil }
            return end
        }
    }

    /// "End the day": the break that is on is skipped, and none comes any more today. Returns the alarms to cancel;
    /// `repair` takes away the others.
    public func endDay(now: Date = .now, calendar: Calendar = .current) throws -> [UUID] {
        try db.write { db in
            guard let schedule = try Self.schedule(db) else { return [] }
            var from = now, cancel: [UUID] = []
            if let id = try Self.openWaiting(now: now, calendar: calendar, db), let open = try Self.record(id, db) {
                from = open.scheduledAt
                cancel = try Self.close(id, as: .skipped, now: now, db)
            }
            try Self.forgetRest(after: from, until: now, calendar: calendar, db)
            try Self.matchDues(schedule, now: now, calendar: calendar, db)
            return cancel
        }
    }

    static func openRecord(_ db: Database) throws -> BreakRecord? {
        try String.fetchOne(db, sql: "SELECT id FROM breaks WHERE status IN ('ringing', 'mission') ORDER BY scheduled_at DESC LIMIT 1")
            .flatMap(UUID.init).flatMap { try record($0, db) }
    }
}
