import Core
import Foundation
import GRDB

/// Holds: times in which nothing rings. The rules are in docs/rules.md.
extension BreakStore {
    /// A slot this soon after the break that waited is held too.
    static let rest = Double(10 * 60)
    /// Weekly alarms cannot skip two weeks in a row, so no hold is planned further ahead.
    public static let daysAhead = 7

    /// "Don't ring for now" for so many minutes. nil when there is nothing to hold: a break is
    /// open, a hold runs, or no break is left today.
    public func beginHold(
        minutes: Int, now: Date = .now, calendar: Calendar = .current
    ) throws -> Hold? {
        try db.write { db in
            guard
                let schedule = try Self.schedule(db), schedule.enabled, try !Self.isBreakOpen(db),
                try Self.activeHold(schedule, now: now, calendar: calendar, db) == nil,
                try !Self.upcoming(schedule, now: now, calendar: calendar, db).isEmpty
            else { return nil }
            let end = min(
                Self.wholeMinute(now.addingTimeInterval(Double(minutes) * 60)),
                Self.lastMinute(of: now, calendar: calendar))
            guard end > now else { return nil }
            try Self.addHold(source: "user", from: now, to: end, now: now, db)
            try Self.matchDues(schedule, now: now, calendar: calendar, db)
            return try Self.activeHold(schedule, now: now, calendar: calendar, db)
        }
    }

    /// The meeting is over sooner. Returns the grace alarm when a break is due now: that is
    /// so when one was held by now.
    public func endHold(now: Date = .now, calendar: Calendar = .current) throws -> GraceChange? {
        try db.write { db in
            guard let schedule = try Self.schedule(db), try !Self.isBreakOpen(db) else { return nil }
            var due: UUID?
            if let hold = try Self.spans(now: now, db).first(where: { $0.start <= now }),
                try Self.due(of: Span(start: hold.start, end: now), schedule, calendar, db) != nil
            {
                if let at = try Self.due(of: hold, schedule, calendar, db) {
                    // Not there when it was done early.
                    due = try String.fetchOne(
                        db, sql: "SELECT id FROM breaks WHERE scheduled_at = ? AND status = 'scheduled'",
                        arguments: [at.ms]).flatMap(UUID.init)
                } else {
                    // The meeting would have outlasted the work day, but it did not. First what
                    // was missed before it: a new row says that all before it is recorded.
                    try Self.fillPassedSlots(before: now, now: now, calendar: calendar, db)
                    due = try Self.addBreak(
                        now, source: "slot", status: .scheduled, schedule: schedule, now: now,
                        calendar: calendar, db)
                }
            }
            try db.execute(
                sql: """
                    UPDATE holds SET ends_at = :now, covers_until = :covers, updated_at = :now,
                      event_ends_at = CASE source WHEN 'calendar' THEN ends_at END
                    WHERE starts_at <= :now AND ends_at > :now
                    """,
                arguments: ["now": now.ms, "covers": due == nil ? now.ms : now.ms + Int64(Self.rest * 1000) - 1])
            var grace: GraceChange?
            if let due {
                try Self.settlePlan(of: due, db)
                try db.execute(
                    sql: "UPDATE breaks SET scheduled_at = ?, status = 'ringing' WHERE id = ?",
                    arguments: [now.ms, due.uuidString])
                grace = try Self.setGrace(of: due, now: now, db)
            }
            try Self.matchDues(schedule, now: now, calendar: calendar, db)
            return grace
        }
    }

    // MARK: Calendar

    public func waitsForEvents() throws -> Bool {
        try db.read { try Bool.fetchOne($0, sql: "SELECT waits_for_events FROM schedule") ?? false }
    }

    public func setWaitsForEvents(_ waits: Bool) throws {
        try db.write { try $0.execute(sql: "UPDATE schedule SET waits_for_events = ?", arguments: [waits]) }
    }

