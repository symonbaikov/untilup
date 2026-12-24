/// The slots of one day and how they ended. A day without slots is not a work day.
public struct DayTally: Equatable, Sendable {
    public var slots: Int
    public var completed: Int
    public var busySkips: Int
    /// Skipped or missed.
    public var lost: Int
    /// The breaks that were left when the schedule changed that day.
    public var rest: Rest?
    /// The day ended in time off, or had no breaks because of it.
    public var isOff: Bool

    public struct Rest: Equatable, Sendable {
        public var slots: Int
        /// Done or passed.
        public var answered: Int

        public init(slots: Int, answered: Int) {
            self.slots = slots
            self.answered = answered
        }
    }

    public init(
        slots: Int, completed: Int, busySkips: Int, lost: Int = 0, rest: Rest? = nil, isOff: Bool = false
    ) {
        self.lost = lost
        self.rest = rest
        self.isOff = isOff
        self.slots = slots
        self.completed = completed
        self.busySkips = busySkips
    }

    /// At least half of the breaks done or passed, or all that were left after a change.
    /// At least one really done.
    public var counts: Bool {
        guard completed > 0 else { return false }
        if let rest, rest.slots > 0, rest.answered == rest.slots { return true }
        return (completed + busySkips) * 2 >= slots
    }

    /// Every break done or passed, and at least one really done.
    public var isPerfect: Bool { completed > 0 && completed + busySkips == slots }
}

/// Work days in a row that count. Days off and time off neither add nor break. A missed work day uses
/// a freeze, when there is one, and leaves the streak as it was.
public struct DayStreak: Equatable, Sendable {
    /// What a freeze takes. A day that counts gives one bolt, one with every break done or passed two.
    public static let boltsAFreeze = 10
    public static let mostFreezes = 2
    /// Everybody begins with it.
    public static let firstFreezes = 1

    public var current = 0
    public var best = 0
    /// In stock.
    public var freezes = firstFreezes
    /// Towards the next freeze. None are added while the stock is full.
    public var bolts = 0
    /// Every day a freeze was used for.
    public var frozen: [Int] = []
    /// Those the streak of today has behind it.
    public var frozenNow: [Int] = []

    public var isFull: Bool { freezes == Self.mostFreezes }
    /// All bolts there are, those already made into freezes too. Only good to see whether today added some.
    public var worth: Int { freezes * Self.boltsAFreeze + bolts }

    public init(
        current: Int = 0, best: Int = 0, freezes: Int = firstFreezes, bolts: Int = 0, frozen: [Int] = [],
        frozenNow: [Int] = []
    ) {
        self.current = current
        self.best = best
        self.freezes = freezes
        self.bolts = bolts
        self.frozen = frozen
        self.frozenNow = frozenNow
    }

    /// Days are numbered from 1970-01-01. Today adds as soon as it counts, but cannot break the
    /// streak before it ends. `start` is the first day with freezes: before it one missed work day
    /// in each calendar month was let pass. nil: there were freezes from the first day.
    public init(days: [Int: DayTally], today: Int, freezesFrom start: Int? = nil) {
        var spared: Month?
        for (number, day) in days.sorted(by: { $0.key < $1.key }) where day.slots > 0 && number <= today {
            let freezesExist = start.map { number >= $0 } ?? true
            if day.counts {
                current += 1
                if freezesExist { gather(day.isPerfect ? 2 : 1) }
            } else if !day.isOff, number < today, current > 0 {
                let month = Month(containing: number)
                if freezesExist, freezes > 0 {
                    freezes -= 1
                    frozen.append(number)
                    frozenNow.append(number)
                } else if !freezesExist, spared != month {
                    spared = month
                } else {
                    current = 0
                    frozenNow = []
                }
            }
            best = max(best, current)
        }
    }

    private mutating func gather(_ more: Int) {
        guard !isFull else { return }
        bolts += more
        if bolts >= Self.boltsAFreeze {
            bolts -= Self.boltsAFreeze
            freezes += 1
        }
    }
}
