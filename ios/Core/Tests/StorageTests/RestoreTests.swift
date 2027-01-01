import Core
import Foundation
import GRDB
import Testing
@testable import Storage

/// What a phone's backup puts back: the file as it was. The system's alarms are not in it.
extension StorageTests {
    /// Copies the store as a file, like a backup does, and opens the copy.
    private func restored() throws -> BreakStore {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let old = folder.appending(path: "breaks.sqlite"), new = folder.appending(path: "restored.sqlite")
        let file = try DatabaseQueue(path: old.path)
        try store.db.backup(to: file)
        // No second file beside it that a backup could miss.
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["breaks.sqlite"])
        try FileManager.default.copyItem(at: old, to: new)
        let memory = try DatabaseQueue()
        try DatabaseQueue(path: new.path).backup(to: memory)
        return try BreakStore(memory)
    }

    /// The order of `AppModel.reconcile`.
    private func wake(_ store: BreakStore, _ seconds: Double) throws -> SlotChanges {
        _ = try store.missAbandonedBreaks(now: at(seconds), calendar: calendar)
        try store.recordMissedSlots(rings: false, now: at(seconds), calendar: calendar)
        try store.giveAwards(now: at(seconds), calendar: calendar)
        return try store.repair(system: [], now: at(seconds), calendar: calendar)
    }

    @Test func aRestoredCopyHasEverythingAndSetsAllAlarmsAgain() throws {
        _ = try slotAlarm()
        for day in 0..<3 { try finish([580, 600, 620, 640], day: Double(day)) }
        let evening = 2 * 86400 + 7200.0
        let before = try store.totals(now: at(evening), calendar: calendar)
        let copy = try restored()
        #expect(try copy.schedule() == schedule)
        #expect(try copy.missingAlarms(system: [], now: at(evening), calendar: calendar) == 4)
        let old = try copy.slotAlarmIDs(), changes = try wake(copy, evening)
        #expect(changes.add.map(\.minute) == [580, 600, 620, 640] && changes.lost == 4)
        #expect(changes.add.allSatisfy { $0.workDays == .everyDay && !old.contains($0.id) })
        #expect(try copy.missingAlarms(system: Set(changes.add.map(\.id)), now: at(evening), calendar: calendar) == 0)
        let after = try copy.totals(now: at(evening), calendar: calendar)
        #expect(after.reps == 120 && after.reps == before.reps)
        #expect(after.awards.map(\.award) == before.awards.map(\.award) && after.awards.map(\.at) == before.awards.map(\.at))
        #expect(after.journal == before.journal)
        #expect(try copy.summary(now: at(evening), calendar: calendar).streak.current == 3)
    }

    /// Nobody opened the app: the same file with the same days, and they are missed.
    @Test(arguments: [(1, 3), (2, 0)]) func daysWithoutTheAppAreMissed(days: Int, streak: Int) throws {
        _ = try slotAlarm()
        for day in 0..<3 { try finish([580, 600, 620, 640], day: Double(day)) }
        let copy = try restored(), morning = Double(3 + days) * 86400 - 7200
        _ = try wake(copy, morning)
        #expect(try copy.summary(now: at(morning), calendar: calendar).streak.current == streak)
        let totals = try copy.totals(now: at(morning), calendar: calendar)
        #expect(totals.reps == 120)
        #expect(totals.awards.contains { $0.award == .breaks(10) })
    }

    /// The file as it was at `backup`, put back and opened at `now`. `again`: and opened once more then.
    /// `moved`: false for a phone that stayed the same.
    private func opened(_ now: Double, backup: Double, moved: Bool = true, again: Double? = nil) throws -> BreakStore {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let old = folder.appending(path: "breaks.sqlite").path, new = folder.appending(path: "restored.sqlite").path
        try store.db.backup(to: DatabaseQueue(path: old))
        _ = try BreakStore(path: old, now: at(backup), calendar: calendar)
        if moved { try FileManager.default.copyItem(atPath: old, toPath: new) }
        let path = moved ? new : old
        var file = try BreakStore(path: path, now: at(now), calendar: calendar)
        if let again {
            _ = try wake(file, now)
            file = try BreakStore(path: path, now: at(again), calendar: calendar)
        }
        let memory = try DatabaseQueue()
        try file.db.backup(to: memory)
        return try BreakStore(memory)
    }

    private func threeDays() throws {
        _ = try slotAlarm()
        for day in 0..<3 { try finish([580, 600, 620, 640], day: Double(day)) }
    }

    private static let evening = 2 * 86400 + 7200.0

    /// Opened in the morning, before the first break.
    @Test(arguments: [1, 2, 5, 40]) func daysSinceTheBackupLeaveTheStreakAlone(days: Int) throws {
        try threeDays()
        let before = try store.summary(now: at(Self.evening), calendar: calendar).streak
        let morning = Double(3 + days) * 86400 - 7200
        let copy = try opened(morning, backup: Self.evening)
        let changes = try wake(copy, morning)
        #expect(changes.add.count == 4)
        let day = try copy.summary(now: at(morning), calendar: calendar)
        #expect(day.streak == before && before.current == 3)
        #expect(day.slots == 4 && day.upcoming.count >= 4)
        #expect(try copy.newFreezes(now: at(morning), calendar: calendar).isEmpty)
        let totals = try copy.totals(now: at(morning), calendar: calendar)
        #expect(totals.reps == 120 && totals.repStreak == 120)
        #expect(try copy.db.read { try Int.fetchOne($0, sql: "SELECT count(*) FROM breaks WHERE status = 'missed'") } == 0)
    }

    /// Opening the app on the same phone, or after the update that brought this rule, forgives nothing.
    @Test func onlyACopyIsForgiven() throws {
        try threeDays()
        let morning = 5 * 86400 - 7200.0
        let same = try opened(morning, backup: Self.evening, moved: false)
        _ = try wake(same, morning)
        #expect(try same.summary(now: at(morning), calendar: calendar).streak.current == 0)
        #expect(try same.lastRestore() == nil)
        try store.settle(in: 7, now: at(morning), calendar: calendar)
        _ = try wake(store, morning)
        #expect(try store.summary(now: at(morning), calendar: calendar).streak.current == 0)
        #expect(try store.lastRestore() == nil)
    }

    /// Days after the restore are missed like any other.
    @Test func theSecondStartForgivesNothingMore() throws {
        try threeDays()
        let copy = try opened(5 * 86400 - 7200, backup: Self.evening, again: 7 * 86400 - 7200)
        _ = try wake(copy, 7 * 86400 - 7200)
        // Two days, one freeze.
        #expect(try copy.summary(now: at(7 * 86400 - 7200), calendar: calendar).streak.current == 0)
        #expect(try value(copy, "SELECT count(*) FROM breaks WHERE status = 'missed'") == 8)
        #expect(try value(copy, "SELECT count(*) FROM gaps") == 1)
    }

    /// Put back on day 4 at 10:10, with 10:20 and 10:40 to come.
    @Test(arguments: [(true, 4), (false, 3)]) func theRestOfTheDayCanCountButNotEndTheStreak(isDone: Bool, streak: Int) throws {
        try threeDays()
        let now = 4 * 86400 + 600.0
        let copy = try opened(now, backup: Self.evening)
        _ = try wake(copy, now)
        #expect(try copy.summary(now: at(now), calendar: calendar).slots == 2)
        if isDone {
            for minute in [620, 640] {
                let id: String = try value(copy, "SELECT id FROM alarm_registrations WHERE minute_of_day = \(minute)")!
                let time = at(4 * 86400 + Double(minute - 600) * 60 + 5)
                guard case .ringing(let id, _) = try copy.recordContact(alarmID: UUID(uuidString: id)!, now: time, calendar: calendar)
                else { Issue.record("no alarm"); return }
                _ = try copy.saveReps(id, .squats, done: 10, now: time, calendar: calendar)
            }
        }
        for later: Double in [4 * 86400 + 7200, 5 * 86400 - 7200] {
            _ = try wake(copy, later)
            let day = try copy.summary(now: at(later), calendar: calendar).streak
            #expect(day.current == streak && day.freezes == 1)
        }
    }

    /// One of four done, the backup at 9:50. That is no full day, and not one that counts.
    @Test func theDayOfTheBackupIsNotMadeShorter() throws {
        try threeDays()
        try finish([580], day: 3)
        let morning = 5 * 86400 - 7200.0
        let copy = try opened(morning, backup: 3 * 86400 - 600)
        _ = try wake(copy, morning)
        #expect(try copy.summary(now: at(morning), calendar: calendar).streak.current == 3)
        let journal = try #require(try copy.totals(now: at(morning), calendar: calendar).journal)
        let day = journal[journal.today - 2].tally
        #expect(day.slots == 4 && day.completed == 1 && day.isOff && !day.counts)
    }

    /// Two of four are half: it counted already.
    @Test func theDayOfTheBackupCountsWhenHalfWasDone() throws {
        try threeDays()
        try finish([580, 600], day: 3)
        let morning = 7 * 86400 - 7200.0
        let copy = try opened(morning, backup: 3 * 86400 + 600)
        _ = try wake(copy, morning)
        #expect(try copy.summary(now: at(morning), calendar: calendar).streak.current == 4)
    }

    /// What was missed before the backup stays missed.
    @Test func aDayMissedBeforeTheBackupStaysMissed() throws {
        try threeDays()
        _ = try wake(store, 3 * 86400 + 7200)
        let morning = 6 * 86400 - 7200.0
        let copy = try opened(morning, backup: 3 * 86400 + 7200)
        _ = try wake(copy, morning)
        let streak = try copy.summary(now: at(morning), calendar: calendar).streak
        #expect(streak.current == 3 && streak.freezes == 0 && streak.frozen.count == 1)
    }

    @Test func aSetOpenDuringTheBackupIsNeitherDoneNorMissed() throws {
        let id = try ring().breakID
        _ = try store.startMission(id, now: at(5), calendar: calendar)
        let copy = try opened(86400 - 7200, backup: 10)
        let changes = try wake(copy, 86400 - 7200)
        #expect(try copy.openBreak() == nil && copy.record(id) == nil)
        #expect(changes.add.count == 4 && changes.due.isEmpty)
        #expect(try copy.registeredAlarmIDs() == Set(changes.add.map(\.id)))
    }

    @Test func aMeetingDuringTheBackupLeavesNothingBehind() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        // Before the meeting is over its break still comes.
        #expect(try wake(opened(600, backup: -280), 600).due.map(\.at) == [at(1560)])
        let copy = try opened(86400 - 7200, backup: -280), next = try wake(copy, 86400 - 7200)
        #expect(next.due.isEmpty && next.add.allSatisfy { $0.workDays == .everyDay })
        #expect(try value(copy, "SELECT count(*) FROM breaks WHERE status = 'scheduled'") == 0)
    }

    @Test func timeOffAndACopyWithoutAScheduleAreFine() throws {
        #expect(try opened(86400, backup: 0).schedule() == nil)
        try threeDays()
        try change(at: Self.evening) { $0.enabled = false }
        let copy = try opened(9 * 86400, backup: Self.evening + 60)
        #expect(try copy.lastRestore() == nil)
        #expect(try copy.summary(now: at(9 * 86400), calendar: calendar).streak.current == 3)
    }

    private func value<T: DatabaseValueConvertible>(_ store: BreakStore, _ sql: String) throws -> T? {
        try store.db.read { try T.fetchOne($0, sql: sql) }
    }

    @Test func aBackupTakenDuringASetDoesNotOpenIt() throws {
        let id = try ring().breakID
        _ = try store.startMission(id, now: at(5), calendar: calendar)
        _ = try store.saveReps(id, .squats, done: 4, now: at(20), calendar: calendar)
        let copy = try restored()
        #expect(try copy.openBreak() != nil)
        let changes = try wake(copy, 86400 - 7200)
        #expect(try copy.openBreak() == nil)
        #expect(changes.add.count == 4 && changes.due.isEmpty)
        #expect(try copy.registeredAlarmIDs() == Set(changes.add.map(\.id)))
    }

    @Test func aBackupTakenDuringAMeetingRingsAtItsEnd() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        // Put back before the meeting is over, and the next day.
        #expect(try wake(restored(), 600).due.map(\.at) == [at(1560)])
        let copy = try restored(), next = try wake(copy, 86400 - 7200)
        #expect(next.due.isEmpty && next.add.count == 4)
        #expect(next.add.allSatisfy { $0.workDays == .everyDay })
    }
}
