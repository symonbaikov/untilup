import Core
import Foundation
import GRDB
import Testing
@testable import Storage

@Suite struct StorageTests {
    let store: BreakStore
    var calendar = Calendar(identifier: .gregorian)
    /// Tuesday 2026-12-22 10:00 UTC
    let slot = Date(timeIntervalSince1970: 1_797_933_600)

    init() throws {
        store = try BreakStore(DatabaseQueue())
        calendar.timeZone = .gmt
    }

    func rejects(_ sql: String) -> Bool {
        do {
            try store.db.write { try $0.execute(sql: sql) }
            return false
        } catch let error as DatabaseError {
            return error.resultCode == .SQLITE_CONSTRAINT
        } catch { return false }
    }

    /// Most tests are about 10:00 and later. 9:40 is missed for them, as on a phone that could not ring then. Else it would wait.
    func forgetTheFirst(_ seconds: Double) throws {
        guard seconds > -900, try store.openBreak() == nil else { return }
        try store.recordMissedSlots(rings: false, now: min(at(seconds), slot), calendar: calendar)
    }

    func contact(_ id: UUID, after seconds: Double) throws -> ContactResult {
        try forgetTheFirst(seconds)
        return try store.recordContact(
            alarmID: id, now: slot.addingTimeInterval(seconds), calendar: calendar)
    }

    func value<T: DatabaseValueConvertible>(_ sql: String) throws -> T? {
        try store.db.read { try T.fetchOne($0, sql: sql) }
    }

    @Test func theBoarRemembersWhatHeHasShown() throws {
        #expect(try store.stories().isEmpty)
        try store.noteStory("kite", now: at(0))
        try store.noteStory("dash", now: at(10))
        try store.noteStory("kite", now: at(20))
        #expect(try store.stories() == ["kite": at(20), "dash": at(10)])
    }

    @Test func migrationCreatesTheTablesAndRunsOnce() throws {
        try Migrations.migrator.migrate(store.db)
        let tables = try store.db.read {
            try String.fetchSet($0, sql: "SELECT name FROM sqlite_master WHERE type = 'table'")
        }
        #expect(tables.isSuperset(of: ["schedule", "breaks", "medal_awards", "alarm_registrations", "day_restarts", "time_off", "holds", "last_answer", "file_home", "gaps", "stories", "shifts", "paces"]))
    }

