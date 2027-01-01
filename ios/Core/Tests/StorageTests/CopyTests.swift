import Core
import Foundation
import GRDB
import Testing
@testable import Storage

/// A copy the user keeps in a file, and puts back.
extension StorageTests {
    private static let evening = 2 * 86400 + 7200.0

    private func threeDays() throws {
        _ = try slotAlarm()
        for day in 0..<3 { try finish([580, 600, 620, 640], day: Double(day)) }
    }

    private func wake(_ store: BreakStore, _ seconds: Double, system: Set<UUID> = []) throws -> SlotChanges {
        _ = try store.missAbandonedBreaks(now: at(seconds), calendar: calendar)
        try store.recordMissedSlots(rings: false, now: at(seconds), calendar: calendar)
        try store.giveAwards(now: at(seconds), calendar: calendar)
        return try store.repair(system: system, now: at(seconds), calendar: calendar)
    }

    private func count(_ store: BreakStore, _ sql: String) throws -> Int {
        try store.db.read { try Int.fetchOne($0, sql: "SELECT count(*) FROM " + sql)! }
    }

    /// The bytes of a database that was changed by hand.
    private func changed(_ sql: String) throws -> Data {
        let other = try DatabaseQueue()
        try store.db.backup(to: other)
        try other.writeWithoutTransaction { db in
            try db.execute(sql: "PRAGMA foreign_keys = OFF; PRAGMA ignore_check_constraints = ON")
            try db.execute(sql: sql)
        }
        // Not through a store: that would run missing steps first.
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try other.vacuum(into: url.path)
        return try Data(contentsOf: url)
    }

    @Test func aCopyBringsEverythingToANewApp() throws {
        try threeDays()
        try store.setHidesBoar(true)
        try store.setAlarmSound("oink-house")
        try store.noteStory("kite", now: at(0))
        let before = try store.totals(now: at(Self.evening), calendar: calendar)
        let copy = try HistoryCopy(store.copy()), new = try BreakStore(DatabaseQueue())
        #expect(copy.breaksDone == 12)
        try new.putBack(copy, now: at(Self.evening), calendar: calendar)
        let changes = try wake(new, Self.evening)
        #expect(changes.add.map(\.minute) == [580, 600, 620, 640] && changes.lost == 0)
        let after = try new.totals(now: at(Self.evening), calendar: calendar)
        #expect(after.reps == 120 && after.journal == before.journal && after.awards.map(\.at) == before.awards.map(\.at))
        #expect(try new.schedule() == schedule && new.hidesBoar() && new.alarmSound() == "oink-house" && new.stories() == ["kite": at(0)])
        #expect(try new.summary(now: at(Self.evening), calendar: calendar).streak.current == 3)
        // The app goes on in it.
        #expect(try new.breaksDone() == 12)
        try new.setHidesBoar(false)
    }

    /// The alarms of before are not in the copy: they go, and nothing is said about lost ones.
    @Test func theAlarmsOfBeforeGo() throws {
        try threeDays()
        let data = try store.copy(), old = try store.slotAlarmIDs()
        try change(at: Self.evening) { $0.endMinute = 640 }
        let system = try store.registeredAlarmIDs().union(old)
        try store.putBack(HistoryCopy(data), now: at(Self.evening), calendar: calendar)
        let changes = try wake(store, Self.evening, system: system)
        #expect(Set(changes.cancel) == system && changes.add.count == 4 && changes.lost == 0)
        #expect(try store.schedule() == schedule)
    }

    /// Also on the phone it was made on: the days since the copy end no streak.
    @Test(arguments: [1, 5, 40]) func theDaysSinceTheCopyAreNotMissed(days: Int) throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try threeDays()
        let path = folder.appending(path: "breaks.sqlite").path, morning = Double(3 + days) * 86400 - 7200
        try store.db.backup(to: DatabaseQueue(path: path))
        let file = try BreakStore(path: path, now: at(Self.evening), calendar: calendar), data = try file.copy()
        _ = try wake(file, morning)
        try file.putBack(HistoryCopy(data), now: at(morning), calendar: calendar)
        _ = try wake(file, morning)
        #expect(try file.summary(now: at(morning), calendar: calendar).streak.current == 3)
        #expect(try count(file, "breaks WHERE status = 'missed'") == 0 && count(file, "gaps") == 1)
        // The next start takes it for no other file.
        let again = try BreakStore(path: path, now: at(morning + 60), calendar: calendar)
        #expect(try count(again, "gaps") == 1 && again.breaksDone() == 12)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["breaks.sqlite"])
    }

    @Test func aCopyMadeInTheMiddleOfASetDoesNotOpenIt() throws {
        let id = try ring().breakID
        _ = try store.startMission(id, now: at(5), calendar: calendar)
        try store.putBack(HistoryCopy(store.copy()), now: at(86400 - 7200), calendar: calendar)
        #expect(try store.openBreak() == nil && wake(store, 86400 - 7200).add.count == 4)
    }

    /// Made by the first version: later steps are caught up with.
    @Test func anOldCopyIsBroughtUpToDate() throws {
        let old = try DatabaseQueue()
        try Migrations.migrator.migrate(old, upTo: "v1")
        try old.write {
            try $0.execute(sql: "INSERT INTO schedule VALUES ('s', 1, 127, 580, 660, 20, 'squats', 1, 0, 0)")
        }
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try old.vacuum(into: url.path)
        try store.putBack(HistoryCopy(Data(contentsOf: url)), now: at(0), calendar: calendar)
        #expect(try store.schedule()?.squatReps == 10 && store.alarmSound() == nil)
    }

    @Test func otherFilesAreRefusedAndNothingChanges() throws {
        try threeDays()
        let good = try store.copy()
        var damaged = good
        for i in stride(from: 4096, to: damaged.count, by: 7) { damaged[i] = 0xA5 }
        let id = "'\(UUID().uuidString)'"
        let files: [Data] = try [
            Data(), Data("hello".utf8), Data(repeating: 7, count: 9000), damaged, good.prefix(good.count / 2),
            changed("DELETE FROM schedule"),
            changed("DROP TABLE holds"),
            changed("ALTER TABLE breaks DROP COLUMN zone_id"),
            changed("CREATE TABLE guests (id TEXT)"),
            changed("CREATE TRIGGER t AFTER INSERT ON breaks BEGIN DELETE FROM medal_awards; END"),
            changed("CREATE VIEW v AS SELECT * FROM breaks"),
            changed("UPDATE breaks SET id = 'x' WHERE id = (SELECT id FROM breaks LIMIT 1)"),
            changed("UPDATE schedule SET interval_min = 0"),
            changed("UPDATE breaks SET status = 'nonsense'"),
            changed("INSERT INTO medal_awards VALUES (\(id), 'm', \(id), 0, 0, 0)"),
            changed("DELETE FROM grdb_migrations"),
        ]
        for (i, file) in files.enumerated() {
            #expect(throws: CopyError.foreign, "file \(i)") { try HistoryCopy(file) }
        }
        #expect(throws: CopyError.newer) { try HistoryCopy(changed("INSERT INTO grdb_migrations VALUES ('v99')")) }
        #expect(try store.copy() == good)
    }
}
