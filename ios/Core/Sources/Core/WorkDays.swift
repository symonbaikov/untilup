import Foundation

/// The `work_days` bit mask: bit 0 = Monday ... bit 6 = Sunday.
public struct WorkDays: Equatable, Sendable {
    public let mask: Int

    public init?(mask: Int) {
        guard (1...127).contains(mask) else { return nil }
        self.mask = mask
    }

    public static let everyDay = WorkDays(mask: 127)!

    /// What AlarmKit's weekly recurrence takes.
    public var weekdays: [Locale.Weekday] {
        let mondayFirst: [Locale.Weekday] = [
            .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday,
        ]
        return mondayFirst.enumerated().filter { mask & (1 << $0.offset) != 0 }.map(\.element)
    }

    /// `Calendar` numbers weekdays from Sunday = 1.
    public func contains(calendarWeekday: Int) -> Bool {
        mask & (1 << ((calendarWeekday + 5) % 7)) != 0
    }

    /// The next time a weekly alarm at `minute` is due.
    public func nextOccurrence(ofMinute minute: Int, after now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        for ahead in 0...7 {
            guard
                let day = calendar.date(byAdding: .day, value: ahead, to: today),
                contains(calendarWeekday: calendar.component(.weekday, from: day)),
                let due = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
                due > now
            else { continue }
            return due
        }
        return nil
    }

    /// The latest time a weekly alarm at `minute` was due, at or before `now`.
    /// A fired alarm only tells us its id, so this recovers which slot it was.
    public func lastOccurrence(ofMinute minute: Int, before now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        for back in 0...7 {
            guard
                let day = calendar.date(byAdding: .day, value: -back, to: today),
                contains(calendarWeekday: calendar.component(.weekday, from: day)),
                let due = calendar.date(
                    bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
                due <= now
            else { continue }
            return due
        }
        return nil
    }
}