    /// Makes the calendar's holds match the events, from now on. What was held stays held.
    /// An empty list when the calendar is not used.
    public func syncEvents(
        _ events: [DateInterval], now: Date = .now, calendar: Calendar = .current
    ) throws {
        try db.write { db in
            guard let schedule = try Self.schedule(db) else { return }
            // The user said this one is over.
            let left = try Int64.fetchOne(db, sql: "SELECT max(event_ends_at) FROM holds").map(Date.init(ms:)) ?? now
            var busy: [Span] = []
            for event in events.sorted(by: { $0.start < $1.start }) where event.end > now {
                var span = Span(start: event.start, end: Self.wholeMinute(event.end))
                if span.start <= now, left > now { span.start = left }
                guard span.end > span.start else { continue }
                if let last = busy.last, span.start <= last.end {
                    busy[busy.count - 1].end = max(last.end, span.end)
                } else {
                    busy.append(span)
                }
            }
            try db.execute(
                sql: "DELETE FROM holds WHERE source = 'calendar' AND starts_at > ?", arguments: [now.ms])
            let running = try String.fetchOne(
                db, sql: "SELECT id FROM holds WHERE source = 'calendar' AND starts_at <= ?1 AND ends_at > ?1",
                arguments: [now.ms])
            if let running {
                // Moved or deleted: over in a minute, so that the alarm can still be set.
                var end = Self.wholeMinute(now.addingTimeInterval(60))
                if let i = busy.firstIndex(where: { $0.start <= now }) { end = busy.remove(at: i).end }
                try db.execute(
                    sql: "UPDATE holds SET ends_at = ?1, covers_until = ?1, updated_at = ?2 WHERE id = ?3",
                    arguments: [end.ms, now.ms, running])
            }
            // One that began before it was known holds from now on: what rang, rang.
            for span in busy {
                try Self.addHold(source: "calendar", from: max(span.start, now), to: span.end, now: now, db)
            }
            try Self.matchDues(schedule, now: now, calendar: calendar, db)
        }
    }

    // MARK: Steps inside a transaction

    /// Holds that touch or overlap are one.
    struct Span {
        var start: Date
        var end: Date
    }

    /// Slots no alarm rings for.
    struct HeldTimes {
        let times: [ClosedRange<Int64>]
        func contains(_ slot: Date) -> Bool { times.contains { $0.contains(slot.ms) } }
    }

    /// Held, or moved away by a late break.
    static func heldTimes(after date: Int64, _ db: Database) throws -> HeldTimes {
        let moved = try Row.fetchAll(db, sql: "SELECT after_at + 1, ends_at FROM shifts WHERE ends_at >= ?", arguments: [date])
        return HeldTimes(times: try holdTimes(after: date, db).times + moved.map { ($0[0] as Int64)...($0[1] as Int64) })
    }

    private static func holdTimes(after date: Int64, _ db: Database) throws -> HeldTimes {
        HeldTimes(times: try Row.fetchAll(
            db, sql: "SELECT starts_at, covers_until FROM holds WHERE covers_until >= ?", arguments: [date]
        ).map { ($0[0] as Int64)...($0[1] as Int64) })
    }

