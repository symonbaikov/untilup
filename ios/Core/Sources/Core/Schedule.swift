import Foundation

/// When breaks happen. Minutes are wall-clock minutes of the day.
public struct Schedule: Equatable, Sendable {
    public static let intervals = [20, 30, 45, 60]

    public var workDays: WorkDays
    public var startMinute: Int
    public var endMinute: Int
    public var interval: Int
    public var mission: Mission
    public var enabled: Bool

    public init(
        workDays: WorkDays, startMinute: Int, endMinute: Int, interval: Int,
        mission: Mission = .squats, enabled: Bool = true
    ) {
        self.workDays = workDays
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.interval = interval
        self.mission = mission
        self.enabled = enabled
    }

    /// The mission and the switch may differ.
    public func hasSameTimes(as other: Schedule) -> Bool {
        workDays == other.workDays && startMinute == other.startMinute && endMinute == other.endMinute
            && interval == other.interval
    }

    /// Longer than one interval, so every work day has a break. No overnight hours.
    public var hasBreaks: Bool { endMinute - startMinute > interval }

    /// A fixed grid from the start, strictly before the end.
    public var slotMinutes: [Int] {
        hasBreaks ? Array(stride(from: startMinute + interval, to: endMinute, by: interval)) : []
    }

    public func isWorkDay(_ date: Date, calendar: Calendar) -> Bool {
        workDays.contains(calendarWeekday: calendar.component(.weekday, from: date))
    }

    /// The breaks of the day `date` falls on. A clock change can merge two of them.
    public func slots(on date: Date, calendar: Calendar) -> [Date] {
        guard isWorkDay(date, calendar: calendar) else { return [] }
        let day = calendar.startOfDay(for: date)
        let times = slotMinutes.compactMap {
            calendar.date(bySettingHour: $0 / 60, minute: $0 % 60, second: 0, of: day)
        }
        return times.enumerated().filter { $0.offset == 0 || $0.element > times[$0.offset - 1] }.map(\.element)
    }
}