    @Test func foreignKeysAreOn() throws {
        #expect(try value("PRAGMA foreign_keys") == 1)
        #expect(rejects("""
            INSERT INTO alarm_registrations (id, kind, break_id, fire_at, created_at, updated_at)
            VALUES ('g', 'grace', 'nobody', 1, 0, 0)
            """))
    }

    @Test func checksRejectBadRows() {
        let columns = """
            INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status,
              squats_target, pushups_target, created_at, updated_at) VALUES
            """
        #expect(rejects("\(columns) ('a', 'slot', 1, '2026-12-22', 'GMT', 'mission', 10, 0, 0, 0)"))
        #expect(rejects("\(columns) ('a', 'slot', 1, '2026-12-22', 'GMT', 'completed', 10, 0, 0, 0)"))
        #expect(rejects("\(columns) ('a', 'slot', 1, '2026-12-22', 'GMT', 'scheduled', 0, 0, 0, 0)"))
        #expect(!rejects("\(columns) ('a', 'slot', 1, '2026-12-22', 'GMT', 'scheduled', 10, 0, 0, 0)"))
        #expect(rejects("\(columns) ('b', 'slot', 1, '2026-12-22', 'GMT', 'scheduled', 10, 0, 0, 0)"))
    }

    /// 9:20 to 11:00 every 20 minutes: the slot at 10:00 is `slot`.
    let schedule = Schedule(workDays: .everyDay, startMinute: 580, endMinute: 660, interval: 20)

    func slotAlarm(_ minute: Int = 600) throws -> UUID {
        let known = try store.registeredAlarmIDs()
        _ = try store.save(schedule, system: known, now: at(-7200), calendar: calendar)
        let id: String = try value(
            "SELECT id FROM alarm_registrations WHERE minute_of_day = \(minute)")!
        return UUID(uuidString: id)!
    }

    func ring() throws -> (breakID: UUID, grace: GraceChange) {
        guard case .ringing(let id, let grace) = try contact(slotAlarm(), after: 0)
        else { throw CancellationError() }
        return (id, grace)
    }

    func at(_ seconds: Double) -> Date { slot.addingTimeInterval(seconds) }

    @Test func savingRegistersEverySlotOnce() throws {
        let first = try store.save(schedule, system: [])
        #expect(first.add.map(\.minute) == [580, 600, 620, 640])
        #expect(first.cancel.isEmpty)
        #expect(try store.schedule() == schedule)
        let ids = Set(first.add.map(\.id))
        #expect(try store.save(schedule, system: ids) == SlotChanges(add: [], cancel: []))
        #expect(try value("SELECT count(*) FROM schedule") == 1)
    }

    @Test func editingKeepsMatchingAlarmsAndCancelsTheRest() throws {
        let first = try store.save(schedule, system: [])
        var edited = schedule
        edited.startMinute = 620
        edited.interval = 60  // only 10:20 is left, which exists already
        let ids = Set(first.add.map(\.id))
        let change = try store.save(edited, system: ids)
        #expect(change.add.isEmpty)
        #expect(Set(change.cancel) == Set(first.add.filter { $0.minute != 620 }.map(\.id)))

        edited.workDays = WorkDays(mask: 0b11111)!
        let days = try store.save(edited, system: try store.registeredAlarmIDs())
        #expect(days.add.map(\.minute) == [620])
        #expect(days.cancel.count == 1)
    }

    /// Until version 8 a day had to be longer than an interval, and rang first after one.
    @Test func anOldScheduleKeepsItsSettingsAndRingsAtItsStart() throws {
        let db = try DatabaseQueue()
        try Migrations.migrator.migrate(db, upTo: "v8")
        try db.write {
            try $0.execute(sql: """
                INSERT INTO schedule VALUES ('A', 1, 31, 960, 1020, 20, 'both', 0, 1, 2, 3, 1, 1, '2026-12-24', 5, 1)
                """)
        }
        let before = try db.read { try Row.fetchOne($0, sql: "SELECT * FROM schedule") }
        try Migrations.migrator.migrate(db)
        #expect(try db.read { try Row.fetchOne($0, sql: "SELECT * FROM schedule") }.map { Array($0.databaseValues.prefix(16)) }
            == before.map { Array($0.databaseValues) })
        let old = try #require(try db.read { try BreakStore.schedule($0) })
        #expect(old.slotMinutes == [960, 980, 1000])
        #expect(old.plans == [BreakPlan(squats: 10, pushups: 10)])
        try db.write { try $0.execute(sql: "UPDATE schedule SET end_minute = 961") }
        #expect(throws: DatabaseError.self) { try db.write { try $0.execute(sql: "UPDATE schedule SET end_minute = 960") } }
    }

    @Test func savingRepairsLostAndCancelsUnknownAlarms() throws {
        let first = try store.save(schedule, system: [])
        let stranger = UUID()
        let kept = Set(first.add.dropFirst().map(\.id))
        let change = try store.save(schedule, system: kept.union([stranger]))
        #expect(change.add.map(\.minute) == [580])
        #expect(Set(change.cancel) == [first.add[0].id, stranger])
    }

    @Test func turningOffCancelsSlotsButNotAnOpenBreak() throws {
        let (_, grace) = try ring()
        var off = schedule
        off.enabled = false
        let change = try store.save(
            off, system: try store.registeredAlarmIDs(), now: at(5), calendar: calendar)
        #expect(change.add.isEmpty)
        #expect(change.cancel.count == 4)
        #expect(try store.registeredAlarmIDs() == [grace.id])
    }

    @Test func editingTheScheduleLeavesAnOpenBreakAlone() throws {
        let (breakID, grace) = try ring()
        var edited = schedule
        edited.interval = 60
        edited.mission = .pushups
        let change = try store.save(
            edited, system: try store.registeredAlarmIDs(), now: at(5), calendar: calendar)
        #expect(!change.cancel.contains(grace.id))
        #expect(try store.registeredAlarmIDs().contains(grace.id))
        let open = try store.openBreak()
        #expect(open?.id == breakID)
        #expect(open?.squatsTarget == 10)
        #expect(open?.pushupsTarget == 0)
    }

    @Test func stoppingASlotAlarmStartsTheGraceWindow() throws {
        let alarm = try slotAlarm()
        guard case .ringing(let breakID, let grace) = try contact(alarm, after: 7)
        else { Issue.record("expected ringing"); return }
        #expect(grace.at == at(97))
        #expect(grace.stale.isEmpty)
        let record = try store.openBreak()
        #expect(record?.id == breakID)
        #expect(record?.scheduledAt == slot)
        #expect(record?.status == .ringing)
        #expect(record?.graceUntil == at(97))
        #expect(record?.squatsTarget == 10)
        #expect(try value("SELECT local_date FROM breaks") == "2026-12-22")
        // stop and open can both report the same ring
        #expect(try contact(alarm, after: 8) == .alreadyHandled(breakID: breakID))
        #expect(try value("SELECT max(ring_count) FROM breaks") == 1)
    }

    @Test func graceAlarmRingsTheSameBreakAgain() throws {
        let (first, grace) = try ring()
        guard case .ringing(let second, let next) = try contact(grace.id, after: 95)
        else { Issue.record("expected ringing twice"); return }
        #expect(first == second)
        #expect(next.id != grace.id)
        #expect(next.stale.isEmpty)  // the grace alarm that just fired needs no cancel
        #expect(try value("SELECT max(ring_count) FROM breaks") == 2)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'grace'") == 1)
        #expect(try contact(grace.id, after: 96) == .alreadyHandled(breakID: first))
    }

    @Test func theNextSlotRemindsOfTheOldBreak() throws {
        let (old, grace) = try ring()
        let later: String = try #require(
            try value("SELECT id FROM alarm_registrations WHERE minute_of_day = 620"))
        guard case .ringing(let id, let next) = try contact(UUID(uuidString: later)!, after: 1200)
        else { Issue.record("expected ringing"); return }
        #expect(id == old)
        #expect(next.stale == [grace.id])
        #expect(try store.record(old)?.status == .ringing)
        #expect(try statuses() == ["missed", "ringing"])
    }

    @Test func skippingLeavesNothingToRing() throws {
        let (id, grace) = try ring()
        #expect(try store.skipOpenBreaks(now: at(10), calendar: calendar) == [grace.id])
        #expect(try contact(grace.id, after: 95) == .ignored)
        #expect(try store.record(id)?.status == .skipped)
        #expect(try store.openBreak() == nil)
        #expect(try store.startMission(id, now: at(20), calendar: calendar) == nil)
        #expect(try store.saveReps(id, .squats, done: 10, now: at(20)) == .ignored)
    }

    @Test func aFullSetCompletesTheBreak() throws {
        let (id, first) = try ring()
        let start = try #require(try store.startMission(id, now: at(30), calendar: calendar))
        #expect(start.stale == [first.id])
        #expect(start.at == at(120))
        // early reps leave the alarm where it is
        #expect(try store.saveReps(id, .squats, done: 1, now: at(40)) == .saved(nil))
        #expect(try store.openBreak()?.graceUntil == at(120))
        // later ones move it
        guard case .saved(let moved?) = try store.saveReps(id, .squats, done: 2, now: at(51))
        else { Issue.record("expected the alarm to move"); return }
        #expect(moved.at == at(141))
        #expect(moved.stale == [start.id])

        #expect(try store.saveReps(id, .squats, done: 10, now: at(60)) == .completed(cancel: [moved.id]))
        #expect(try store.openBreak() == nil)
        #expect(try store.record(id)?.squatsDone == 10)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'grace'") == 0)
        let day = try store.summary(now: at(60), calendar: calendar)
        #expect(day.slots == 4)
        #expect(day.completed == 1)
        #expect(day.reps == 10)
        #expect(try contact(moved.id, after: 141) == .ignored)
    }

    @Test func repsSurviveTheAlarmComingBack() throws {
        let (id, _) = try ring()
        let grace = try #require(try store.startMission(id, now: at(0), calendar: calendar))
        _ = try store.saveReps(id, .squats, done: 4, now: at(10))
        _ = try contact(grace.id, after: 90)
        #expect(try store.openBreak()?.status == .ringing)
        #expect(try store.openBreak()?.squatsDone == 4)
        // a late lower count does not take reps away, a higher one is capped
        _ = try store.saveReps(id, .squats, done: 2, now: at(95))
        #expect(try store.openBreak()?.squatsDone == 4)
        #expect(try store.openBreak()?.status == .mission)
        _ = try store.saveReps(id, .squats, done: 99, now: at(96))
        #expect(try store.record(id)?.squatsDone == 10)
    }

    @Test func bothExercisesAreNeeded() throws {
        var both = schedule
        both.mission = .both
        _ = try store.save(both, system: [], now: at(-7200), calendar: calendar)
        let alarm: String = try #require(
            try value("SELECT id FROM alarm_registrations WHERE minute_of_day = 600"))
        guard case .ringing(let id, _) = try contact(UUID(uuidString: alarm)!, after: 0)
        else { Issue.record("expected ringing"); return }
        _ = try store.saveReps(id, .squats, done: 10, now: at(20))
        #expect(try store.openBreak()?.current == .pushups)
        guard case .completed = try store.saveReps(id, .pushups, done: 10, now: at(40))
        else { Issue.record("expected completed"); return }
    }

    @Test func anAbandonedBreakFallsSilentAfterFiveMinutesAndWaitsUntilMidnight() throws {
        let (id, grace) = try ring()
        #expect(try store.missAbandonedBreaks(now: at(390), calendar: calendar) == [])
        #expect(try store.missAbandonedBreaks(now: at(391), calendar: calendar) == [grace.id])
        #expect(try store.record(id)?.status == .ringing)
        #expect(try store.record(id)?.graceUntil == nil)
        #expect(try store.missAbandonedBreaks(now: at(50399), calendar: calendar) == [])
        #expect(try store.record(id)?.status == .ringing)
        #expect(try store.missAbandonedBreaks(now: at(50400), calendar: calendar) == [])  // nothing rings any more
        #expect(try store.record(id)?.status == .missed)
    }

    @Test func unfinishedRepsAreNotInTheDaySummary() throws {
        let (id, _) = try ring()
        _ = try store.saveReps(id, .squats, done: 5, now: at(20))
        _ = try store.skipOpenBreaks(now: at(30), calendar: calendar)
        let day = try store.summary(now: at(30), calendar: calendar)
        #expect((day.slots, day.completed, day.reps) == (4, 0, 0))
    }

    // MARK: Breaks and their ends

    func statuses() throws -> [String] {
        try store.db.read { try String.fetchAll($0, sql: "SELECT status FROM breaks ORDER BY scheduled_at") }
    }

    @Test func passedSlotsAreRecordedOnce() throws {
        _ = try slotAlarm()  // saved at 8:00, slots at 9:40, 10:00, 10:20, 10:40
        try store.recordMissedSlots(rings: false, now: at(200), calendar: calendar)  // 10:03: 10:00 may ring
        #expect(try statuses() == ["missed"])
        try store.recordMissedSlots(rings: false, now: at(301), calendar: calendar)
        try store.recordMissedSlots(rings: false, now: at(302), calendar: calendar)
        #expect(try statuses() == ["missed", "missed"])
        // two days later: the rest of today, tomorrow, and the day after up to 10:00
        try store.recordMissedSlots(rings: false, now: at(2 * 86400 + 301), calendar: calendar)
        #expect(try statuses().count == 4 + 4 + 2)
    }

    @Test func answeringALateAlarmRecordsTheOnesBefore() throws {
        let (id, _) = try ring()
        #expect(try statuses() == ["missed", "ringing"])
        #expect(try store.openBreak()?.id == id)
    }

    @Test func anAlarmCanBeAnsweredHoweverLate() throws {
        let alarm = try slotAlarm()
        try forgetTheFirst(0)
        try store.recordMissedSlots(now: at(400), calendar: calendar)
        #expect(try statuses() == ["missed"])
        guard case .ringing(let id, _) = try contact(alarm, after: 401) else { Issue.record("expected ringing"); return }
        #expect(try statuses() == ["missed", "ringing"])
        _ = try store.missAbandonedBreaks(now: at(2000), calendar: calendar)
        #expect(try contact(alarm, after: 2001) == .alreadyHandled(breakID: id))
    }

    @Test func aChangeOfScheduleKeepsWhatPassedAndForgetsTheOldRest() throws {
        _ = try slotAlarm()
        try forgetTheFirst(0)
        var edited = schedule
        edited.interval = 60  // from 9:20: only 10:20
        _ = try store.save(edited, system: [], now: at(60), calendar: calendar)
        #expect(try statuses() == ["missed", "ringing"])  // 10:00 waits
        #expect(try store.summary(now: at(60), calendar: calendar).slots == 3)
        try store.recordMissedSlots(rings: false, now: at(7200), calendar: calendar)
        #expect(try statuses().count == 3)
    }

    @Test func nothingIsMissedWhileAlarmsAreOff() throws {
        _ = try slotAlarm()
        var off = schedule
        off.enabled = false
        _ = try store.save(off, system: [], now: at(-3600), calendar: calendar)
        try store.recordMissedSlots(rings: false, now: at(3 * 86400), calendar: calendar)
        _ = try store.save(schedule, system: [], now: at(3 * 86400), calendar: calendar)
        #expect(try statuses().isEmpty)
        #expect(try store.summary(now: at(3 * 86400), calendar: calendar).slots == 2)
    }

    @Test func breaksBeforeTheFirstScheduleAreNotMissed() throws {
        _ = try store.save(schedule, system: [], now: at(60), calendar: calendar)  // 10:01
        try store.recordMissedSlots(rings: false, now: at(7200), calendar: calendar)
        #expect(try statuses().count == 2)  // 10:20 and 10:40
        #expect(try store.summary(now: at(7200), calendar: calendar).slots == 2)
    }

    /// Berlin 2026: an hour is skipped on 29 March and repeated on 25 October.
    @Test(arguments: [(1_774_652_400.0, 71 - 3), (1_792_792_800.0, 71)])
    func aClockChangeNeitherLosesNorDoublesBreaks(eve: Double, slots: Int) throws {
        var berlin = calendar
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let allDay = Schedule(workDays: .everyDay, startMinute: 20, endMinute: 1439, interval: 20)
        let start = Date(timeIntervalSince1970: eve)
        _ = try store.save(allDay, system: [], now: start, calendar: berlin)
        // Opened every 7 minutes for three days.
        for minute in stride(from: 0.0, through: 3 * 1440, by: 7) {
            try store.recordMissedSlots(rings: false, now: start.addingTimeInterval(minute * 60), calendar: berlin)
        }
        let days = try store.db.read {
            try Row.fetchAll($0, sql: """
                SELECT local_date, count(*) AS n, count(DISTINCT scheduled_at) AS times
                FROM breaks GROUP BY local_date ORDER BY local_date
                """)
        }
        #expect(days[1]["n"] == slots)
        #expect(days.allSatisfy { $0["n"] as Int == $0["times"] as Int })
    }

    @Test func aNewTimeZoneDoesNotRecordTheSameDayTwice() throws {
        _ = try slotAlarm()
        try store.recordMissedSlots(rings: false, now: at(7200), calendar: calendar)  // 12:00 UTC, all four
        var west = calendar
        west.timeZone = TimeZone(identifier: "America/New_York")!  // 7:00 there
        try store.recordMissedSlots(rings: false, now: at(7200), calendar: west)
        #expect(try statuses().count == 4)
        var east = calendar
        east.timeZone = TimeZone(identifier: "Asia/Tokyo")!  // 21:00 there, slots long gone
        try store.recordMissedSlots(rings: false, now: at(7200), calendar: east)
        #expect(try statuses().count == 4)
    }

    @Test func repairFindsLostAlarmsWithoutTouchingTheSchedule() throws {
        _ = try slotAlarm()
        let known = try store.registeredAlarmIDs()
        #expect(try store.repair(system: known) == SlotChanges(add: [], cancel: []))
        let change = try store.repair(system: known.subtracting([slotAlarm()]))
        #expect(change.add.map(\.minute) == [600])
        #expect(try value("SELECT updated_at FROM schedule") == at(-7200).ms)
    }

    @Test func twoMeetingPassesADay() throws {
        _ = try slotAlarm()
        func pass(_ minute: Int) throws -> [UUID]? {
            let raw: String = try value(
                "SELECT id FROM alarm_registrations WHERE minute_of_day = \(minute)")!
            let after = Double(minute - 600) * 60
            guard case .ringing(let id, let grace) = try contact(UUID(uuidString: raw)!, after: after)
            else { throw CancellationError() }
            let cancel = try store.useMeetingPass(id, now: at(after + 5))
            if let cancel { #expect(cancel == [grace.id]) }
            #expect(try store.useMeetingPass(id, now: at(after + 6)) == nil)  // double tap, or none left
            return cancel
        }
        #expect(try pass(580) != nil)
        #expect(try pass(600) != nil)
        #expect(try pass(620) == nil)
        #expect(try store.passesLeft(for: store.openBreak()!.id) == 0)
        #expect(try statuses() == ["busy_skip", "busy_skip", "ringing"])
        // Two of four passed, but nothing was really done
        #expect(try store.summary(now: at(1300), calendar: calendar).streak.current == 0)
        _ = try store.saveReps(store.openBreak()!.id, .squats, done: 10, now: at(1300))
        #expect(try store.summary(now: at(1301), calendar: calendar).streak.current == 1)
        // the next day has its own passes
        guard case .ringing(let next, _) = try contact(slotAlarmAgain(580), after: 86400 - 1200)
        else { Issue.record("expected ringing"); return }
        #expect(try store.passesLeft(for: next) == 2)
    }

    func slotAlarmAgain(_ minute: Int) throws -> UUID {
        let raw: String = try value("SELECT id FROM alarm_registrations WHERE minute_of_day = \(minute)")!
        return UUID(uuidString: raw)!
    }

    // MARK: Early breaks and a changed schedule

    /// Days each minute rings, as registered.
    func ringDays() throws -> [Int: Int] {
        try store.db.read { db in
            Dictionary(uniqueKeysWithValues: try Row.fetchAll(
                db, sql: "SELECT minute_of_day, work_days FROM alarm_registrations WHERE kind = 'slot'"
            ).map { ($0[0] as Int, $0[1] as Int) })
        }
    }

    func begin(_ seconds: Double) throws -> UUID {
        try forgetTheFirst(seconds)
        return try #require(try store.beginEarly(now: at(seconds), calendar: calendar)).breakID
    }

    @discardableResult func repair(_ seconds: Double) throws -> SlotChanges {
        try store.repair(system: store.registeredAlarmIDs(), now: at(seconds), calendar: calendar)
    }

    let tuesday = 0b0000010

    @Test func aBreakTakenEarlyDoesNotRingTodayButDoesTomorrow() throws {
        _ = try slotAlarm()
        let id = try begin(-300)  // 9:55 takes 10:00
        #expect(try store.record(id)?.scheduledAt == slot)
        #expect(try store.beginEarly(now: at(-299), calendar: calendar) == nil)
        #expect(try store.needsRepair(now: at(-299), calendar: calendar))
        let change = try repair(-299)
        #expect(change.add.map(\.minute) == [600])
        #expect(change.lost == 0)
        #expect(try ringDays() == [580: 127, 600: 127 & ~tuesday, 620: 127, 640: 127])
        #expect(try store.missingAlarms(system: store.registeredAlarmIDs(), now: at(-298), calendar: calendar) == 0)

        _ = try store.saveReps(id, .squats, done: 10, now: at(-200), calendar: calendar)
        let day = try store.summary(now: at(-100), calendar: calendar)
        #expect(day.slots == 4)
        #expect(day.completed == 1)
        #expect(day.upcoming == [at(1200), at(2400)])
        // Within the minute the alarm would ring for the time just passed.
        #expect(try !store.needsRepair(now: at(30), calendar: calendar))
        #expect(try store.needsRepair(now: at(61), calendar: calendar))
        try repair(61)
        #expect(try ringDays()[600] == 127)
    }

    @Test func leavingEarlyGivesTheBreakBack() throws {
        _ = try slotAlarm()
        try forgetTheFirst(-300)
        let before = try store.summary(now: at(-300), calendar: calendar)
        guard let (id, grace) = try store.beginEarly(now: at(-300), calendar: calendar)
        else { Issue.record("expected a break"); return }
        try repair(-299)
        _ = try store.saveReps(id, .squats, done: 4, now: at(-290), calendar: calendar)
        #expect(try store.useMeetingPass(id, now: at(-289), calendar: calendar) == nil)
        #expect(try store.skipOpenBreaks(now: at(-280), calendar: calendar) == [grace.id])
        #expect(try store.record(id) == nil)
        try repair(-279)
        #expect(try ringDays()[600] == 127)
        #expect(try store.summary(now: at(-279), calendar: calendar) == before)
    }

    @Test func onceItsTimeHasComeABreakStartedEarlyIsLikeAnyOther() throws {
        _ = try slotAlarm()
        let id = try begin(-60)
        _ = try store.skipOpenBreaks(now: at(5), calendar: calendar)
        #expect(try store.record(id)?.status == .skipped)
    }

    @Test func anAlarmThatRingsAnywayAsksForNothing() throws {
        let alarm = try slotAlarm()
        let id = try begin(-60)
        #expect(try contact(alarm, after: 1) == .alreadyHandled(breakID: id))
        _ = try store.saveReps(id, .squats, done: 10, now: at(2), calendar: calendar)
        #expect(try contact(alarm, after: 3) == .ignored)
    }

    @Test func theOnlyWorkDayLeavesNoAlarmUntilTheTimeHasPassed() throws {
        var once = schedule
        once.workDays = WorkDays(mask: tuesday)!
        _ = try store.save(once, system: [], now: at(-7200), calendar: calendar)
        _ = try begin(-300)
        try repair(-299)
        #expect(try ringDays() == [580: tuesday, 620: tuesday, 640: tuesday])
        #expect(try store.missingAlarms(system: store.registeredAlarmIDs(), now: at(-298), calendar: calendar) == 0)
        #expect(try repair(61).lost == 0)
        #expect(try ringDays()[600] == tuesday)
    }

    @Test func extraBreaksAddRepsAndNothingElse() throws {
        _ = try slotAlarm()
        let evening = 8.0 * 3600
        try store.recordMissedSlots(rings: false, now: at(evening), calendar: calendar)
        let id = try begin(evening)
        #expect(try store.record(id)?.isExtra == true)
        #expect(try !store.needsRepair(now: at(evening), calendar: calendar))
        _ = try store.skipOpenBreaks(now: at(evening + 200), calendar: calendar)
        #expect(try store.record(id) == nil)
        _ = try store.saveReps(begin(evening + 300), .squats, done: 10, now: at(evening + 340), calendar: calendar)
        let day = try store.summary(now: at(evening + 400), calendar: calendar)
        #expect(day == DaySummary(slots: 4, completed: 0, squats: 10, next: BreakPlan(squats: 10)))
        #expect(try store.totals(now: at(evening + 400), calendar: calendar).reps == 10)
    }

    @Test func repStreakEndsWithAMissedBreak() throws {
        _ = try slotAlarm()
        for seconds in [-1500.0, -1400] {  // 9:35, takes 9:40 and 10:00
            _ = try store.saveReps(begin(seconds), .squats, done: 10, now: at(seconds + 50), calendar: calendar)
        }
        #expect(try store.totals(now: at(-1300), calendar: calendar).repStreak == 20)
        try store.recordMissedSlots(rings: false, now: at(1501), calendar: calendar)  // 10:20 missed
        var totals = try store.totals(now: at(1502), calendar: calendar)
        #expect(totals.repStreak == 0)
        #expect(totals.bestRepStreak == 20)
        _ = try store.saveReps(begin(1600), .squats, done: 10, now: at(1650), calendar: calendar)
        totals = try store.totals(now: at(1660), calendar: calendar)
        #expect(totals.repStreak == 10)
        #expect(totals.bestRepStreak == 20)
        #expect(totals.reps == 30)
    }

    /// Four breaks a day, all taken early, Monday 2026-12-14 to Friday 12-18.
    @Test func medalsAreGivenOnceWithTheBreakThatEarnedThem() throws {
        var week = schedule
        week.workDays = WorkDays(mask: 0b0011111)!
        let monday = at(-8 * 86400 - 7200)
        _ = try store.save(week, system: [], now: monday, calendar: calendar)
        var earned: [Award: Int] = [:], count = 0
        for day in 0..<5 {
            for _ in 0..<4 {
                let now = monday.addingTimeInterval(Double(day) * 86400 + Double(count % 4) * 60)
                let id = try #require(try store.beginEarly(now: now, calendar: calendar)).breakID
                _ = try store.saveReps(id, .squats, done: 10, now: now.addingTimeInterval(30), calendar: calendar)
                count += 1
                for medal in try store.awards(for: id, now: now, calendar: calendar) { earned[medal.award] = count }
            }
        }
        #expect(earned == [.breaks(1): 1, .breaks(10): 10, .reps(100): 10, .ahead: 5, .cleanWeek: 20])
        try store.giveAwards(now: monday.addingTimeInterval(5 * 86400), calendar: calendar)
        #expect(try value("SELECT count(*) FROM medal_awards") == 5)
        let totals = try store.totals(now: monday.addingTimeInterval(4 * 86400 + 400), calendar: calendar)
        #expect(Set(totals.awards.map(\.award)) == Set(earned.keys))
        #expect(totals.awards.first?.award == .cleanWeek)
        #expect(totals.week?.goal == .init(done: 5, total: 5, state: .reached))
    }

    @Test func medalsForRepsDoneBeforeMedalsExisted() throws {
        _ = try slotAlarm()
        for i in 0..<10 {
            _ = try store.saveReps(
                begin(9000 + Double(i) * 60), .squats, done: 10, now: at(9030 + Double(i) * 60), calendar: calendar)
        }
        try store.db.write { try $0.execute(sql: "DELETE FROM medal_awards") }
        try store.giveAwards(now: at(10000), calendar: calendar)
        // With the time they were earned, and not as news for the next break.
        let medals = try store.totals(now: at(10000), calendar: calendar).awards
        #expect(medals.first { $0.award == .breaks(1) }?.at == at(9030))
        #expect(medals.first { $0.award == .reps(100) }?.at == at(9570))
        let next = try begin(10100)
        _ = try store.saveReps(next, .squats, done: 10, now: at(10130), calendar: calendar)
        #expect(try store.awards(for: next, now: at(10131), calendar: calendar).isEmpty)
    }

    // MARK: Found while testing the flows

    /// The 9:40 alarm was left ringing, and now the one for 10:00 rings too.
    @Test(arguments: [true, false]) func twoAlarmsRingingAtOnceLeaveTheNewerBreakOpen(newestFirst: Bool) throws {
        let new = try slotAlarm(600)
        let old = try slotAlarm(580)
        for alarm in newestFirst ? [new, old] : [old, new] { _ = try contact(alarm, after: 5) }
        #expect(try store.openBreak()?.scheduledAt == slot)
        #expect(try statuses() == ["missed", "ringing"])
    }

    /// Three years, ten breaks a day. `summary` runs on every rep.
    @Test func aLongHistoryStaysFast() throws {
        let day = Schedule(workDays: .everyDay, startMinute: 585, endMinute: 1020, interval: 45)
        _ = try store.save(day, system: [], now: at(-1095 * 86400), calendar: calendar)
        let clock = ContinuousClock()
        let fill = try clock.measure { try store.recordMissedSlots(rings: false, now: slot, calendar: calendar) }
        #expect(try value("SELECT count(*) FROM breaks") == 10950)
        let summary = try clock.measure { _ = try store.summary(now: slot, calendar: calendar) }
        let totals = try clock.measure { _ = try store.totals(now: slot, calendar: calendar) }
        print("LONG HISTORY fill \(fill) summary \(summary) totals \(totals)")
        #expect(summary < .milliseconds(100))
        #expect(totals < .milliseconds(300))
    }

    // MARK: Changing the schedule during the day, and time off

    /// Answers the alarms at these minutes and does the set.
    func finish(_ minutes: [Int], day: Double = 0) throws {
        for minute in minutes {
            let now = at(day * 86400 + Double(minute - 600) * 60 + 5)
            guard case .ringing(let id, _) = try store.recordContact(
                alarmID: slotAlarmAgain(minute), now: now, calendar: calendar)
            else { Issue.record("no alarm at \(minute)"); return }
            _ = try store.saveReps(id, .squats, done: 10, now: now.addingTimeInterval(30), calendar: calendar)
        }
    }

    @discardableResult func change(at seconds: Double, startToday: Bool = false, _ edit: (inout Schedule) -> Void) throws -> SlotChanges {
        var new = try #require(try store.schedule())
        edit(&new)
        return try store.save(
            new, system: store.registeredAlarmIDs(), startToday: startToday, now: at(seconds), calendar: calendar)
    }

    func day(_ seconds: Double) throws -> DaySummary { try store.summary(now: at(seconds), calendar: calendar) }

    @Test func aFinishedDayStaysFinishedWhenTheHoursGrow() throws {
        _ = try slotAlarm()
        try finish([580, 600, 620, 640])
        #expect(try day(3600).isFinished)
        try change(at: 3600) { $0.endMinute = 1200 }
        #expect(try day(3601).slots == 4)
        #expect(try day(3601).streak.current == 1)
        #expect(try day(3601).startsTomorrow)
        // The new minutes do not ring today, the old ones are over.
        #expect(try ringDays().filter { $0.value & 0b10 != 0 }.keys.sorted() == [580, 600, 620, 640])
        #expect(try ringDays().count == 31)
        #expect(try !store.needsRepair(now: at(3601), calendar: calendar))
        // A set tonight is an extra one.
        let extra = try #require(try store.beginEarly(now: at(4000), calendar: calendar)).breakID
        #expect(try store.record(extra)?.isExtra == true)
        _ = try store.skipOpenBreaks(now: at(4010), calendar: calendar)
        // A second change the same evening
        try change(at: 5000) { $0.interval = 30 }
        #expect(try day(5001).slots == 4)

        // Tomorrow everything rings again.
        try store.recordMissedSlots(rings: false, now: at(50400 + 60), calendar: calendar)  // midnight
        #expect(try statuses().count == 4)
        #expect(try store.needsRepair(now: at(50400 + 60), calendar: calendar))
        _ = try store.repair(system: store.registeredAlarmIDs(), now: at(50400 + 60), calendar: calendar)
        #expect(try ringDays().allSatisfy { $0.value == 127 })
        #expect(try day(50400 + 60).slots == 21)
        #expect(try day(50400 + 60).streak.current == 1)
        #expect(try !day(50400 + 60).startsTomorrow)
    }

    @Test func anAlarmThatRingsBeforeTheNewScheduleStartsAsksForNothing() throws {
        _ = try slotAlarm()
        try finish([580, 600, 620, 640])
        try change(at: 3600) { $0.endMinute = 1200 }
        // Registered as if the system had not taken Tuesday out.
        try store.db.write { try $0.execute(sql: "UPDATE alarm_registrations SET work_days = 127") }
        #expect(try store.recordContact(alarmID: slotAlarmAgain(700), now: at(6005), calendar: calendar) == .ignored)
        #expect(try statuses().count == 4)
    }

    @Test func aDayThatDoesNotCountYetTakesTheNewHoursAtOnce() throws {
        _ = try slotAlarm()
        try forgetTheFirst(0)
        try finish([600])  // 1 of 4
        try store.recordMissedSlots(rings: false, now: at(3600), calendar: calendar)
        try change(at: 3600) { $0.endMinute = 720 }  // 11:20 and 11:40 are left
        #expect(try !day(3601).startsTomorrow)
        #expect(try day(3601).slots == 6)
        #expect(try day(3601).streak.current == 0)
        try finish([680])
        #expect(try day(5000).streak.current == 0)
        try finish([700])
        #expect(try day(7000).streak.current == 1)  // 3 of 6, and all of the rest
        try store.recordMissedSlots(rings: false, now: at(86400 - 3600), calendar: calendar)
        #expect(try day(86400 - 3600).streak.current == 1)
    }

    /// Seven missed, one left after a change: done.
    @Test func theRestIsEnoughAfterAChange() throws {
        _ = try store.save(
            Schedule(workDays: .everyDay, startMinute: 480, endMinute: 660, interval: 20), system: [],
            now: at(-3 * 3600), calendar: calendar)
        try store.recordMissedSlots(rings: false, now: at(301), calendar: calendar)  // up to 10:00
        #expect(try day(302).slots == 9)
        try change(at: 400) { $0.endMinute = 640 }  // 10:20 is left
        try finish([620])
        #expect(try day(2000).slots == 8)
        #expect(try day(2000).completed == 1)
        #expect(try day(2000).streak.current == 1)
        // It stays so the next day, whatever the schedule is then.
        try change(at: 86400 - 7200) { $0.interval = 45 }
        #expect(try day(86400 - 7200).streak.current == 1)
    }

    @Test func aRepairOrAnotherExerciseDoesNotStartTheDayAgain() throws {
        _ = try slotAlarm()
        try store.recordMissedSlots(rings: false, now: at(301), calendar: calendar)
        try change(at: 400) { _ in }
        try change(at: 410) { $0.mission = .pushups }
        try change(at: 420) { $0.mission = .squats }
        #expect(try value("SELECT count(*) FROM day_restarts") == 0)
        try finish([620])
        #expect(try day(2000).streak.current == 0)
    }

    @Test func timeOffKeepsTheStreakAndLeavesNoGap() throws {
        _ = try slotAlarm()
        try finish([580, 600, 620, 640])
        // Wednesday: the first alarm rings on holiday. Back on Friday evening.
        try store.recordMissedSlots(rings: false, now: at(86400 - 800), calendar: calendar)
        #expect(try statuses().last == "missed")
        let off = try change(at: 86400 - 700) { $0.enabled = false }
        #expect(off.cancel.count == 4)
        #expect(try day(86400).streak.current == 1)
        #expect(try day(3 * 86400).streak.current == 1)
        #expect(try store.totals(now: at(2 * 86400), calendar: calendar).week?.marks[1...3] == [.counted, .rest, .rest])
        try change(at: 3 * 86400 + 7200) { $0.enabled = true }
        #expect(try day(3 * 86400 + 7200).slots == 0)
        #expect(try day(4 * 86400 - 3600).streak.current == 1)
        #expect(try value("SELECT count(*) FROM breaks") == 5)
        // Saturday counts on.
        try finish([580, 600, 620, 640], day: 4)
        #expect(try day(4 * 86400 + 7200).streak.current == 2)
        let days = try store.db.read { try Row.fetchOne($0, sql: "SELECT start_date, end_date FROM time_off") }
        #expect(days?["start_date"] == "2026-12-23")
        #expect(days?["end_date"] == "2026-12-25")
    }

    @Test func turningTimeOffOnAndOffAgainKeepsTheRestOfTheDay() throws {
        _ = try slotAlarm()
        try finish([580, 600])
        try change(at: 60) { $0.enabled = false }
        try change(at: 90) { $0.enabled = true }
        #expect(try day(100).slots == 4)
        #expect(try !day(100).startsTomorrow)
        #expect(try ringDays().allSatisfy { $0.value == 127 })
    }

    /// The long way round to the same.
    @Test func aFinishedDayStaysFinishedThroughTimeOff() throws {
        _ = try slotAlarm()
        try finish([580, 600, 620, 640])
        try change(at: 3600) { $0.enabled = false }
        try change(at: 3610) { $0.endMinute = 1200 }
        try change(at: 3620) { $0.enabled = true }
        #expect(try day(3630).slots == 4)
        #expect(try day(3630).startsTomorrow)
    }

    /// The version on the phone: alarms are off, breaks are there.
    @Test func theFirstVersionIsUpgraded() throws {
        let db = try DatabaseQueue()
        try Migrations.migrator.migrate(db, upTo: "v1")
        try db.write { db in
            try db.execute(sql: """
                INSERT INTO schedule VALUES ('s', 1, 127, 560, 660, 20, 'squats', 0, 1797926400000, \(at(3600).ms));
                INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target,
                  pushups_target, squats_done, created_at, updated_at)
                VALUES ('00000000-0000-0000-0000-000000000001', 'slot', \(slot.ms), '2026-12-22', 'GMT', 'completed',
                  10, 0, 10, \(slot.ms), \(slot.ms));
                """)
        }
        let old = try BreakStore(db)
        #expect(try old.schedule()?.enabled == false)
        let day = try old.summary(now: at(86400), calendar: calendar)
        #expect(day.streak.current == 1)
        #expect(try db.read { try String.fetchOne($0, sql: "SELECT start_date FROM time_off") } == "2026-12-22")
        var on = schedule
        on.enabled = true
        _ = try old.save(on, system: [], now: at(86400), calendar: calendar)
        #expect(try db.read { try String.fetchOne($0, sql: "SELECT end_date FROM time_off") } == "2026-12-23")
    }
}
