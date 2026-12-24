/// The Monday to Sunday week around today. Days are numbered from 1970-01-01, a Thursday.
public struct Week: Equatable, Sendable {
    /// Every break of every work day done or passed. Time off is left out, but at least
    /// half of the work days have to be there.
    public struct Goal: Equatable, Sendable {
        public enum State: Sendable { case open, reached, missed }
        public var done = 0
        public var total = 0
        public var state = State.open

        public init(done: Int = 0, total: Int = 0, state: State = .open) {
            self.done = done
            self.total = total
            self.state = state
        }
    }

    /// Monday first.
    public let marks: [DayMark]
    public let goal: Goal

    /// `days` holds every day that has breaks. Today's tally includes the ones to come.
    /// `frozen`: a freeze was used for them. For the goal they are missed days like any other.
    public init(today: Int, workDays: WorkDays, days: [Int: DayTally], frozen: Set<Int> = []) {
        let numbers = Self.numbers(ofWeekWith: today)
        marks = numbers.map { number in
            if number > today { return workDays.contains(dayNumber: number) ? .upcoming : .rest }
            guard let day = days[number], day.slots > 0 else { return .rest }
            if day.counts { return .counted }
            if day.isOff { return .rest }
            if frozen.contains(number) { return .frozen }
            return number == today ? .today : .notCounted
        }

        let all = numbers.filter { workDays.contains(dayNumber: $0) || (days[$0]?.slots ?? 0) > 0 }
        let work = all.filter { number in days[number].map { !$0.isOff || $0.isPerfect } ?? true }
        let done = work.count { days[$0]?.isPerfect ?? false }
        // A day without breaks is a gap: the first week.
        let gap = work.contains { number in
            guard number <= today else { return false }
            guard let day = days[number], day.slots > 0 else { return true }
            return number == today ? day.lost > 0 : !day.isPerfect
        }
        goal = Goal(
            done: done, total: work.count,
            state: gap || work.isEmpty || work.count * 2 < all.count ? .missed
                : done == work.count ? .reached : .open)
    }

    /// Weeks in a row in which every day with breaks counts: the run that goes on, and the longest.
    /// Time off is left out. A week without any breaks neither adds nor ends it. This week adds once
    /// nothing is left to come.
    public static func run(today: Int, workDays: WorkDays, days: [Int: DayTally]) -> (current: Int, best: Int) {
        var run = 0, best = 0
        let weeks = Dictionary(grouping: days.filter { $0.value.slots > 0 && $0.key <= today && (!$0.value.isOff || $0.value.counts) }) { index(of: $0.key) }
        for (week, days) in weeks.sorted(by: { $0.key < $1.key }) {
            let open = days.filter { !$0.value.counts }
            if week == index(of: today) {
                if open.contains(where: { $0.key < today }) { return (0, best) }
                let ahead = numbers(ofWeekWith: today).contains { $0 > today && workDays.contains(dayNumber: $0) }
                if ahead || !open.isEmpty { break }
            }
            run = open.isEmpty ? run + 1 : 0
            best = max(best, run)
        }
        return (run, best)
    }

    static func monday(of day: Int) -> Int { index(of: day) * 7 - 3 }
    private static func index(of day: Int) -> Int { (day + 3) / 7 }
    private static func numbers(ofWeekWith day: Int) -> Range<Int> {
        let monday = monday(of: day)
        return monday..<monday + 7
    }
}

extension WorkDays {
    func contains(dayNumber: Int) -> Bool { mask & (1 << ((dayNumber + 3) % 7)) != 0 }

    /// The same days without one weekday (`Calendar` number). nil when none is left.
    public func without(calendarWeekday: Int) -> WorkDays? {
        WorkDays(mask: mask & ~(1 << ((calendarWeekday + 5) % 7)))
    }
}
