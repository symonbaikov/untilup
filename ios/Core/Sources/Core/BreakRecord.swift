import Foundation

/// One break as stored.
public struct BreakRecord: Equatable, Identifiable, Sendable {
    public let id: UUID
    /// Started by hand on top of the schedule.
    public var isExtra: Bool
    public var status: BreakStatus
    public var scheduledAt: Date
    public var squatsTarget: Int
    public var pushupsTarget: Int
    public var squatsDone: Int
    public var pushupsDone: Int
    /// More than 0 for a walk, which has no reps.
    public var stepsTarget: Int
    /// As the phone counted them.
    public var stepsDone: Int
    /// The user said the walk was done, not the phone.
    public var walkByHand: Bool
    /// The user had just walked, and took that as the break.
    public var walkedBefore: Bool
    /// When the set began. For a walk, the first answer to its alarm.
    public var startedAt: Date?
    /// Of the reps done, those the user counted and not the camera.
    public var byHand: Int
    /// When the alarm returns: the time of the registered grace alarm.
    public var graceUntil: Date?

    public init(
        id: UUID, status: BreakStatus, scheduledAt: Date, squatsTarget: Int, pushupsTarget: Int,
        squatsDone: Int, pushupsDone: Int, graceUntil: Date?, isExtra: Bool = false, byHand: Int = 0,
        stepsTarget: Int = 0, stepsDone: Int = 0, walkByHand: Bool = false, walkedBefore: Bool = false, startedAt: Date? = nil
    ) {
        self.stepsTarget = stepsTarget
        self.stepsDone = stepsDone
        self.walkByHand = walkByHand
        self.walkedBefore = walkedBefore
        self.startedAt = startedAt
        self.byHand = byHand
        self.isExtra = isExtra
        self.id = id
        self.status = status
        self.scheduledAt = scheduledAt
        self.squatsTarget = squatsTarget
        self.pushupsTarget = pushupsTarget
        self.squatsDone = squatsDone
        self.pushupsDone = pushupsDone
        self.graceUntil = graceUntil
    }

    public func target(_ exercise: Exercise) -> Int { exercise == .squats ? squatsTarget : pushupsTarget }
    public func done(_ exercise: Exercise) -> Int { exercise == .squats ? squatsDone : pushupsDone }

    /// Nobody was called yet, so leaving costs nothing: the break goes back to its time.
    public func isEarly(at now: Date) -> Bool { isExtra || scheduledAt > now }

    /// Steps instead of a set. Then there are no `exercises`.
    public var isWalk: Bool { stepsTarget > 0 }

    /// When a break nobody came back to is lost. Steps after this do not count for it.
    public var lostAt: Date? { graceUntil?.addingTimeInterval(Grace.missedAfter) }

    /// The time in which steps count for this walk. nil before its alarm was answered.
    public func walkTime(until now: Date) -> DateInterval? {
        guard isWalk, let startedAt else { return nil }
        let end = min(now, lostAt ?? now)
        return end > startedAt ? DateInterval(start: startedAt, end: end) : nil
    }

    /// What the camera has to count.
    public var exercises: [Exercise] { Exercise.allCases.filter { target($0) > 0 } }
    /// The first exercise with reps to go.
    public var current: Exercise? { exercises.first { done($0) < target($0) } }
}
