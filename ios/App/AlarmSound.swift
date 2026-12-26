import ActivityKit
import SwiftUI

/// What an alarm sounds like.
struct AlarmSound: Hashable, Identifiable {
    /// The file without its ending, and what the database keeps. nil: the system's own sound.
    let name: String?
    var id: String? { name }

    static let system = AlarmSound(name: nil)
    static let oinkHouse = AlarmSound(name: "oink-house")

    /// On iOS 26.0 a sound of an app was reported to play only once, instead of until somebody comes.
    static var canBeChosen: Bool {
        if #available(iOS 26.1, *) { true } else { false }
    }

    static var all: [AlarmSound] {
        guard canBeChosen else { return [.system] }
        #if DEBUG
        // Whatever is tried out in the folder Trial.
        let others = (Bundle.main.urls(forResourcesWithExtension: "caf", subdirectory: nil) ?? [])
            .map { AlarmSound(name: $0.deletingPathExtension().lastPathComponent) }
            .filter { $0 != .oinkHouse && !$0.name!.hasPrefix("medal-") && !$0.name!.hasPrefix("set-") }.sorted { $0.name! < $1.name! }
        return [.system, .oinkHouse] + others
        #else
        return [.system, .oinkHouse]
        #endif
    }

    /// The one that was chosen, or the system's when this phone or this version does not have it.
    static func chosen(_ name: String?) -> AlarmSound {
        all.first { $0.name == name && (name == nil || $0.file != nil) } ?? .system
    }

    var file: URL? { name.flatMap { Bundle.main.url(forResource: $0, withExtension: "caf") } }

    var alert: AlertConfiguration.AlertSound { file.map { .named($0.lastPathComponent) } ?? .default }

    var title: Text {
        switch self {
        case .system: Text("System sound")
        case .oinkHouse: Text("Oink house")
        default: Text(verbatim: name!.replacing("-", with: " ").capitalized)
        }
    }
}
