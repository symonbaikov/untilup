import Core
import Foundation
import GRDB

public enum Migrations {
    public static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        // Never edited once they are on a phone. Later changes get their own.
        for version in ["v1", "v2", "v3", "v4", "v5", "v6", "v7", "v8", "v9", "v10", "v11", "v12", "v13", "v14", "v15", "v16"] {
            migrator.registerMigration(version) { db in
                let url = Bundle.module.url(forResource: "schema-\(version)", withExtension: "sql")!
                try db.execute(sql: String(contentsOf: url, encoding: .utf8))
            }
        }
        return migrator
    }
}

/// Every write that must be atomic goes through here. Methods that change alarms return
/// what the caller has to tell AlarmKit; the registrations are already saved.
public final class BreakStore: Sendable {
    public let db: any DatabaseWriter

    public init(_ db: any DatabaseWriter) throws {
        self.db = db
        try Migrations.migrator.migrate(db)
    }

    /// Also finds out whether the file was put back from a backup, before anything is recorded as missed.
    public convenience init(path: String, now: Date = .now, calendar: Calendar = .current) throws {
        try self.init(DatabaseQueue(path: path))
        if let number = try Self.fileNumber(path) {
            try settle(in: number, now: now, calendar: calendar)
        }
    }

    // MARK: Schedule

    public func schedule() throws -> Schedule? {
        try db.read(Self.schedule)
    }

    /// Saves the schedule and makes the slot registrations match it. `system` is what
    /// AlarmKit has now. Slots of the old schedule that have passed are recorded first.
    /// On a finished day the new breaks begin tomorrow, unless `startToday`. A break that waits stays, unless alarms are
    /// not allowed (`rings` is false).
    public func save(
        _ schedule: Schedule, system: Set<UUID>, startToday: Bool = false, rings: Bool = true, now: Date = .now,
        calendar: Calendar = .current
    ) throws -> SlotChanges {
        try db.write { db in
            if rings, try Self.openWaiting(now: now, calendar: calendar, db) != nil {
                try Self.fillDeadSlots(now: now, calendar: calendar, db)
            } else {
                try Self.fillPassedSlots(before: now, now: now, calendar: calendar, db)
            }
            let old = try Self.schedule(db)
            let finished = try !startToday && Self.isFinished(
                Self.today(now: now, calendar: calendar, db), now: now, calendar: calendar, db)
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            try Self.noteTimeOff(from: old, to: schedule, now: now, calendar: calendar, db)
            if !schedule.enabled || old?.enabled == false || old?.hasSameTimes(as: schedule) == false { try Self.dropShifts(now: now, db) }
            // Not for a repair or another exercise.
            if let old, !finished, schedule.enabled, !(old.enabled && old.hasSameTimes(as: schedule)),
                schedule.slots(on: now, calendar: calendar).contains(where: { $0 > now })
            {
                try db.execute(
                    sql: "INSERT OR REPLACE INTO day_restarts VALUES (?, ?)",
                    arguments: [calendar.localDate(now), now.ms])
            }
            try db.execute(
                sql: """
                    INSERT INTO schedule (id, work_days, start_minute, end_minute, interval_min,
                      mission, squat_reps, pushup_reps, turns, enabled, created_at, updated_at, starts_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT (singleton) DO UPDATE SET work_days = excluded.work_days,
                      start_minute = excluded.start_minute, end_minute = excluded.end_minute,
                      interval_min = excluded.interval_min, mission = excluded.mission,
                      squat_reps = excluded.squat_reps, pushup_reps = excluded.pushup_reps, turns = excluded.turns,
                      enabled = excluded.enabled, updated_at = excluded.updated_at,
                      starts_at = excluded.starts_at
                    """,
                arguments: [
                    UUID().uuidString, schedule.workDays.mask, schedule.startMinute, schedule.endMinute,
                    schedule.interval, schedule.mission.rawValue, schedule.squatReps, schedule.pushupReps,
                    schedule.turns.reduce(0) { $0 | $1.rawValue }, schedule.enabled, now.ms, now.ms,
                    finished ? tomorrow?.ms : nil,
                ])
            return try Self.matchSlots(to: schedule, system: system, now: now, calendar: calendar, db)
        }
    }

    /// The same comparison without a change of schedule: a registration AlarmKit lost is
    /// made again, an alarm we do not know is cancelled.
    public func repair(
        system: Set<UUID>, now: Date = .now, calendar: Calendar = .current
    ) throws -> SlotChanges {
        try db.write { db in
            guard let schedule = try Self.schedule(db) else { return SlotChanges(add: [], cancel: []) }
            return try Self.matchSlots(to: schedule, system: system, now: now, calendar: calendar, db)
        }
    }

    /// A break was taken early, held or given back, or its time has passed: `repair` has work to do.
    /// So it has when the system holds an alarm nobody here knows: that of a break that moved, and then went with a hold.
    public func needsRepair(system: Set<UUID> = [], now: Date = .now, calendar: Calendar = .current) throws -> Bool {
        try db.read { db in
            guard let schedule = try Self.schedule(db) else { return false }
            if try !system.isSubset(of: Self.registrations(db)) { return true }
            let rows = try Row.fetchAll(
                db, sql: "SELECT minute_of_day, work_days FROM alarm_registrations WHERE kind = 'slot'")
            let registered = Dictionary(uniqueKeysWithValues: rows.map { ($0[0] as Int, $0[1] as Int) })
            if registered != (try Self.alarmDays(schedule, now: now, calendar: calendar, db)).mapValues(\.mask) { return true }
            let due = try Int64.fetchAll(
                db, sql: "SELECT fire_at FROM alarm_registrations WHERE kind = 'due' AND fire_at > ?",
                arguments: [now.ms]).map(Date.init(ms:))
            return try Set(due) != Self.dues(schedule, now: now, calendar: calendar, db)
        }
    }

    /// Breaks to come that have no alarm in the system.
    public func missingAlarms(
        system: Set<UUID>, now: Date = .now, calendar: Calendar = .current
    ) throws -> Int {
        try db.read { db in
            guard let schedule = try Self.schedule(db) else { return 0 }
            let set = try Row.fetchAll(
                db, sql: "SELECT id, minute_of_day FROM alarm_registrations WHERE kind = 'slot'"
            ).filter { system.contains(UUID(uuidString: $0["id"])!) }.map { $0["minute_of_day"] as Int }
            let due = try String?.fetchAll(
                db, sql: """
                    SELECT r.id FROM breaks b LEFT JOIN alarm_registrations r ON r.break_id = b.id
                    WHERE b.status = 'scheduled' AND b.scheduled_at > ?
                    """, arguments: [now.ms])
            return try Self.alarmDays(schedule, now: now, calendar: calendar, db).keys.count { !set.contains($0) }
                + due.count { $0.flatMap(UUID.init).map(system.contains) != true }
        }
    }

    /// The days each minute has to ring. A weekly alarm cannot skip one time, so a break
    /// taken early drops today's weekday until its time has passed. Tomorrow still rings
    /// if nobody opens the app before that.
    private static func alarmDays(
        _ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database
    ) throws -> [Int: WorkDays] {
        guard schedule.enabled else { return [:] }
        var days = Dictionary(uniqueKeysWithValues: schedule.slotMinutes.map { ($0, schedule.workDays) })
        // A minute later, so that an alarm set again cannot ring for the time just passed.
        let passed = now.addingTimeInterval(-60)
        let taken = try Int64.fetchAll(
            db, sql: """
                SELECT scheduled_at FROM breaks
                WHERE source = 'slot' AND created_at < scheduled_at AND scheduled_at > ?
                """, arguments: [passed.ms]).map(Date.init(ms:))
        // The same for the breaks of a schedule that starts tomorrow.
        let start = try startsAt(db)
        let early = schedule.slots(on: now, calendar: calendar).filter { $0 > passed && $0.ms < start }
        // And for held ones. A week ahead, today included, so that no weekday is met twice.
        let times = try heldTimes(after: passed.ms, db)
        let held = times.times.isEmpty ? [] : (0..<daysAhead).flatMap { ahead in
            calendar.date(byAdding: .day, value: ahead, to: now).map {
                schedule.slots(on: $0, calendar: calendar).filter { $0 > passed && times.contains($0) }
            } ?? []
        }
        for slot in Set(taken + early + held) {
            let c = calendar.dateComponents([.weekday, .hour, .minute], from: slot)
            let minute = c.hour! * 60 + c.minute!
            // nil when today is the only work day: then nothing rings at this minute for now.
            days[minute] = days[minute]?.without(calendarWeekday: c.weekday!)
        }
        return days
    }

