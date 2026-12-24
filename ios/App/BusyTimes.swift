import EventKit
import Foundation

/// When the calendar says the user is busy, or a stand-in for the tests.
@MainActor
protocol BusyTimes {
    var access: PermissionCard.Status { get }
    func ask() async
    func between(_ start: Date, and end: Date) -> [DateInterval]
}

/// The only code that reads the calendar. Times leave it, titles do not.
@MainActor
final class CalendarBusyTimes: BusyTimes {
    /// Longer ones are rarely meetings, and would silence a whole day.
    private static let longest = Double(4 * 3600)

    private let events = EKEventStore()

    var access: PermissionCard.Status {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .needed
        default: .denied
        }
    }

    func ask() async {
        do { _ = try await events.requestFullAccessToEvents() } catch { EventLog.add("calendar: \(error)") }
    }

    func between(_ start: Date, and end: Date) -> [DateInterval] {
        guard access == .granted else { return [] }
        return events.events(matching: events.predicateForEvents(withStart: start, end: end, calendars: nil))
            .filter(Self.isBusy).map { DateInterval(start: $0.startDate, end: $0.endDate) }
    }

    private static func isBusy(_ event: EKEvent) -> Bool {
        guard !event.isAllDay, event.status != .canceled, event.availability != .free,
            let start = event.startDate, let end = event.endDate, end > start,
            end.timeIntervalSince(start) <= longest
        else { return false }
        return event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } != true
    }
}
