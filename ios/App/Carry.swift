#if DEBUG
import Foundation

/// Carries the history to the Mac and back: `xcrun devicectl` may not read the App Group, but it may read the app's own folder.
/// Launch with `-carry out` to put a copy into Documents, or `-carry in` to take the copy there as the history.
/// The one that was there is kept beside it as `breaks-before.sqlite`. See `tools/history.sh`.
enum Carry {
    /// Before the database is opened, so that the file is whole.
    static func run(_ database: URL) throws {
        let files = FileManager.default, copy = URL.documentsDirectory.appending(path: "breaks.sqlite")
        switch UserDefaults.standard.string(forKey: "carry") {
        case "out":
            try? files.removeItem(at: copy)
            try files.copyItem(at: database, to: copy)
        case "in":
            guard files.fileExists(atPath: copy.path) else { throw CocoaError(.fileNoSuchFile) }
            if files.fileExists(atPath: database.path) {
                let before = URL.documentsDirectory.appending(path: "breaks-before.sqlite")
                try? files.removeItem(at: before)
                try files.moveItem(at: database, to: before)
            }
            // A new file, so the app knows it for a backup and forgives the days between.
            try files.copyItem(at: copy, to: database)
        default: break
        }
    }
}
#endif