    private static func matchSlots(
        to schedule: Schedule, system: Set<UUID>, now: Date, calendar: Calendar, _ db: Database
    ) throws -> SlotChanges {
        try matchDues(schedule, now: now, calendar: calendar, db)
        var missing = try alarmDays(schedule, now: now, calendar: calendar, db)
        var cancel: [UUID] = []
        var lost = 0
        for row in try Row.fetchAll(db, sql: "SELECT * FROM alarm_registrations WHERE kind = 'slot'") {
            let id = UUID(uuidString: row["id"])!
            let minute: Int = row["minute_of_day"], days: Int = row["work_days"]
            if system.contains(id) {
                if days == missing[minute]?.mask {
                    missing[minute] = nil
                    continue
                }
            } else if missing[minute] != nil {
                lost += 1
            }
            try delete(id, db)
            cancel.append(id)
        }

        let add = missing.sorted { $0.key < $1.key }.map { SlotAlarm(id: UUID(), minute: $0.key, workDays: $0.value) }
        for slot in add {
            try db.execute(
                sql: """
                    INSERT INTO alarm_registrations
                      (id, kind, minute_of_day, work_days, created_at, updated_at)
                    VALUES (?, 'slot', ?, ?, ?, ?)
                    """,
                arguments: [slot.id.uuidString, slot.minute, slot.workDays.mask, now.ms, now.ms])
        }
        let ends = try Int64.fetchSet(db, sql: "SELECT ends_at FROM holds WHERE covers_until > ends_at")
        var due: [GraceChange] = []
        for row in try Row.fetchAll(
            db, sql: """
                SELECT b.id, b.scheduled_at, r.id AS alarm FROM breaks b
                LEFT JOIN alarm_registrations r ON r.break_id = b.id
                WHERE b.status = 'scheduled' AND b.scheduled_at > ? ORDER BY b.scheduled_at
                """, arguments: [now.ms])
        {
            if let old = (row["alarm"] as String?).flatMap(UUID.init) {
                if system.contains(old) { continue }
                lost += 1
                try delete(old, db)
                cancel.append(old)
            }
            let at: Int64 = row["scheduled_at"], alarm = GraceChange(id: UUID(), at: Date(ms: at), stale: [], isMoved: !ends.contains(at))
            try db.execute(
                sql: """
                    INSERT INTO alarm_registrations (id, kind, break_id, fire_at, created_at, updated_at)
                    VALUES (?, 'due', ?, ?, ?, ?)
                    """,
                arguments: [alarm.id.uuidString, row["id"] as String, alarm.at.ms, now.ms, now.ms])
            due.append(alarm)
        }
        // One nobody answered can ring for a while yet.
        try db.execute(
            sql: """
                DELETE FROM alarm_registrations WHERE (kind = 'test' AND fire_at < :soon)
                  OR (kind = 'due' AND (fire_at < :long OR (fire_at <= :now AND :off)))
                """,
            arguments: [
                "soon": now.addingTimeInterval(-Grace.missedAfter).ms, "long": now.addingTimeInterval(-3600).ms,
                "now": now.ms, "off": !schedule.enabled,
            ])
        cancel += system.subtracting(try registrations(db)).subtracting(cancel)
        return SlotChanges(add: add, cancel: cancel, due: due, lost: lost)
    }

    /// For alarms AlarmKit refused.
    public func removeRegistrations(_ ids: [UUID]) throws {
        try db.write { db in for id in ids { try Self.delete(id, db) } }
    }

    public func registeredAlarmIDs() throws -> Set<UUID> {
        try db.read(Self.registrations)
    }

    public func slotAlarmIDs() throws -> Set<UUID> {
        try db.read { db in
            Set(try String.fetchAll(db, sql: "SELECT id FROM alarm_registrations WHERE kind = 'slot'")
                .compactMap(UUID.init))
        }
    }

    // MARK: Proof that it will ring

    /// What the system holds and what the user answered, not what the schedule promises.
    public func proof(system: Set<UUID>, now: Date = .now, calendar: Calendar = .current) throws -> AlarmProof {
        try db.read { db in
            var proof = AlarmProof()
            for row in try Row.fetchAll(db, sql: "SELECT * FROM alarm_registrations")
            where system.contains(UUID(uuidString: row["id"])!) {
                let at: Date?
                if let days = (row["work_days"] as Int?).flatMap(WorkDays.init(mask:)) {
                    at = days.nextOccurrence(ofMinute: row["minute_of_day"], after: now, calendar: calendar)
                } else {
                    at = (row["fire_at"] as Int64?).map(Date.init(ms:)).flatMap { $0 > now ? $0 : nil }
                }
                if row["kind"] != "test", let at { proof.next = min(proof.next ?? at, at) }
            }
            // Also after its time: then nobody has answered it.
            proof.test = try Int64.fetchOne(db, sql: "SELECT fire_at FROM alarm_registrations WHERE kind = 'test'")
                .map(Date.init(ms:))
            if let row = try Row.fetchOne(db, sql: "SELECT at, was_test FROM last_answer") {
                proof.lastAnswer = Date(ms: row["at"])
                proof.lastWasTest = row["was_test"]
            }
            return proof
        }
    }

    /// An alarm a minute from now that asks for nothing. Takes the place of an earlier one.
    public func startTest(now: Date = .now) throws -> GraceChange {
        try db.write { db in
            let old = try String.fetchAll(db, sql: "SELECT id FROM alarm_registrations WHERE kind = 'test'")
            try db.execute(sql: "DELETE FROM alarm_registrations WHERE kind = 'test'")
            let test = GraceChange(id: UUID(), at: now.addingTimeInterval(60), stale: old.compactMap(UUID.init))
            try db.execute(
                sql: """
                    INSERT INTO alarm_registrations (id, kind, fire_at, created_at, updated_at)
                    VALUES (?, 'test', ?, ?, ?)
                    """, arguments: [test.id.uuidString, test.at.ms, now.ms, now.ms])
            return test
        }
    }

    // MARK: Reading breaks

    /// The break waiting for the user, if any.
    public func openBreak() throws -> BreakRecord? {
        try db.read { db in
            try Row.fetchOne(
                db, sql: """
                    SELECT * FROM breaks WHERE status IN ('ringing', 'mission')
                    ORDER BY scheduled_at DESC LIMIT 1
                    """
            ).map(Self.record)
        }
    }

    public func record(_ id: UUID) throws -> BreakRecord? {
        try db.read { try Self.record(id, $0) }
    }

