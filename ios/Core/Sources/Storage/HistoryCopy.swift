import Core
import Foundation
import GRDB

/// What a copy the user picked cannot be used for.
public enum CopyError: Error {
    /// Another kind of file, or a damaged one.
    case foreign
    /// Made by a version of the app that knows more than this one.
    case newer
}

/// The whole history and the settings, read from a file and found to be in order. Held in memory: the file is not needed any more.
public struct HistoryCopy: Sendable {
    public let breaksDone: Int
    fileprivate let db: DatabaseQueue

    /// The file comes from outside, so nothing in it is taken for granted.
    public init(_ data: Data) throws {
        let folder = try BreakStore.newFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "copy.sqlite")
        try data.write(to: url)
        do {
            db = try DatabaseQueue()
            // `file` is closed before the folder goes.
            let file = try DatabaseQueue(path: url.path)
            try file.read(Self.look)
            try file.backup(to: db)
            try file.close()
            // An older version of the app may have made it.
            try Migrations.migrator.migrate(db)
            let fresh = try DatabaseQueue()
            try Migrations.migrator.migrate(fresh)
            guard try db.read(Self.columns) == fresh.read(Self.columns) else { throw CopyError.foreign }
            breaksDone = try db.read(BreakStore.breaksDone)
        } catch is DatabaseError { throw CopyError.foreign }
    }

    private static func look(_ db: Database) throws {
        // Also finds rows that break the rules of their table.
        guard try String.fetchOne(db, sql: "PRAGMA integrity_check") == "ok",
            try Row.fetchOne(db, sql: "PRAGMA foreign_key_check") == nil else { throw CopyError.foreign }
        guard try Migrations.migrator.appliedIdentifiers(db).contains("v1") else { throw CopyError.foreign }
        guard try !Migrations.migrator.hasBeenSuperseded(db) else { throw CopyError.newer }
        // The app makes neither, and they could act later on.
        let acts = try Bool.fetchOne(db, sql: "SELECT EXISTS (SELECT 1 FROM sqlite_master WHERE type IN ('trigger', 'view'))")!
        let ids = try String.fetchAll(db, sql: "SELECT id FROM breaks")
        guard !acts, try BreakStore.hasSchedule(db), ids.allSatisfy({ UUID(uuidString: $0) != nil }) else { throw CopyError.foreign }
    }

    private static func columns(_ db: Database) throws -> Set<[String]> {
        Set(try Row.fetchAll(db, sql: "SELECT m.name, c.name FROM sqlite_master m, pragma_table_info(m.name) c WHERE m.type = 'table'")
            .map { [$0[0], $0[1]] })
    }
}

/// A copy of the history in a file, for the user to keep. The rule is in docs/rules.md.
extension BreakStore {
    /// One whole file without a second one beside it.
    public func copy() throws -> Data {
        let folder = try Self.newFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "copy.sqlite")
        try db.vacuum(into: url.path)
        // Paces are kept for eight days, and nobody could forget them in a file. Emptied, not only marked as free.
        let file = try DatabaseQueue(path: url.path)
        try file.write { try $0.execute(sql: "DELETE FROM paces") }
        try file.vacuum()
        try file.close()
        return try Data(contentsOf: url)
    }

    public func breaksDone() throws -> Int { try db.read(Self.breaksDone) }

    /// All or nothing: the copy takes the place of everything in here. As with the backup of a phone, the breaks since then
    /// are neither done nor missed. The alarms are not in a copy: `repair` sets them, and drops those of before.
    public func putBack(_ copy: HistoryCopy, now: Date = .now, calendar: Calendar = .current) throws {
        try copy.db.write { db in
            try db.execute(sql: "DELETE FROM alarm_registrations")
            // No file has this number, so it counts as another one also on the phone it was made on.
            try db.execute(sql: "INSERT OR REPLACE INTO file_home VALUES (1, 0)")
        }
        try BreakStore(copy.db).settle(in: Self.fileNumber(db.path) ?? 1, now: now, calendar: calendar)
        try copy.db.backup(to: db)
    }

    /// nil for one in memory.
    static func fileNumber(_ path: String) throws -> Int64? {
        guard path != ":memory:" else { return nil }
        return try FileManager.default.attributesOfItem(atPath: path)[.systemFileNumber] as? Int64
    }

    fileprivate static func breaksDone(_ db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT count(*) FROM breaks WHERE status = 'completed'")!
    }

    fileprivate static func hasSchedule(_ db: Database) throws -> Bool {
        try Bool.fetchOne(db, sql: "SELECT EXISTS (SELECT 1 FROM schedule)")!
    }

    fileprivate static func newFolder() throws -> URL {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