    static func addHold(source: String, from start: Date, to end: Date, now: Date, _ db: Database) throws {
        try db.execute(
            sql: """
                INSERT INTO holds (id, source, starts_at, ends_at, covers_until, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [UUID().uuidString, source, start.ms, end.ms, end.ms, now.ms, now.ms])
    }

    /// Running and to come. One that is over still counts as the beginning of a longer one.
    private static func spans(now: Date, _ db: Database) throws -> [Span] {
        var spans: [Span] = []
        for row in try Row.fetchAll(
            db, sql: "SELECT starts_at, ends_at FROM holds WHERE ends_at > ? ORDER BY starts_at",
            arguments: [now.addingTimeInterval(-86400).ms])
        {
            let start = Date(ms: row["starts_at"]), end = Date(ms: row["ends_at"])
            if let last = spans.last, start <= last.end {
                spans[spans.count - 1].end = max(last.end, end)
            } else {
                spans.append(Span(start: start, end: end))
            }
        }
        return spans.filter { $0.end > now }
    }

    /// Slots in a hold that were not done early.
    private static func held(
        by span: Span, _ schedule: Schedule, _ calendar: Calendar, _ db: Database
    ) throws -> [Date] {
        guard schedule.enabled else { return [] }
        let first = try startsAt(db)
        var slots: [Date] = []
        var day = calendar.startOfDay(for: span.start)
        while day <= span.end {
            let grid = try schedule.slots(on: day, calendar: calendar).filter { try !isShifted($0, db) }
            slots += try (grid + (day <= span.start ? shifted(schedule, on: span.start, db) : [])).filter {
                try $0 >= span.start && $0 <= span.end && $0.ms >= first
                    && !Bool.fetchOne(
                        db, sql: """
                            SELECT EXISTS (SELECT 1 FROM breaks WHERE scheduled_at = ? AND status <> 'scheduled')
                            """, arguments: [$0.ms])!
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = calendar.startOfDay(for: next)
        }
        return slots.sorted()
    }

    /// When the one break is due. nil when nothing is held, or the work day is over by then:
    /// no alarm rings after work.
    private static func due(
        of span: Span, _ schedule: Schedule, _ calendar: Calendar, _ db: Database
    ) throws -> Date? {
        guard let last = try held(by: span, schedule, calendar, db).last else { return nil }
        let end = min(schedule.endMinute, 1439)
        guard let dayEnds = calendar.date(bySettingHour: end / 60, minute: end % 60, second: 0, of: last)
        else { return nil }
        return span.end <= dayEnds ? span.end : nil
    }

    /// Due breaks that should be there, those after a late one too. One done early is not due again.
    static func dues(_ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database) throws -> Set<Date> {
        let held = try holdTimes(after: now.ms, db)
        let moved = try shifted(schedule, on: now, db).filter { !held.contains($0) }
        return Set(try (spans(now: now, db).compactMap { try due(of: $0, schedule, calendar, db) } + moved).filter {
            try $0 > now && !Bool.fetchOne(
                db, sql: "SELECT EXISTS (SELECT 1 FROM breaks WHERE scheduled_at = ? AND status <> 'scheduled')",
                arguments: [$0.ms])!
        })
    }

    /// Makes the due breaks and the slots held right after them fit the holds and the schedule.
    static func matchDues(_ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database) throws {
        for span in try spans(now: now, db) {
            let end = try due(of: span, schedule, calendar, db)
            try db.execute(
                sql: """
                    UPDATE holds SET covers_until = ends_at + CASE WHEN ends_at = ? THEN ? ELSE 0 END
                    WHERE ends_at > ? AND starts_at >= ? AND ends_at <= ?
                    """,
                arguments: [
                    span.end.ms, end == nil ? 0 : Int64(rest * 1000) - 1, now.ms, span.start.ms, span.end.ms,
                ])
        }
        let wanted = try dues(schedule, now: now, calendar: calendar, db)
        for row in try Row.fetchAll(
            db, sql: "SELECT * FROM breaks WHERE status = 'scheduled' AND scheduled_at > ?", arguments: [now.ms])
        {
            // Any of those that take turns: which one is settled when it comes.
            let plan = BreakPlan(squats: row["squats_target"], pushups: row["pushups_target"], steps: row["steps_target"])
            if schedule.plans.contains(plan), wanted.contains(Date(ms: row["scheduled_at"])) { continue }
            // Its alarm goes with it; the next repair tells the system.
            try db.execute(sql: "DELETE FROM breaks WHERE id = ?", arguments: [row["id"] as String])
        }
        for due in wanted where try !exists(due, db) {
            _ = try addBreak(
                due, source: "slot", status: .scheduled, schedule: schedule, now: now, calendar: calendar, db)
        }
    }

    /// The hold that runs now. One from the calendar only when a break waits for it: the
    /// others change nothing.
    static func activeHold(_ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database) throws -> Hold? {
        guard let span = try spans(now: now, db).first(where: { $0.start <= now }) else { return nil }
        let isUser = try Bool.fetchOne(
            db, sql: "SELECT EXISTS (SELECT 1 FROM holds WHERE source = 'user' AND starts_at <= ?1 AND ends_at > ?1)",
            arguments: [now.ms])!
        let due = try due(of: span, schedule, calendar, db)
        return isUser || due != nil ? Hold(until: due ?? span.end, hasBreak: due != nil, isFromCalendar: !isUser) : nil
    }

    /// When something rings today from now on.
    static func upcoming(_ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database) throws -> [Date] {
        try upcoming(schedule, on: now, after: now, calendar: calendar, db)
    }

    /// The same for any day.
    static func upcoming(
        _ schedule: Schedule, on day: Date, after now: Date, calendar: Calendar, _ db: Database
    ) throws -> [Date] {
        guard schedule.enabled else { return [] }
        let held = try heldTimes(after: now.ms, db), start = try startsAt(db)
        let slots = try schedule.slots(on: day, calendar: calendar).filter {
            try $0 > now && $0.ms >= start && !held.contains($0) && !exists($0, db)
        }
        let dues = try Int64.fetchAll(
            db, sql: "SELECT scheduled_at FROM breaks WHERE status = 'scheduled' AND scheduled_at > ? AND local_date = ?",
            arguments: [now.ms, calendar.localDate(day)]).map(Date.init(ms:))
        return (slots + dues).sorted()
    }

    static func isBreakOpen(_ db: Database) throws -> Bool {
        try Bool.fetchOne(db, sql: "SELECT EXISTS (SELECT 1 FROM breaks WHERE status IN ('ringing', 'mission'))")!
    }

    static func wholeMinute(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 60).rounded(.up) * 60)
    }

    private static func lastMinute(of date: Date, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 23, minute: 59, second: 0, of: date) ?? date
    }
}
