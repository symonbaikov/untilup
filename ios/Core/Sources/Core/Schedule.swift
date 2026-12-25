import Foundation

/// When breaks happen. Minutes are wall-clock minutes of the day.
public struct Schedule: Equatable, Sendable {
    public static let intervals = [20, 30, 45, 60]
    public static let repChoices = [5, 10, 15, 20]

    public var workDays: WorkDays
    public var startMinute: Int
    public var endMinute: Int
    public var interval: Int
    public var mission: Mission
    /// In one break.
    public var squatReps: Int
    public var pushupReps: Int
    /// What takes turns when the mission is `turns`. Kept while it is another one.
    public var turns: Set<Move>
    public var enabled: Bool

    public init(
        workDays: WorkDays, startMinute: Int, endMinute: Int, interval: Int,
        mission: Mission = .squats, squatReps: Int = 10, pushupReps: Int = 10,
        turns: Set<Move> = Set(Move.allCases), enabled: Bool = true
    ) {
        self.workDays = workDays
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.interval = interval
        self.mission = mission
        self.squatReps = squatReps
        self.pushupReps = pushupReps
        self.turns = turns
        self.enabled = enabled
    }

    /// Everything a break may ask for.
    public var moves: Set<Move> { mission.moves(turns: turns) }

    /// One alone cannot take turns.
    public var hasEnoughMoves: Bool { mission != .turns || turns.count > 1 }

    /// The breaks that can come. More than one only when they take turns.
    public var plans: [BreakPlan] {
        guard mission != .both else { return [BreakPlan(squats: squatReps, pushups: pushupReps)] }
        return Move.allCases.filter(moves.contains).map(plan)
    }

    /// The one whose turn it is: not had for the longest time. So none comes twice in a row, and none is
    /// forgotten. `last` says when there was a break of only this.
    public func nextPlan(last: (Move) throws -> Date?) rethrows -> BreakPlan {
        guard mission == .turns else { return plans[0] }
        var next = (move: Move.squats, at: Date.distantFuture)
        for move in Move.allCases where turns.contains(move) {
            let at = try last(move) ?? .distantPast
            if at < next.at { next = (move, at) }
        }
        return plan(next.move)
    }

    private func plan(_ move: Move) -> BreakPlan {
        switch move {
        case .squats: BreakPlan(squats: squatReps)
        case .pushups: BreakPlan(pushups: pushupReps)
        case .walk: .walk
        }
    }

    /// What a break asks for and the switch may differ.
    public func hasSameTimes(as other: Schedule) -> Bool {
        workDays == other.workDays && startMinute == other.startMinute && endMinute == other.endMinute
            && interval == other.interval
    }

    /// No overnight hours.
    public var hasBreaks: Bool { endMinute > startMinute }

    /// A fixed grid, strictly before the end. It rings at the time that was set as the start, and not an interval later.
    public var slotMinutes: [Int] {
        hasBreaks ? Array(stride(from: startMinute, to: endMinute, by: interval)) : []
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
