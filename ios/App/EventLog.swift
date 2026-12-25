import Foundation

/// Plain text log in the App Group, so what an intent did while the app was
/// closed is still readable later. Debug builds only.
enum EventLog {
    private static let lock = NSLock()

    static func add(_ message: @autoclosure () -> String) {
        #if DEBUG
        write(message())
        #endif
    }

    private static func write(_ message: String) {
        let time = Date.now.formatted(
            .dateTime.month().day().hour().minute().second().secondFraction(.fractional(1)))
        let line = "\(time) [pid \(getpid())] \(message)\n"
        lock.withLock {
            guard let url = AppFiles.log else { return }
            if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: Data(line.utf8))
            } else {
                try? Data(line.utf8).write(to: url)
            }
        }
    }
}
