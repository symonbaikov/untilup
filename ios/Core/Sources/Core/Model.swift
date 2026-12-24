public enum Mission: String, CaseIterable, Sendable {
    case squats, pushups, both, walk

    public var squatsTarget: Int {
        switch self {
        case .squats, .both: 10
        case .pushups, .walk: 0
        }
    }

    public var pushupsTarget: Int {
        switch self {
        case .pushups, .both: 10
        case .squats, .walk: 0
        }
    }

    /// About a minute of walking.
    public var stepsTarget: Int {
        switch self {
        case .walk: 100
        case .squats, .pushups, .both: 0
        }
    }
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

public enum DayMark: Sendable { case counted, notCounted, frozen, today, upcoming, rest }

public enum Grace {
    /// The alarm returns this long after the last contact or counted rep.
    public static let seconds: Double = 90
    /// Reps move the alarm only once it is this much closer, to spare the alarm API.
    public static let step: Double = 20
    /// A break left alone this long after its alarm is missed.
    public static let missedAfter: Double = 300
}
