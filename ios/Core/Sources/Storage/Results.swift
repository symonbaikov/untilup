import Core
import Foundation

public struct SlotAlarm: Equatable, Sendable {
    public let id: UUID
    public let minute: Int
    public let workDays: WorkDays
}

/// What AlarmKit has to do so that it matches the schedule.
public struct SlotChanges: Equatable, Sendable {
    public let add: [SlotAlarm]
    public let cancel: [UUID]
    /// One-shot alarms for the breaks that wait for the end of a hold.
    public var due: [GraceChange] = []
    /// Alarms the system no longer had. A changed schedule or a break taken early is no loss.
    public var lost = 0
}

/// A one-shot alarm to register, and the alarms it replaces. Mostly the grace alarm.
public struct GraceChange: Equatable, Sendable {
    public let id: UUID
    public let at: Date
    public let stale: [UUID]
    /// An ordinary break at another time, not one that waited for a hold to end.
    public var isMoved = false
}

public enum ContactResult: Equatable, Sendable {
    case ringing(breakID: UUID, grace: GraceChange)
    /// Second report of the same alarm. Nothing to register.
    case alreadyHandled(breakID: UUID)
    /// The break waits, and nothing rings for it: work is over, or the user is in a meeting.
    case quiet(breakID: UUID, cancel: [UUID])
    /// The test alarm. No break.
    case test
    /// Not ours any more, or its break is over.
    case ignored
}

/// Reasons to believe that the next break will ring.
public struct AlarmProof: Equatable, Sendable {
    /// The next alarm the system really has, the test left out.
    public var next: Date?
    /// The last alarm the user answered. One that rang unanswered leaves no trace.
    public var lastAnswer: Date?
    public var lastWasTest = false
    /// When the test alarm rings, or should have. nil once it is answered.
    public var test: Date?

    public init() {}
}

public enum RepResult: Equatable, Sendable {
    /// Saved. The grace alarm moves only now and then.
    case saved(GraceChange?)
    /// Every target reached.
    case completed(cancel: [UUID])
    /// The break is already over.
    case ignored
}

public struct DaySummary: Equatable, Sendable {
    /// Every break of the day, also the ones still to come.
    public var slots = 0
    public var completed = 0
    /// Of completed breaks only, the extra ones and reps counted by hand included.
    public var squats = 0
    public var pushups = 0
    /// Of completed walks only.
    public var steps = 0
    public var streak = DayStreak()
    /// Since when a break waits. Until it is answered there is no next one.
    public var waiting: Date?
    /// When something rings, later today. Without the breaks started early or held. Empty while one waits.
    public var upcoming: [Date] = []
    public var hold: Hold?
    /// The day counts and no break is left. A new schedule starts tomorrow then.
    public var isFinished = false
    /// The schedule has breaks later today, but they begin tomorrow.
    public var startsTomorrow = false
    /// Every break of the day done or passed.
    public var isPerfect = false
    /// What the next break asks for, also an extra one. nil without a schedule.
    public var next: BreakPlan?

    public var reps: Int { squats + pushups }

    public init(
        slots: Int = 0, completed: Int = 0, squats: Int = 0, pushups: Int = 0, steps: Int = 0,
        streak: DayStreak = DayStreak(), waiting: Date? = nil, upcoming: [Date] = [], hold: Hold? = nil, isFinished: Bool = false,
        startsTomorrow: Bool = false, isPerfect: Bool = false, next: BreakPlan? = nil
    ) {
        self.slots = slots
        self.completed = completed
        self.squats = squats
        self.pushups = pushups
        self.steps = steps
        self.streak = streak
        self.waiting = waiting
        self.upcoming = upcoming
        self.hold = hold
        self.isFinished = isFinished
        self.startsTomorrow = startsTomorrow
        self.isPerfect = isPerfect
        self.next = next
    }
}

/// Nothing rings until then.
public struct Hold: Equatable, Sendable {
    public let until: Date
    /// A break was held, or will be, and is due at the end.
    public let hasBreak: Bool
    public let isFromCalendar: Bool
    /// What was held does not come back: work is over by then.
    public let outlastsWork: Bool

    public init(until: Date, hasBreak: Bool, isFromCalendar: Bool, outlastsWork: Bool = false) {
        self.outlastsWork = outlastsWork
        self.until = until
        self.hasBreak = hasBreak
        self.isFromCalendar = isFromCalendar
    }
}

/// Everything beyond today. Counts completed breaks, the extra ones included, and only reps
/// the camera counted.
public struct Totals: Equatable, Sendable {
    public var reps = 0
    /// Reps since the last skipped or missed break.
    public var repStreak = 0
    public var bestRepStreak = 0
    /// Of completed walks. Steps are no reps.
    public var steps = 0
    /// nil before the first schedule.
    public var week: Week?
    /// The newest first.
    public var awards: [GivenAward] = []
    /// The next medal of each kind, the nearest first.
    public var goals: [History.Goal] = []
    /// nil before the first schedule.
    public var journal: Journal?

    public init() {}
}

public struct GivenAward: Hashable, Sendable {
    public let award: Award
    public let at: Date
    /// What a record stands for, in breaks or reps. nil for the others.
    public let value: Int?

    public init(award: Award, at: Date, value: Int? = nil) {
        self.award = award
        self.at = at
        self.value = value
    }
}
