import AlarmKit
import Core
import Foundation
import GRDB
import Storage
import Testing
@testable import Breaks

/// Alarms that ring like the system's: by themselves, whether the app runs or not, until somebody stops them.
@MainActor
final class Ringer: AlarmBackend {
    enum When { case weekly(minute: Int, days: Set<Int>), once(Date) }
    var set: [UUID: When] = [:]
    var loud: Set<UUID> = []
    var authorization = AlarmManager.AuthorizationState.authorized
    var language: String? = spoken
    var sound: String?

    func authorize() async throws -> AlarmManager.AuthorizationState { authorization }
    func alarms() throws -> [(id: UUID, isRinging: Bool)] { set.keys.map { ($0, loud.contains($0)) } }
    func schedule(_ id: UUID, at schedule: Alarm.Schedule, _ ring: Ring, _ sound: AlarmSound) async throws {
        await Task.yield()
        switch schedule {
        case .fixed(let date): set[id] = .once(date)
        case .relative(let weekly):
            guard case .weekly(let days) = weekly.repeats else { break }
            set[id] = .weekly(minute: weekly.time.hour * 60 + weekly.time.minute, days: Set(days.map(Self.number)))
        @unknown default: break
        }
    }
    func cancel(_ id: UUID) { set[id] = nil; loud.remove(id) }
    func stop(_ id: UUID) {
        loud.remove(id)
        if case .once = set[id] { set[id] = nil }
    }

    /// When this one rings next. Sunday is 1, as in `Calendar`.
    func next(_ when: When, after now: Date) -> Date? {
        switch when {
        case .once(let date): return date > now ? date : nil
        case .weekly(let minute, let days):
            return (0...7).lazy.compactMap { ahead -> Date? in
                let calendar = Calendar.current
                guard let day = calendar.date(byAdding: .day, value: ahead, to: calendar.startOfDay(for: now)),
                    days.contains(calendar.component(.weekday, from: day)),
                    let date = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day)
                else { return nil }
                return date > now ? date : nil
            }.first
        }
    }

    /// Time goes on, and nobody asks the app. Returns what begins to ring.
    func pass(from: Date, to: Date) -> [UUID] {
        let new = set.filter { id, when in next(when, after: from).map { $0 <= to } ?? false }.map(\.key)
        loud.formUnion(new)
        return new
    }

    private static func number(_ day: Locale.Weekday) -> Int {
        [.sunday: 1, .monday: 2, .tuesday: 3, .wednesday: 4, .thursday: 5, .friday: 6, .saturday: 7][day]!
    }
}

@MainActor
struct NoMeetings: BusyTimes {
    let access = PermissionCard.Status.denied
    func ask() async {}
    func between(_ start: Date, and end: Date) -> [DateInterval] { [] }
}

@MainActor
struct NoSteps: StepCounter {
    let access = PermissionCard.Status.denied
    func ask() async {}
    func steps(in time: DateInterval, within seconds: Double) async -> Int? { nil }
    func updates(since start: Date) -> AsyncStream<Int> { AsyncStream { $0.finish() } }
}

