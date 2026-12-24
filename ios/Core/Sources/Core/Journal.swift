/// What was done on each day, to look back on. Days are numbered from 1970-01-01.
public struct Journal: Equatable, Sendable {
    /// How much of a day was done. Nothing done looks like a day off: no one is reminded of gaps.
    public enum Level: Comparable, Sendable { case none, started, counted, full }

    public struct Day: Equatable, Sendable {
        /// The breaks of the schedule.
        public var tally: DayTally
        /// Everything done, extra breaks included.
        public var breaks: Int
        /// As on Today: also those counted by hand.
        public var squats: Int
        public var pushups: Int
        public var steps: Int
        /// Only what the camera counted, as in all other totals.
        public var seenSquats: Int
        public var seenPushups: Int

        public init(
            tally: DayTally = DayTally(slots: 0, completed: 0, busySkips: 0), breaks: Int = 0, squats: Int = 0,
            pushups: Int = 0, steps: Int = 0, seenSquats: Int? = nil, seenPushups: Int? = nil
        ) {
            self.tally = tally
            self.breaks = breaks
            self.squats = squats
            self.pushups = pushups
            self.steps = steps
            self.seenSquats = seenSquats ?? squats
            self.seenPushups = seenPushups ?? pushups
        }

        public var extra: Int { max(0, breaks - tally.completed) }

        public var level: Level {
            if tally.isPerfect { return .full }
            if tally.counts { return .counted }
            return breaks > 0 ? .started : .none
        }
    }

    /// Some days together.
    public struct Sum: Equatable, Sendable {
        public var breaks = 0
        public var squats = 0
        public var pushups = 0
        public var steps = 0
        /// Days that count.
        public var days = 0
        /// The first of those with the most breaks.
        public var best: (day: Int, breaks: Int)?

        public var reps: Int { squats + pushups }

        public static func == (a: Sum, b: Sum) -> Bool {
            a.breaks == b.breaks && a.squats == b.squats && a.pushups == b.pushups && a.steps == b.steps
                && a.days == b.days && a.best?.day == b.best?.day && a.best?.breaks == b.best?.breaks
        }
    }

    public enum Period: CaseIterable, Sendable { case week, month }

    public let days: [Int: Day]
    public let today: Int

    /// `days` holds every day with breaks or time off. Today's tally includes the ones to come.
    public init(days: [Int: Day], today: Int) {
        self.days = days
        self.today = today
    }

    public subscript(day: Int) -> Day { days[day] ?? Day() }

    public func sum(_ range: Range<Int>) -> Sum {
        var sum = Sum()
        for number in range {
            guard let day = days[number] else { continue }
            sum.breaks += day.breaks
            sum.squats += day.seenSquats
            sum.pushups += day.seenPushups
            sum.steps += day.steps
            if day.level >= .counted { sum.days += 1 }
            if day.breaks > sum.best?.breaks ?? 0 { sum.best = (number, day.breaks) }
        }
        return sum
    }

    // MARK: Periods

    /// The first day that had breaks.
    private var first: Int { days.filter { $0.value.tally.slots > 0 || $0.value.breaks > 0 }.keys.min() ?? today }

    /// From the first month with breaks to this one.
    public var months: [Month] {
        (Month(containing: min(first, today)).index...Month(containing: today).index).map(Month.init(index:))
    }

    public var week: Range<Int> {
        let monday = Week.monday(of: today)
        return monday..<monday + 7
    }

    /// The whole week before this one. nil when nothing was done in it.
    public var lastWeek: (days: Range<Int>, sum: Sum)? {
        let days = week.lowerBound - 7..<week.lowerBound, sum = sum(days)
        return sum.breaks > 0 ? (days, sum) : nil
    }

    /// How many breaks more than in as many days of the week or month before. nil when it is not more,
    /// and when it would not be fair: time off in either, or a time before the app.
    public func more(in period: Period) -> Int? {
        let now: Range<Int>, before: Range<Int>
        switch period {
        case .week:
            now = week.lowerBound..<today + 1
            before = now.lowerBound - 7..<now.upperBound - 7
        case .month:
            let month = Month(containing: today)
            now = month.days.lowerBound..<today + 1
            let last = Month(index: month.index - 1).days
            before = (last.lowerBound..<last.lowerBound + now.count).clamped(to: last)
        }
        guard first <= before.lowerBound, !(before.lowerBound..<now.upperBound).contains(where: { self[$0].tally.isOff })
        else { return nil }
        let was = sum(before).breaks, more = sum(now).breaks - was
        return was > 0 && more > 0 ? more : nil
    }

    // MARK: The year

    public struct Year: Equatable, Sendable {
        public let number: Int
        public let sum: Sum
        /// The first day with breaks, when the year began without them.
        public let since: Int?
        /// The month with the most days that count.
        public let bestMonth: Month
        public let bestMonthDays: Int
    }

    /// Fewer days say little about a year.
    public static let daysForAYear = 10

    /// From the middle of December to the end of January, once there is something to look back on.
    public var yearInReview: Year? {
        let month = Month(containing: today)
        if month.number == 1 { return year(month.year - 1) }
        return month.number == 12 && today >= month.days.lowerBound + 14 ? year(month.year) : nil
    }

    public func year(_ number: Int, atLeast enough: Int = daysForAYear) -> Year? {
        let months = (1...12).map { Month(year: number, number: $0) }
        let days = months[0].days.lowerBound..<months[11].days.upperBound, sum = sum(days)
        guard sum.breaks > 0, sum.days >= enough else { return nil }
        var best = (month: months[0], days: -1)
        for month in months {
            let counted = self.sum(month.days).days
            if counted > best.days { best = (month, counted) }
        }
        return Year(
            number: number, sum: sum, since: first >= months[1].days.lowerBound ? first : nil, bestMonth: best.month,
            bestMonthDays: best.days)
    }
}

extension Month {
    /// Monday to Sunday. The first and the last one end with the month.
    public var weeks: [Range<Int>] {
        stride(from: Week.monday(of: days.lowerBound), to: days.upperBound, by: 7).map { ($0..<$0 + 7).clamped(to: days) }
    }
    /// Empty places before the first day in a week that begins on Monday.
    public var gap: Int { days.lowerBound - Week.monday(of: days.lowerBound) }
}

extension DayTally {
    /// Breaks still to do until the day counts. nil when it does, or no longer can.
    public var left: Int? {
        guard !counts, slots > 0 else { return nil }
        let atLeastOne = completed == 0 ? 1 : 0
        var left = max(atLeastOne, (slots + 1) / 2 - completed - busySkips)
        if let rest, rest.slots > 0 { left = min(left, max(atLeastOne, rest.slots - rest.answered)) }
        return left <= slots - completed - busySkips - lost ? left : nil
    }
}

extension Award.Climb {
    public static let metresAStorey = 3
    public static func metres(of squats: Int) -> Int { squats * centimetresASquat / 100 }
    public static func storeys(of squats: Int) -> Int { metres(of: squats) / metresAStorey }
    /// The highest one these squats go beyond.
    public static func passed(by squats: Int) -> Award.Climb? { allCases.last { $0.squats <= squats } }
}