    /// `rings`: alarms are allowed. Else only a break that was begun waits.
    public func summary(rings: Bool = true, now: Date = .now, calendar: Calendar = .current) throws -> DaySummary {
        try db.read { db in
            let date = calendar.localDate(now), number = try Self.dayNumber(date, db)
            let days = try Self.tallies(now: now, calendar: calendar, db)
            let today = days[number] ?? DayTally(slots: 0, completed: 0, busySkips: 0)
            let reps = try Row.fetchOne(
                db, sql: """
                    SELECT coalesce(sum(squats_done), 0), coalesce(sum(pushups_done), 0),
                      coalesce(sum(steps_done), 0)
                    FROM breaks WHERE status = 'completed' AND local_date = ?
                    """, arguments: [date])!
            let schedule = try Self.schedule(db), start = try Self.startsAt(db)
            let waits = start > now.ms && schedule?.enabled == true
                && schedule!.slots(on: now, calendar: calendar).contains { $0 > now }
            let waiting = try rings || Self.isBreakOpen(db) ? Self.waiting(now: now, calendar: calendar, db) : nil
            return DaySummary(
                slots: today.slots, completed: today.completed, squats: reps[0], pushups: reps[1],
                steps: reps[2],
                streak: try Self.streak(days, today: number, db),
                waiting: waiting,
                upcoming: try waiting == nil ? schedule.map { try Self.upcoming($0, now: now, calendar: calendar, db) } ?? [] : [],
                hold: try schedule.flatMap { try Self.activeHold($0, now: now, calendar: calendar, db) },
                isFinished: try Self.isFinished(today, now: now, calendar: calendar, db), startsTomorrow: waits,
                isPerfect: today.isPerfect, next: try schedule.map { try Self.nextPlan($0, db) })
        }
    }

    /// For the widget: today, and a week without the app. nil without a schedule.
    /// Whether the alarms are set, only the caller knows.
    public func glance(now: Date = .now, calendar: Calendar = .current) throws -> Glance? {
        try db.read { db in
            guard let schedule = try Self.schedule(db) else { return nil }
            let number = try Self.dayNumber(calendar.localDate(now), db)
            let tallies = try Self.tallies(now: now, calendar: calendar, db)
            let today = tallies[number] ?? DayTally(slots: 0, completed: 0, busySkips: 0)
            let midnight = calendar.startOfDay(for: now)
            let starts = (0...8).compactMap { calendar.date(byAdding: .day, value: $0, to: midnight) }
            let days = try starts.dropLast().enumerated().map { ahead, day in
                let breaks = try Self.upcoming(schedule, on: day, after: now, calendar: calendar, db)
                return Glance.Day(
                    start: day, until: Self.workEnd(schedule, on: day, calendar: calendar), breaks: breaks, slots: ahead == 0 ? today.slots : breaks.count,
                    completed: ahead == 0 ? today.completed : 0)
            }
            var glance = Glance(days: days, ends: starts.last!, zone: calendar.timeZone.identifier)
            glance.isOff = !schedule.enabled
            glance.isDone = today.counts
            glance.quiet = try Self.activeHold(schedule, now: now, calendar: calendar, db)?.until
            if let open = try Self.openRecord(db), let grace = open.graceUntil { glance.open = grace.addingTimeInterval(Grace.missedAfter) }
            if let waiting = try Self.waiting(now: now, calendar: calendar, db) {
                // After work it waits without a sound, and there is nothing to call for.
                let end = Self.workEnd(schedule, on: waiting, calendar: calendar).flatMap { waiting > $0 ? starts.first { $0 > now } : $0 }
                glance.open = [glance.open, end].compactMap(\.self).max()
            }
            glance.streak = try Self.streak(tallies, today: number, db).current
            // A day with breaks can end it when it is over, unless it counts. Days without any cannot.
            let risky = days.dropFirst(today.counts || today.slots == 0 ? 1 : 0).first { $0.slots > 0 }
            glance.streakHolds = risky.flatMap { day in starts.first { $0 > day.start } } ?? glance.ends
            glance.hidesBoar = try Bool.fetchOne(db, sql: "SELECT hides_boar FROM schedule") ?? false
            if try Bool.fetchOne(db, sql: "SELECT hides_streaks FROM schedule") == true { glance.streak = nil }
            glance.work = try Self.work(schedule, today: midnight, calendar: calendar, db)
            return glance
        }
    }

