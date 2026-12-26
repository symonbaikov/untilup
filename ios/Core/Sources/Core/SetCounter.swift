import Foundation

/// Counts a set of one exercise or two. With two nobody has to say which comes first: standing, the hips
/// are far below the shoulders; in the push-up position they are about as high.
public struct SetCounter: Sendable {
    private enum Engine: Sendable {
        case one(RepCounter)
        case both(BothCounter)
    }

    public let exercises: [Exercise]
    private var engine: Engine

    public init(_ exercises: [Exercise]) {
        self.exercises = exercises
        engine = exercises.count == 1 ? .one(RepCounter(exercises[0])) : .both(BothCounter())
    }

    public func reps(_ exercise: Exercise) -> Int {
        switch engine {
        case .one(let c): c.exercise == exercise ? c.reps : 0
        case .both(let c): exercise == .squats ? c.squats.reps - c.notSquats : c.pushups.reps - c.notPushups
        }
    }

    /// What the person is doing, as far as it can be seen.
    public var doing: Exercise? {
        switch engine {
        case .one(let c): c.exercise
        case .both(let c): c.doing
        }
    }

    /// The push-up that is under way: how low, 0 at the top and 1 low enough to count, and since when it goes up again.
    /// nil while something else is done, or nobody can say.
    public var pushup: (isDown: Bool, depth: Double, risingSince: Double?)? {
        switch engine {
        case .one(let c): c.exercise == .pushups ? (c.isDown, c.depth, c.risingSince) : nil
        case .both(let c): c.doing == .pushups ? (c.pushups.isDown, c.pushups.depth, c.pushups.risingSince) : nil
        }
    }

    public var guidance: Guidance {
        switch engine {
        case .one(let c): c.guidance
        case .both(let c): c.steady.guidance
        }
    }

    /// `left`: the exercises with reps to go. The advice is about those.
    public mutating func add(_ frame: PoseFrame, left: [Exercise]) {
        switch engine {
        case .one(var c):
            c.add(frame)
            engine = .one(c)
        case .both(var c):
            c.add(frame, left: left)
            engine = .both(c)
        }
    }
}

struct BothCounter: Sendable {
    struct Tuning: Sendable {
        var minConfidence = 0.3
        /// Hips this far below the shoulders, in shoulder widths: standing. About 1.4 in a person who
        /// stands, and at most 0.75 in the push-up position, from any place the phone may have.
        var standing = 0.95
        var lying = 0.85
        /// For this long. At the bottom of a squat someone who leans far forward looks the same.
        var lyingTime = 1.5
        /// Without the hips for longer than this, nobody knows.
        var hipsLost = 1.0
        /// Hands that come down this much of the way with the shoulders do not stand on the floor.
        var handsAlong = 0.6
        /// Shoulders only, and nothing counted: a squat too near to the phone looks like that.
        var legsMissing = 6.0
    }

    let tuning = Tuning()
    private(set) var squats = SquatCounter()
    private(set) var pushups = PushupCounter()
    /// Reps of the engines that were something else.
    private(set) var notSquats = 0
    private(set) var notPushups = 0
    private(set) var doing: Exercise?
    private(set) var steady = SteadyGuidance(.showShoulders)

    private var hipsSeen: Double?
    /// Since when the hips are as high as the shoulders, and the frames from then: the first push-up may be in them.
    private var low: [PoseFrame] = []
    private var unclearSince: Double?

    mutating func add(_ frame: PoseFrame, left: [Exercise]) {
        let hips = hipsBelowShoulders(frame)
        decide(frame, hips)

        if doing != .pushups {
            let before = squats.reps
            squats.add(frame)
            // A push-up with the feet in view moves the hips as a squat does.
            if squats.reps > before {
                if let hips, hips < tuning.lying { notSquats += squats.reps - before } else { unclearSince = nil }
            }
        }
        if doing != .squats { addPushup(frame) }
        steady.add(advice(frame, left), at: frame.time)
    }

    private mutating func decide(_ frame: PoseFrame, _ hips: Double?) {
        guard let hips else {
            if let hipsSeen, frame.time - hipsSeen > tuning.hipsLost {
                if doing == .squats { doing = nil }
                low = []
            }
            return
        }
        hipsSeen = frame.time
        if hips > tuning.standing {
            if doing != .squats { pushups.restart() }
            doing = .squats
            low = []
        } else if hips < tuning.lying, doing != .pushups {
            low.append(frame)
            guard frame.time - low[0].time >= tuning.lyingTime else { return }
            // While nothing was known the push-ups were counted already.
            if doing == .squats { low.dropLast().forEach { addPushup($0) } }
            doing = .pushups
            squats.restart()
            low = []
        } else if hips >= tuning.lying {
            low = []
        }
    }

    private mutating func addPushup(_ frame: PoseFrame) {
        let before = pushups.reps
        pushups.add(frame)
        guard pushups.reps > before else { return }
        // Only when the hips do not tell: a wrist seen in the wrong place must not cost a push-up.
        if doing == nil, let along = pushups.handsCameAlong, along > tuning.handsAlong {
            notPushups += pushups.reps - before
        } else {
            unclearSince = nil
        }
    }

    private mutating func advice(_ frame: PoseFrame, _ left: [Exercise]) -> Guidance {
        if left == [.pushups], doing == .squats { return .getDown }
        if left == [.squats], doing == .pushups { return .showLegs }
        let next: Guidance
        if doing == .squats || left == [.squats] {
            next = squats.guidance
        } else if doing == .pushups || pushups.guidance != .good || !left.contains(.squats) {
            next = pushups.guidance
        } else {
            unclearSince = unclearSince ?? frame.time
            return frame.time - unclearSince! > tuning.legsMissing ? .showLegs : .good
        }
        unclearSince = nil
        return Placement.isFromTheSide(frame) ? .faceCamera : next
    }

    /// In shoulder widths. nil when the hips or the shoulders are not seen.
    private func hipsBelowShoulders(_ frame: PoseFrame) -> Double? {
        func joint(_ name: JointName) -> Joint? {
            frame[name].flatMap { $0.confidence >= tuning.minConfidence ? $0 : nil }
        }
        let left = joint(.leftShoulder), right = joint(.rightShoulder)
        var sizes: [Double] = [], drops: [Double] = []
        if let left, let right { sizes.append(hypot(left.x - right.x, left.y - right.y)) }
        for (shoulder, hip) in [(left, joint(.leftHip)), (right, joint(.rightHip))] {
            guard let shoulder, let hip else { continue }
            // From the side the shoulders are one on top of the other, and the torso has to judge.
            sizes.append(hypot(shoulder.x - hip.x, shoulder.y - hip.y) / 1.4)
            drops.append(hip.y - shoulder.y)
        }
        guard let size = sizes.max(), size > 0.02, !drops.isEmpty else { return nil }
        return drops.reduce(0, +) / Double(drops.count) / size
    }
}
