/// What the user chose for the breaks. Raw values are the ones stored in `schedule.mission`.
public enum Mission: String, CaseIterable, Sendable {
    case squats, pushups, both, walk
    /// Another one each time, of those in `Schedule.turns`.
    case turns

    public func moves(turns: Set<Move>) -> Set<Move> {
        switch self {
        case .squats: [.squats]
        case .pushups: [.pushups]
        case .both: [.squats, .pushups]
        case .walk: [.walk]
        case .turns: turns
        }
    }
}

/// What a break can be made of. Raw values are the bits of `schedule.turns`.
public enum Move: Int, CaseIterable, Sendable {
    case squats = 1, pushups = 2, walk = 4
}

/// What one break asks for: reps or steps, never both.
public struct BreakPlan: Hashable, Sendable {
    /// About a minute of walking.
    public static let walk = BreakPlan(steps: 100)

    public let squats: Int
    public let pushups: Int
    public let steps: Int

    public init(squats: Int = 0, pushups: Int = 0, steps: Int = 0) {
        self.squats = squats
        self.pushups = pushups
        self.steps = steps
    }

    public var isWalk: Bool { steps > 0 }
}

/// Raw values are the ones stored in `breaks.status`.
public enum BreakStatus: String, CaseIterable, Sendable {
    case scheduled, ringing, mission, completed
    case busySkip = "busy_skip"
    case skipped, missed

    public var isOver: Bool {
        switch self {
        case .scheduled, .ringing, .mission: false
        case .completed, .busySkip, .skipped, .missed: true
        }
    }
}

public enum MeetingPass {
    /// Breaks a day that can be passed without a set.
    public static let perDay = 2
}

/// Who has just walked can take that as the break.
public enum WalkBefore {
    /// Steps count from this long ago, and never from before the last break that was done.
    public static let seconds: Double = 600
    public static let steps = BreakPlan.walk.steps
}

public enum DayMark: Sendable { case counted, notCounted, frozen, today, upcoming, rest }

public enum Grace {
    /// The alarm returns this long after the last contact or counted rep.
    public static let seconds: Double = 90
    /// Reps move the alarm only once it is this much closer, to spare the alarm API.
    public static let step: Double = 20
    /// Left alone this long after its alarm came back, a break falls silent. It waits on.
    public static let missedAfter: Double = 300
}