    /// The same numbers as on the first screen, and those of the six days before.
    private static func work(_ schedule: Schedule, today: Date, calendar: Calendar, _ db: Database) throws -> Glance.Work {
        let days = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }.map(calendar.localDate)
        let rows = try Row.fetchAll(
            db, sql: """
                SELECT local_date, coalesce(sum(squats_done), 0) AS squats,
                  coalesce(sum(pushups_done), 0) AS pushups, coalesce(sum(steps_done), 0) AS steps
                FROM breaks WHERE status = 'completed' AND local_date >= ? GROUP BY local_date
                """, arguments: [days[0]])
        let done = Dictionary(rows.map { ($0["local_date"] as String, (squats: $0["squats"] as Int, pushups: $0["pushups"] as Int, steps: $0["steps"] as Int)) }) { a, _ in a }
        let reps = days.map { done[$0].map { $0.squats + $0.pushups } ?? 0 }
        let inSteps = reps.allSatisfy { $0 == 0 } && (schedule.moves == [.walk] || done.values.contains { $0.steps > 0 })
        var work = Glance.Work(past: (inSteps ? days.map { done[$0]?.steps ?? 0 } : reps).dropLast(), inSteps: inSteps)
        if let today = done[days.last!] { (work.squats, work.pushups, work.steps) = today }
        return work
    }

    public func totals(now: Date = .now, calendar: Calendar = .current) throws -> Totals {
        try db.read { db in
            var totals = Totals()
            // A skipped or missed break starts a new run.
            let runs = try Int.fetchAll(
                db, sql: """
                    SELECT sum(reps) FROM (
                      SELECT CASE status WHEN 'completed' THEN squats_done + pushups_done - by_hand ELSE 0 END AS reps,
                        sum(status IN ('skipped', 'missed')) OVER (ORDER BY scheduled_at) AS run
                      FROM breaks)
                    GROUP BY run ORDER BY run
                    """)
            totals.reps = runs.reduce(0, +)
            totals.repStreak = runs.last ?? 0
            totals.bestRepStreak = runs.max() ?? 0
            totals.steps = try Int.fetchOne(
                db, sql: "SELECT coalesce(sum(steps_done), 0) FROM breaks WHERE status = 'completed'")!
            guard let schedule = try Self.schedule(db) else { return totals }
            let history = try Self.history(schedule, now: now, calendar: calendar, db)
            let streak = try Self.streak(history.days, today: history.today, db)
            totals.week = Week(
                today: history.today, workDays: schedule.workDays, days: history.days, frozen: Set(streak.frozen))
            totals.awards = try Self.given(history, db)
            totals.goals = history.next(given: Set(totals.awards.map(\.award)), moves: schedule.moves)
            totals.journal = try Self.journal(history, db)
            return totals
        }
    }

    /// Medals this break earned.
    public func awards(for id: UUID, now: Date = .now, calendar: Calendar = .current) throws -> [GivenAward] {
        try db.read { db in
            guard let schedule = try Self.schedule(db) else { return [] }
            let codes = try String.fetchSet(
                db, sql: "SELECT medal_code FROM medal_awards WHERE break_id = ?", arguments: [id.uuidString])
            guard !codes.isEmpty else { return [] }
            return try Self.given(Self.history(schedule, now: now, calendar: calendar, db), db)
                .filter { codes.contains($0.award.code) }
        }
    }

    public func hidesStreaks() throws -> Bool {
        try db.read { try Bool.fetchOne($0, sql: "SELECT hides_streaks FROM schedule") ?? false }
    }

    public func setHidesStreaks(_ hides: Bool) throws {
        try db.write { try $0.execute(sql: "UPDATE schedule SET hides_streaks = ?", arguments: [hides]) }
    }

    public func hidesBoar() throws -> Bool {
        try db.read { try Bool.fetchOne($0, sql: "SELECT hides_boar FROM schedule") ?? false }
    }

    public func setHidesBoar(_ hides: Bool) throws {
        try db.write { try $0.execute(sql: "UPDATE schedule SET hides_boar = ?", arguments: [hides]) }
    }

    /// The name of the sound the user chose. nil: the system's own.
    public func alarmSound() throws -> String? {
        try db.read { try String.fetchOne($0, sql: "SELECT alarm_sound FROM schedule") }
    }

    public func setAlarmSound(_ name: String?) throws {
        try db.write { try $0.execute(sql: "UPDATE schedule SET alarm_sound = ?", arguments: [name]) }
    }

    /// What the boar has shown after breaks, by name, and when last.
    public func stories() throws -> [String: Date] {
        try db.read { db in
            try Row.fetchAll(db, sql: "SELECT name, shown_at FROM stories").reduce(into: [:]) { $0[$1["name"]] = Date(ms: $1["shown_at"]) }
        }
    }

    public func noteStory(_ name: String, now: Date = .now) throws {
        try db.write {
            try $0.execute(
                sql: "INSERT INTO stories (name, shown_at) VALUES (?, ?) ON CONFLICT (name) DO UPDATE SET shown_at = excluded.shown_at",
                arguments: [name, now.ms])
        }
    }

    /// Days that used a freeze and that the user has not been told of. Only of the streak that still goes on.
    public func newFreezes(now: Date = .now, calendar: Calendar = .current) throws -> [Int] {
        try db.read { db in
            let days = try Self.tallies(now: now, calendar: calendar, db)
            let today = try Self.dayNumber(calendar.localDate(now), db)
            let shown = try Int.fetchOne(db, sql: "SELECT freezes_shown FROM schedule") ?? 0
            return try Self.streak(days, today: today, db).frozenNow.filter { $0 > shown }
        }
    }

    public func setFreezesShown(upTo day: Int) throws {
        try db.write { try $0.execute(sql: "UPDATE schedule SET freezes_shown = max(freezes_shown, ?)", arguments: [day]) }
    }

    /// Passes left on the day of this break.
    public func passesLeft(for id: UUID) throws -> Int {
        try db.read { try Self.passesLeft(for: id, $0) }
    }

    // MARK: Transitions

    /// Starts today's next break before its alarm, or an extra one when none is left.
    /// One that waits comes first. nil when a break is already open, during a hold, or without a schedule.
    public func beginEarly(
        now: Date = .now, calendar: Calendar = .current
    ) throws -> (breakID: UUID, grace: GraceChange)? {
        try db.write { db in
            guard try !Self.isBreakOpen(db), let schedule = try Self.schedule(db),
                try Self.activeHold(schedule, now: now, calendar: calendar, db) == nil
            else { return nil }
            if let id = try Self.openWaiting(now: now, calendar: calendar, db) { return (id, try Self.setGrace(of: id, now: now, db)) }
            let next = try Self.upcoming(schedule, now: now, calendar: calendar, db).first
            // The one due after a meeting still to come.
            if let next, let id = try String.fetchOne(
                db, sql: "SELECT id FROM breaks WHERE scheduled_at = ?", arguments: [next.ms]).flatMap(UUID.init)
            {
                try Self.settlePlan(of: id, db)
                try db.execute(sql: "UPDATE breaks SET status = 'ringing' WHERE id = ?", arguments: [id.uuidString])
                return (id, try Self.setGrace(of: id, now: now, db))
            }
            let id = try Self.addBreak(
                next ?? now, source: next == nil ? "manual" : "slot", status: .ringing,
                schedule: schedule, now: now, calendar: calendar, db)
            return (id, try Self.setGrace(of: id, now: now, db))
        }
    }

    /// Gives medals that are due. Run after passed breaks are recorded. Runs whenever the app is opened, so this is also
    /// where old paces go, though nobody does a set any more.
    public func giveAwards(now: Date = .now, calendar: Calendar = .current) throws {
        try db.write {
            try Self.giveAwards(for: nil, now: now, calendar: calendar, $0)
            try Self.forgetPaces(now: now, calendar: calendar, $0)
        }
    }

    /// Records the breaks nobody answered on days that are over as missed. Today's wait, unless alarms are not allowed
    /// (`rings` is false): then nobody was called, and only one due a moment ago is left alone.
    public func recordMissedSlots(rings: Bool = true, now: Date = .now, calendar: Calendar = .current) throws {
        try db.write {
            try rings
                ? Self.fillDeadSlots(now: now, calendar: calendar, $0)
                : Self.fillPassedSlots(before: now.addingTimeInterval(-Grace.missedAfter), now: now, calendar: calendar, $0)
        }
    }

    /// An alarm rang, and the user pressed stop or open. While a break waits, every alarm is about that one.
    public func recordContact(
        alarmID: UUID, now: Date = .now, calendar: Calendar = .current
    ) throws -> ContactResult {
        try db.write { db in
            guard let alarm = try Row.fetchOne(
                db, sql: "SELECT * FROM alarm_registrations WHERE id = ?",
                arguments: [alarmID.uuidString])
            // Forgotten meanwhile: its break had moved, or nobody had come.
            else { return try Self.arrive(now: now, calendar: calendar, db) }

            let kind: String = alarm["kind"]
            try db.execute(
                sql: "INSERT OR REPLACE INTO last_answer (singleton, at, was_test) VALUES (1, ?, ?)",
                arguments: [now.ms, kind == "test"])
            if kind == "test" {
                try Self.delete(alarmID, db)
                return .test
            }
            var due: Date?, stale: [UUID] = []
            if kind != "grace" {
                due = kind == "due"
                    ? Date(ms: alarm["fire_at"])
                    : WorkDays(mask: alarm["work_days"])?.lastOccurrence(ofMinute: alarm["minute_of_day"], before: now, calendar: calendar)
                // A break of the schedule comes before an extra one. Not when it was done early, or held.
                if let due, try Self.openRecord(db)?.isExtra == true, try Self.waitingSlot(now: now, calendar: calendar, db).map({ $0 <= due }) == true {
                    stale = try Self.closeOpenBreaks(as: .missed, except: nil, now: now, db)
                }
            }
            let id: UUID
            if kind == "grace", let own = (alarm["break_id"] as String?).flatMap(UUID.init), try Self.isOpen(own, db) {
                id = own
            } else if let waiting = try Self.openWaiting(now: now, calendar: calendar, db) {
                id = waiting
            } else if let due, let open = try Self.openRecord(db), open.scheduledAt == due {
                return .alreadyHandled(breakID: open.id)
            } else {
                return .ignored
            }
            let old = try Self.record(id, db)!
            let isOwn = old.scheduledAt == due
            // Stop and open can both report the same ring.
            if isOwn, try Int.fetchOne(db, sql: "SELECT ring_count FROM breaks WHERE id = ?", arguments: [id.uuidString])! > 0 {
                return .alreadyHandled(breakID: id)
            }
            try db.execute(sql: "UPDATE breaks SET ring_count = ring_count + 1 WHERE id = ?", arguments: [id.uuidString])
            try Self.noteAnswer(to: id, now: now, db)
            // The app was looked at before the button was heard.
            if isOwn, old.graceUntil != nil { return .alreadyHandled(breakID: id) }
            if old.status == .mission { try db.execute(sql: "UPDATE breaks SET status = 'ringing' WHERE id = ?", arguments: [id.uuidString]) }
            switch try Self.callBack(id, now: now, calendar: calendar, db) {
            case .ringing(_, let grace):
                return .ringing(breakID: id, grace: GraceChange(id: grace.id, at: grace.at, stale: (stale + grace.stale).filter { $0 != alarmID }))
            case .quiet(_, let cancel): return .quiet(breakID: id, cancel: (stale + cancel).filter { $0 != alarmID })
            case let other: return other
            }
        }
    }

    /// The alarm of a break that is not on yet, not one that came back and not a test.
    public func isForBreak(alarmID: UUID) throws -> Bool {
        try db.read {
            try Bool.fetchOne(
                $0, sql: "SELECT EXISTS (SELECT 1 FROM alarm_registrations WHERE id = ? AND kind IN ('slot', 'due'))",
                arguments: [alarmID.uuidString])!
        }
    }

    /// An alarm that rang on in front of the open app was stopped: the time until it returns begins now.
    /// nil once the set has begun, or the break is over, or must not ring.
    public func renewGrace(_ id: UUID, now: Date = .now, calendar: Calendar = .current) throws -> GraceChange? {
        try db.write { db in
            guard try Self.record(id, db)?.status == .ringing, try Self.mayRing(id, now: now, calendar: calendar, db) else { return nil }
            return try Self.setGrace(of: id, now: now, db)
        }
    }

    /// The set begins, or goes on after the alarm came back. nil when the break is over.
    public func startMission(_ id: UUID, now: Date = .now, calendar: Calendar = .current) throws -> GraceChange? {
        try db.write { db in
            guard try Self.isOpen(id, db) else { return nil }
            try Self.keepClear(after: id, now: now, calendar: calendar, db)
            let grace = try Self.setGrace(of: id, now: now, db)
            try db.execute(
                sql: "UPDATE breaks SET status = 'mission', started_at = coalesce(started_at, ?) WHERE id = ?",
                arguments: [now.ms, id.uuidString])
            return grace
        }
    }

    /// `done` is the total for the break, not a step, so a repeated call is harmless.
    /// `byHand`: the new ones were counted by the user, so they stay out of totals and medals.
    /// `inSpite`: the push-ups had got hard. A medal comes of it, with the end of the set.
    /// `seconds`: how long all the push-ups took. Kept for the medal "overcoming" only, see `keepPace`.
    public func saveReps(
        _ id: UUID, _ exercise: Exercise, done: Int, byHand: Bool = false, inSpite: Bool = false, seconds: Double? = nil, now: Date = .now,
        calendar: Calendar = .current
    ) throws -> RepResult {
        try db.write { db in
            guard let old = try Self.record(id, db), !old.status.isOver, old.status != .scheduled,
                old.target(exercise) > 0
            else { return .ignored }

            let count = max(old.done(exercise), min(done, old.target(exercise)))
            let column = exercise == .squats ? "squats_done" : "pushups_done"
            let new = byHand ? count - old.done(exercise) : 0
            try db.execute(
                sql: "UPDATE breaks SET \(column) = ?, by_hand = by_hand + ?, squats_by_hand = squats_by_hand + ?, updated_at = ? WHERE id = ?",
                arguments: [count, new, exercise == .squats ? new : 0, now.ms, id.uuidString])
            if try Self.record(id, db)?.current == nil {
                let cancel = try Self.finish(id, now: now, calendar: calendar, db)
                try Self.keepPace(of: id, seconds: seconds, wasHard: inSpite, now: now, calendar: calendar, db)
                try Self.giveAwards(for: id, inSpite: inSpite, now: now, calendar: calendar, db)
                return .completed(cancel: cancel)
            }

            let left = old.graceUntil?.timeIntervalSince(now) ?? 0
            let grace = left < Grace.seconds - Grace.step ? try Self.setGrace(of: id, now: now, db) : nil
            try db.execute(
                sql: "UPDATE breaks SET status = 'mission' WHERE id = ?", arguments: [id.uuidString])
            return .saved(grace)
        }
    }

    /// `steps` is what the phone counted since `startedAt`. It comes late and in jumps, and may
    /// be corrected downwards, which is not taken back. Only new steps move the alarm, and not
    /// when `movesAlarm` is false: an alarm that rings has to be answered first.
    public func saveSteps(
        _ id: UUID, steps: Int, movesAlarm: Bool = true, now: Date = .now, calendar: Calendar = .current
    ) throws -> RepResult {
        try db.write { db in
            guard let old = try Self.record(id, db), try Self.isOpen(id, db), old.isWalk else { return .ignored }
            let count = min(steps, old.stepsTarget)
            guard count > old.stepsDone else { return .saved(nil) }
            try db.execute(
                sql: "UPDATE breaks SET steps_done = ?, updated_at = ? WHERE id = ?",
                arguments: [count, now.ms, id.uuidString])
            if count == old.stepsTarget {
                let cancel = try Self.finish(id, now: now, calendar: calendar, db)
                try Self.giveAwards(for: id, now: now, calendar: calendar, db)
                return .completed(cancel: cancel)
            }
            // Without an alarm to move, the break waits as before, with more steps.
            guard movesAlarm, let grace = old.graceUntil, try old.status == .mission || Self.mayRing(id, now: now, calendar: calendar, db)
            else { return .saved(nil) }
            let change = grace.timeIntervalSince(now) < Grace.seconds - Grace.step
                ? try Self.setGrace(of: id, now: now, db) : nil
            try db.execute(
                sql: "UPDATE breaks SET status = 'mission' WHERE id = ?", arguments: [id.uuidString])
            return .saved(change)
        }
    }

    /// "I have walked", for when the phone does not count. Returns the alarms to cancel, or nil
    /// when the break is over. The steps stay as the phone counted them.
    public func finishWalkByHand(
        _ id: UUID, now: Date = .now, calendar: Calendar = .current
    ) throws -> [UUID]? {
        try db.write { db in
            guard try Self.isOpen(id, db), try Self.record(id, db)?.isWalk == true else { return nil }
            try db.execute(sql: "UPDATE breaks SET walk_by_hand = 1 WHERE id = ?", arguments: [id.uuidString])
            let cancel = try Self.finish(id, now: now, calendar: calendar, db)
            try Self.giveAwards(for: id, now: now, calendar: calendar, db)
            return cancel
        }
    }

    public func countsWalks() throws -> Bool {
        try db.read { try Bool.fetchOne($0, sql: "SELECT counts_walks FROM schedule") ?? false }
    }

    public func setCountsWalks(_ counts: Bool) throws {
        try db.write { try $0.execute(sql: "UPDATE schedule SET counts_walks = ?", arguments: [counts]) }
    }

    /// The time whose steps can be this break. nil when it is not offered.
    public func timeBefore(_ id: UUID, now: Date = .now) throws -> DateInterval? {
        try db.read { try Self.timeBefore(id, now: now, $0) }
    }

    /// Not for a break nobody was called to, and not for a set with reps in it: those would be lost.
    private static func timeBefore(_ id: UUID, now: Date, _ db: Database) throws -> DateInterval? {
        guard try Bool.fetchOne(db, sql: "SELECT counts_walks FROM schedule") == true, let old = try record(id, db),
            try isOpen(id, db), !old.isEarly(at: now), old.squatsDone + old.pushupsDone == 0
        else { return nil }
        // Steps up to the end of a break belong to that one.
        let last = try Int64.fetchOne(db, sql: "SELECT max(ended_at) FROM breaks WHERE status = 'completed'").map(Date.init(ms:))
        let start = max(now.addingTimeInterval(-WalkBefore.seconds), last ?? .distantPast)
        return start < now ? DateInterval(start: start, end: now) : nil
    }

    /// "Count it as my break". `steps` is what the phone counted in `timeBefore`. The break becomes a walk that is done:
    /// it has no reps. Returns the alarms to cancel, or nil when it cannot be.
    public func finishAsWalked(
        _ id: UUID, steps: Int, now: Date = .now, calendar: Calendar = .current
    ) throws -> [UUID]? {
        try db.write { db in
            guard steps >= WalkBefore.steps, try Self.timeBefore(id, now: now, db) != nil else { return nil }
            try db.execute(
                sql: """
                    UPDATE breaks SET squats_target = 0, pushups_target = 0, steps_target = ?, steps_done = ?, walked_before = 1
                    WHERE id = ?
                    """,
                arguments: [WalkBefore.steps, WalkBefore.steps, id.uuidString])
            let cancel = try Self.finish(id, now: now, calendar: calendar, db)
            try Self.giveAwards(for: id, now: now, calendar: calendar, db)
            return cancel
        }
    }

    /// Emergency stop. Returns the alarms to cancel, so nothing rings again. A break that
    /// was started early goes back to its time. After a late one the rest of the day moves.
    public func skipOpenBreaks(now: Date = .now, calendar: Calendar = .current) throws -> [UUID] {
        try db.write { db in
            let open = try Self.openRecord(db)
            let cancel = try Self.closeOpenBreaks(as: .skipped, except: nil, now: now, db)
            return try cancel + (open.map { try Self.shiftRest(after: $0.id, now: now, calendar: calendar, db) } ?? [])
        }
    }

    /// "Can't right now": ends the break without a set. nil when no pass is left today,
    /// or the break is over.
    public func useMeetingPass(
        _ id: UUID, now: Date = .now, calendar: Calendar = .current
    ) throws -> [UUID]? {
        try db.write { db in
            guard
                let record = try Self.record(id, db), try Self.isOpen(id, db), !record.isEarly(at: now),
                try Self.passesLeft(for: id, db) > 0
            else { return nil }
            let cancel = try Self.close(id, as: .busySkip, now: now, db) + Self.shiftRest(after: id, now: now, calendar: calendar, db)
            try Self.giveAwards(for: id, now: now, calendar: calendar, db)
            return cancel
        }
    }

    /// Open breaks nobody came back to. Returns the alarms to cancel. The break waits on without a sound. It is missed when
    /// its day is over, and one begun before its time goes back to it.
    public func missAbandonedBreaks(now: Date = .now, calendar: Calendar = .current) throws -> [UUID] {
        try db.write { db in
            let open = try String.fetchAll(db, sql: "SELECT id FROM breaks WHERE status IN ('ringing', 'mission')").compactMap(UUID.init)
            return try open.compactMap { try Self.record($0, db) }.flatMap { record in
                let isLeft = (record.graceUntil ?? record.scheduledAt).addingTimeInterval(Grace.missedAfter) < now
                if record.isEarly(at: now) { return isLeft ? try Self.close(record.id, as: .missed, now: now, db) : [] }
                guard Self.isAlive(record.scheduledAt, touched: record.graceUntil, now: now, calendar: calendar) else {
                    if !record.isExtra { try Self.forgetRest(after: record.scheduledAt, until: now, calendar: calendar, db) }
                    return try Self.close(record.id, as: .missed, now: now, db)
                }
                return isLeft && record.graceUntil != nil ? try Self.silence(record.id, now: now, db) : []
            }
        }
    }

    // MARK: Steps inside a transaction

    /// Every slot up to here has a row, or belongs to no schedule. Breaks taken early are
    /// ahead of their time and say nothing about the ones before them.
    private static func recordedUntil(_ db: Database) throws -> Int64 {
        max(
            try Int64.fetchOne(
                db, sql: """
                    SELECT max(scheduled_at) FROM breaks
                    WHERE source = 'slot' AND created_at >= scheduled_at
                    """) ?? 0,
            try Int64.fetchOne(db, sql: "SELECT max(updated_at, coalesce(starts_at, 0)) FROM schedule") ?? 0,
            try Int64.fetchOne(db, sql: "SELECT max(ended_at) FROM gaps") ?? 0)
    }

    /// 0 when the breaks of the schedule began as it was saved.
    static func startsAt(_ db: Database) throws -> Int64 {
        try Int64.fetchOne(db, sql: "SELECT coalesce(starts_at, 0) FROM schedule") ?? 0
    }

    /// Today counts and nothing is left. During time off nobody knows what would be left,
    /// so it says what was true when it began.
    private static func isFinished(
        _ today: DayTally?, now: Date, calendar: Calendar, _ db: Database
    ) throws -> Bool {
        guard let schedule = try schedule(db) else { return false }
        guard schedule.enabled else { return try startsAt(db) > now.ms }
        let waits = try Bool.fetchOne(
            db, sql: "SELECT EXISTS (SELECT 1 FROM breaks WHERE status = 'scheduled' AND local_date = ?)",
            arguments: [calendar.localDate(now)])!
        return try !waits && !isBreakOpen(db) && today?.counts == true && ahead(schedule, now: now, calendar: calendar, db) == 0
    }

    private static func today(now: Date, calendar: Calendar, _ db: Database) throws -> DayTally? {
        try tallies(now: now, calendar: calendar, db)[dayNumber(calendar.localDate(now), db)]
    }

    /// Slots of today without a row: still to come, or due a moment ago. Held ones are none.
    private static func ahead(_ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database) throws -> Int {
        guard schedule.enabled else { return 0 }
        let recorded = try recordedUntil(db), held = try heldTimes(after: recorded, db)
        return try schedule.slots(on: now, calendar: calendar).count {
            try $0.ms > recorded && !held.contains($0) && !exists($0, db)
        }
    }

    private static func noteTimeOff(
        from old: Schedule?, to new: Schedule, now: Date, calendar: Calendar, _ db: Database
    ) throws {
        guard new.enabled != (old?.enabled ?? true) else { return }
        let date = calendar.localDate(now)
        if new.enabled {
            try db.execute(
                sql: "UPDATE time_off SET ended_at = ?, end_date = ? WHERE ended_at IS NULL",
                arguments: [now.ms, date])
        } else {
            try db.execute(
                sql: "INSERT INTO time_off (id, started_at, start_date) VALUES (?, ?, ?)",
                arguments: [UUID().uuidString, now.ms, date])
        }
    }

    /// Slots before `limit` that have no row become missed. Runs before the schedule
    /// changes and before a later slot is recorded, so nothing is left behind or, after
    /// a change of time zone, recorded twice.
    static func fillPassedSlots(
        before limit: Date, now: Date, calendar: Calendar, _ db: Database
    ) throws {
        try db.execute(
            sql: """
                UPDATE breaks SET status = 'missed', ended_at = ?1, updated_at = ?1
                WHERE status = 'scheduled' AND scheduled_at < ?2
                """, arguments: [now.ms, limit.ms])
        guard let schedule = try schedule(db) else { return }
        for slot in try passedSlots(before: limit, calendar: calendar, db) {
            _ = try addBreak(
                slot, source: "slot", status: .missed, schedule: schedule, now: now, calendar: calendar, db)
        }
    }

    /// Slots before `limit` that have no row and were not held.
    static func passedSlots(before limit: Date, calendar: Calendar, _ db: Database) throws -> [Date] {
        guard let schedule = try schedule(db), schedule.enabled else { return [] }
        let recorded = try recordedUntil(db), held = try heldTimes(after: recorded, db)
        var slots: [Date] = [], day = calendar.startOfDay(for: Date(ms: recorded))
        while day < limit {
            slots += try schedule.slots(on: day, calendar: calendar).filter {
                try $0.ms > recorded && $0 < limit && !held.contains($0) && !exists($0, db)
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = calendar.startOfDay(for: next)
        }
        return slots
    }

    static func exists(_ slot: Date, _ db: Database) throws -> Bool {
        try Bool.fetchOne(
            db, sql: "SELECT EXISTS (SELECT 1 FROM breaks WHERE scheduled_at = ?)", arguments: [slot.ms])!
    }

    /// Breaks per day, up to and including today. Today has the ones still to come too.
    private static func tallies(
        now: Date, calendar: Calendar, _ db: Database
    ) throws -> [Int: DayTally] {
        let date = calendar.localDate(now)
        var days: [Int: DayTally] = [:]
        for row in try Row.fetchAll(
            db, sql: """
                SELECT \(dayNumber) AS day, count(*) AS slots, sum(status = 'completed') AS completed,
                  sum(status = 'busy_skip') AS passed, sum(status IN ('skipped', 'missed')) AS lost
                FROM breaks WHERE source = 'slot' AND local_date <= ? GROUP BY local_date
                """, arguments: [date])
        {
            days[row["day"]] = DayTally(
                slots: row["slots"], completed: row["completed"], busySkips: row["passed"], lost: row["lost"])
        }
        for row in try Row.fetchAll(
            db, sql: """
                SELECT \(dayNumber) AS day, count(*) AS slots, sum(status IN ('completed', 'busy_skip')) AS answered
                FROM breaks JOIN day_restarts USING (local_date)
                WHERE source = 'slot' AND scheduled_at > restarted_at AND local_date <= ? GROUP BY local_date
                """, arguments: [date])
        {
            days[row["day"]]?.rest = .init(slots: row["slots"], answered: row["answered"])
        }
        let none = DayTally(slots: 0, completed: 0, busySkips: 0)
        let today = try dayNumber(date, db)
        let ahead = try schedule(db).map { try Self.ahead($0, now: now, calendar: calendar, db) } ?? 0
        if ahead > 0 {
            days[today, default: none].slots += ahead
            days[today]?.rest?.slots += ahead
        }
        // The day time off began is off to its end. The day it ended is only when it was too
        // late for a break.
        for row in try Row.fetchAll(
            db, sql: """
                SELECT \(Self.dayNumber("start_date")) AS first, \(Self.dayNumber("end_date")) AS back FROM time_off
                """)
        {
            let first: Int = row["first"], back: Int? = row["back"]
            guard first <= today else { continue }
            for day in first...min(today, max(first, back ?? today)) where day != back || days[day] == nil {
                days[day, default: none].isOff = true
            }
        }
        // Breaks nobody knows of can only keep a day from counting, not end a streak.
        for row in try Row.fetchAll(
            db, sql: """
                SELECT \(Self.dayNumber("start_date")) AS first, \(Self.dayNumber("end_date")) AS last, unknown FROM gaps
                """)
        {
            let first: Int = row["first"], last: Int = row["last"], unknown: Int = row["unknown"]
            days[first]?.slots += unknown
            days[first]?.rest?.slots += unknown
            guard first <= today else { continue }
            // Today goes on like any other day. It cannot end a streak before it is over.
            for day in first...min(today, last) where day < today || days[day] == nil {
                days[day, default: none].isOff = true
            }
        }
        return days
    }

    private static func streak(_ days: [Int: DayTally], today: Int, _ db: Database) throws -> DayStreak {
        let start = try Int?.fetchOne(db, sql: "SELECT \(dayNumber("freezes_from")) FROM schedule") ?? nil
        return DayStreak(days: days, today: today, freezesFrom: start)
    }

    /// Days since 1970-01-01.
    private static let dayNumber = dayNumber("local_date")
    private static func dayNumber(_ column: String) -> String { "CAST(julianday(\(column)) - 2440587.5 AS INTEGER)" }

    private static func dayNumber(_ date: String, _ db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT \(dayNumber) FROM (SELECT ? AS local_date)", arguments: [date])!
    }

    /// Only while the schedule asks for what the medal asks for, and only until it is given.
    private static func keepPace(of id: UUID, seconds: Double?, wasHard: Bool, now: Date, calendar: Calendar, _ db: Database) throws {
        guard try !forgetPaces(now: now, calendar: calendar, db), let seconds, seconds > 0, try schedule(db)?.interval == Overcoming.interval, let record = try record(id, db),
            record.target(.pushups) == Overcoming.reps, record.byHand == 0
        else { return }
        try db.execute(sql: "INSERT OR REPLACE INTO paces (break_id, seconds, was_hard) VALUES (?, ?, ?)", arguments: [id.uuidString, seconds, wasHard])
    }

    /// Those older than eight days, or all of them after the medal. True when it is given.
    @discardableResult private static func forgetPaces(now: Date, calendar: Calendar, _ db: Database) throws -> Bool {
        let isGiven = try Bool.fetchOne(db, sql: "SELECT EXISTS (SELECT 1 FROM medal_awards WHERE medal_code = ?)", arguments: [Award.overcoming.code]) ?? false
        let today = try dayNumber(calendar.localDate(now), db)
        try db.execute(
            sql: "DELETE FROM paces WHERE ? OR break_id IN (SELECT id FROM breaks WHERE \(dayNumber) <= ?)", arguments: [isGiven, today - Overcoming.days - 1])
        return isGiven
    }

    private static func paces(_ db: Database) throws -> [Overcoming.Pace] {
        try Row.fetchAll(db, sql: "SELECT \(dayNumber) AS day, seconds, was_hard FROM paces JOIN breaks ON breaks.id = break_id")
            .map { .init(day: $0["day"], seconds: $0["seconds"], wasHard: $0["was_hard"]) }
    }

    /// A medal belongs to the break that earned it, so medals for the past do not show up with
    /// the next break. `breakID` is the one that ended now, for those no single break earned.
    private static func giveAwards(
        for breakID: UUID?, inSpite: Bool = false, now: Date, calendar: Calendar, _ db: Database
    ) throws {
        guard let schedule = try schedule(db) else { return }
        let given = try String.fetchSet(db, sql: "SELECT medal_code FROM medal_awards")
        var due = try history(schedule, now: now, calendar: calendar, db).earned()
        // The one thing no history tells: nothing else is kept of how hard it was.
        if inSpite { due.append(.init(award: .inSpite, by: nil)) }
        if try Overcoming.isReached(paces(db), today: dayNumber(calendar.localDate(now), db)) { due.append(.init(award: .overcoming, by: nil)) }
        for earned in due
        where !given.contains(earned.award.code) {
            try db.execute(
                sql: """
                    INSERT INTO medal_awards (id, medal_code, break_id, earned_at, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    UUID().uuidString, earned.award.code, (earned.by?.id ?? breakID)?.uuidString,
                    (earned.by?.endedAt ?? now).ms, now.ms, now.ms,
                ])
        }
        if due.contains(where: { $0.award == .overcoming }) { try forgetPaces(now: now, calendar: calendar, db) }
    }

    private static func history(
        _ schedule: Schedule, now: Date, calendar: Calendar, _ db: Database
    ) throws -> History {
        // A break that waited has the time its meeting ended.
        let ends = try Int64.fetchSet(db, sql: "SELECT ends_at FROM holds WHERE covers_until > ends_at")
        let breaks = try Row.fetchAll(
            db, sql: """
                SELECT id, source, scheduled_at, \(dayNumber) AS day, coalesce(ended_at, scheduled_at) AS ended,
                  max(0, squats_done - squats_by_hand) AS squats,
                  max(0, pushups_done - (by_hand - squats_by_hand)) AS pushups, steps_done, ring_count,
                  steps_target = 0 AND source = 'slot' AND ring_count > 0 AND started_at BETWEEN scheduled_at AND scheduled_at + \(Award.lightningSeconds * 1000) AS quick,
                  source = 'manual' AS extra, squats_target > 0 AS squatted, pushups_target > 0 AS pushed, steps_target > 0 AS walked
                FROM breaks WHERE status = 'completed' ORDER BY ended, scheduled_at
                """
        ).map { row in
            let due: Int64 = row["scheduled_at"], ended: Int64 = row["ended"]
            return DoneBreak(
                id: UUID(uuidString: row["id"])!, day: row["day"], endedAt: Date(ms: ended), squats: row["squats"],
                pushups: row["pushups"], steps: row["steps_done"], rings: row["ring_count"],
                isEarly: row["source"] == "slot" && ended < due, waited: ended >= due && ends.contains(due), wasQuick: row["quick"] ?? false,
                isExtra: row["extra"],
                moves: Set([(Move.squats, "squatted"), (.pushups, "pushed"), (.walk, "walked")].filter { row[$0.1] as Bool }.map(\.0)))
        }
        return History(
            breaks: breaks, days: try tallies(now: now, calendar: calendar, db), workDays: schedule.workDays,
            today: try dayNumber(calendar.localDate(now), db))
    }

    private static func journal(_ history: History, _ db: Database) throws -> Journal {
        var days = history.days.mapValues { Journal.Day(tally: $0) }
        for row in try Row.fetchAll(
            db, sql: """
                SELECT \(dayNumber) AS day, count(*) AS breaks, sum(squats_done) AS squats,
                  sum(pushups_done) AS pushups, sum(steps_done) AS steps
                FROM breaks WHERE status = 'completed' GROUP BY local_date
                """)
        {
            days[row["day"], default: Journal.Day()].breaks = row["breaks"]
            days[row["day"]]?.squats = row["squats"]
            days[row["day"]]?.pushups = row["pushups"]
            days[row["day"]]?.steps = row["steps"]
        }
        for done in history.breaks {
            days[done.day]?.seenSquats += done.squats
            days[done.day]?.seenPushups += done.pushups
        }
        return Journal(days: days, today: history.today)
    }

    /// The newest first.
    private static func given(_ history: History, _ db: Database) throws -> [GivenAward] {
        try Row.fetchAll(db, sql: "SELECT medal_code, earned_at FROM medal_awards ORDER BY earned_at DESC, rowid DESC")
            .compactMap { row in
                Award(code: row["medal_code"]).map {
                    GivenAward(award: $0, at: Date(ms: row["earned_at"]), value: history.value(of: $0))
                }
            }
    }

    /// What the next break asks for. Breaks still to come have not had their turn.
    static func nextPlan(_ schedule: Schedule, _ db: Database) throws -> BreakPlan {
        try schedule.nextPlan { move in
            let only = switch move {
            case .squats: "squats_target > 0 AND pushups_target = 0"
            case .pushups: "pushups_target > 0 AND squats_target = 0"
            case .walk: "steps_target > 0"
            }
            return try Int64.fetchOne(
                db, sql: """
                    SELECT scheduled_at FROM breaks WHERE status <> 'scheduled' AND \(only)
                    ORDER BY scheduled_at DESC LIMIT 1
                    """).map(Date.init(ms:))
        }
    }

    /// A break held by a meeting was planned before others that came first. Whose turn it is shows now.
    static func settlePlan(of id: UUID, _ db: Database) throws {
        guard let schedule = try schedule(db), schedule.mission == .turns else { return }
        let plan = try nextPlan(schedule, db)
        try db.execute(
            sql: "UPDATE breaks SET squats_target = ?, pushups_target = ?, steps_target = ? WHERE id = ? AND status = 'scheduled'",
            arguments: [plan.squats, plan.pushups, plan.steps, id.uuidString])
    }

    static func addBreak(
        _ due: Date, source: String, status: BreakStatus, schedule: Schedule, now: Date,
        calendar: Calendar, _ db: Database
    ) throws -> UUID {
        let id = UUID(), plan = try nextPlan(schedule, db)
        try db.execute(
            sql: """
                INSERT INTO breaks
                  (id, source, scheduled_at, local_date, zone_id, status, squats_target,
                   pushups_target, steps_target, ended_at, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                id.uuidString, source, due.ms, calendar.localDate(due), calendar.timeZone.identifier,
                status.rawValue, plan.squats, plan.pushups, plan.steps,
                status.isOver ? now.ms : nil, now.ms, now.ms,
            ])
        return id
    }

    private static func passesLeft(for id: UUID, _ db: Database) throws -> Int {
        let used = try Int.fetchOne(
            db, sql: """
                SELECT count(*) FROM breaks WHERE status = 'busy_skip'
                  AND local_date = (SELECT local_date FROM breaks WHERE id = ?)
                """, arguments: [id.uuidString]) ?? 0
        return max(0, MeetingPass.perDay - used)
    }

    static func closeOpenBreaks(
        as status: BreakStatus, except kept: UUID?, now: Date, _ db: Database
    ) throws -> [UUID] {
        let open = try String.fetchAll(
            db, sql: "SELECT id FROM breaks WHERE status IN ('ringing', 'mission') AND id <> ?",
            arguments: [kept?.uuidString ?? ""])
        return try open.compactMap(UUID.init).flatMap { try close($0, as: status, now: now, db) }
    }

    /// Done. Late, and the rest of the day moves.
    private static func finish(_ id: UUID, now: Date, calendar: Calendar, _ db: Database) throws -> [UUID] {
        try close(id, as: .completed, now: now, db) + shiftRest(after: id, now: now, calendar: calendar, db)
    }

    static func close(
        _ id: UUID, as status: BreakStatus, now: Date, _ db: Database
    ) throws -> [UUID] {
        if status == .skipped || status == .missed, try record(id, db)?.isEarly(at: now) == true {
            // First its alarm: deleting the break would forget it without telling anyone.
            let grace = try dropGrace(of: id, db)
            try db.execute(sql: "DELETE FROM breaks WHERE id = ?", arguments: [id.uuidString])
            return grace
        }
        try db.execute(
            sql: """
                UPDATE breaks SET status = ?, grace_until = NULL, ended_at = ?, updated_at = ?
                WHERE id = ?
                """,
            arguments: [status.rawValue, now.ms, now.ms, id.uuidString])
        return try dropGrace(of: id, db)
    }

    /// `grace_until` is always the time of the registered alarm, so a screen that counts
    /// down to it tells the truth.
    static func setGrace(of breakID: UUID, now: Date, _ db: Database) throws -> GraceChange {
        let grace = GraceChange(
            id: UUID(), at: now.addingTimeInterval(Grace.seconds), stale: try dropGrace(of: breakID, db))
        try db.execute(
            sql: "UPDATE breaks SET grace_until = ?, updated_at = ? WHERE id = ?",
            arguments: [grace.at.ms, now.ms, breakID.uuidString])
        try db.execute(
            sql: """
                INSERT INTO alarm_registrations
                  (id, kind, break_id, fire_at, created_at, updated_at)
                VALUES (?, 'grace', ?, ?, ?, ?)
                """,
            arguments: [grace.id.uuidString, breakID.uuidString, grace.at.ms, now.ms, now.ms])
        return grace
    }

    static func dropGrace(of breakID: UUID, _ db: Database) throws -> [UUID] {
        let ids = try String.fetchAll(
            db, sql: "SELECT id FROM alarm_registrations WHERE break_id = ?",
            arguments: [breakID.uuidString])
        try db.execute(
            sql: "DELETE FROM alarm_registrations WHERE break_id = ?",
            arguments: [breakID.uuidString])
        return ids.compactMap(UUID.init)
    }

    private static func delete(_ id: UUID, _ db: Database) throws {
        try db.execute(sql: "DELETE FROM alarm_registrations WHERE id = ?", arguments: [id.uuidString])
    }

    private static func registrations(_ db: Database) throws -> Set<UUID> {
        Set(try String.fetchAll(db, sql: "SELECT id FROM alarm_registrations").compactMap(UUID.init))
    }

    private static func isOpen(_ id: UUID, _ db: Database) throws -> Bool {
        let status = try record(id, db)?.status
        return status == .ringing || status == .mission
    }

    static func schedule(_ db: Database) throws -> Schedule? {
        try Row.fetchOne(db, sql: "SELECT * FROM schedule").map { row in
            Schedule(
                workDays: WorkDays(mask: row["work_days"])!, startMinute: row["start_minute"],
                endMinute: row["end_minute"], interval: row["interval_min"],
                mission: Mission(rawValue: row["mission"])!, squatReps: row["squat_reps"],
                pushupReps: row["pushup_reps"],
                turns: Set(Move.allCases.filter { (row["turns"] as Int) & $0.rawValue != 0 }), enabled: row["enabled"])
        }
    }

    static func record(_ id: UUID, _ db: Database) throws -> BreakRecord? {
        try Row.fetchOne(db, sql: "SELECT * FROM breaks WHERE id = ?", arguments: [id.uuidString])
            .map(record)
    }

    private static func record(_ row: Row) -> BreakRecord {
        BreakRecord(
            id: UUID(uuidString: row["id"])!, status: BreakStatus(rawValue: row["status"])!,
            scheduledAt: Date(ms: row["scheduled_at"]), squatsTarget: row["squats_target"],
            pushupsTarget: row["pushups_target"], squatsDone: row["squats_done"],
            pushupsDone: row["pushups_done"],
            graceUntil: (row["grace_until"] as Int64?).map(Date.init(ms:)),
            isExtra: row["source"] == "manual", byHand: row["by_hand"],
            stepsTarget: row["steps_target"], stepsDone: row["steps_done"], walkByHand: row["walk_by_hand"], walkedBefore: row["walked_before"],
            startedAt: (row["started_at"] as Int64?).map(Date.init(ms:)))
    }
}

extension Date {
    /// UTC epoch milliseconds, as stored.
    var ms: Int64 { Int64((timeIntervalSince1970 * 1000).rounded()) }

    init(ms: Int64) { self.init(timeIntervalSince1970: Double(ms) / 1000) }
}

extension Calendar {
    func localDate(_ date: Date) -> String {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
}
