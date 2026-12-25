import Core
import Foundation

/// In the App Group: the app and the widget reach them.
enum AppFiles {
    static let container: URL? = (Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String)
        .flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
    static let log = container?.appending(path: "log.txt")
    static let database = container?.appending(path: "breaks.sqlite")
    /// For the widget, which reads nothing else.
    static let glance = container?.appending(path: "glance.json")
}

extension Glance {
    static func read() -> Glance? {
        AppFiles.glance.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Glance.self, from: $0) }
    }
}
