import Foundation

public enum Exercise: String, CaseIterable, Sendable { case squats, pushups }

/// What the user should change so that reps can be counted.
public enum Guidance: Sendable {
    case good, showShoulders, showLegs, standStill, getDown, moveBack, faceCamera
}

/// Counts from the joints of a body. The thresholds were tried on a real phone.
public struct RepCounter: Sendable {
    private enum Engine: Sendable {
        case squats(SquatCounter)
        case pushups(PushupCounter)
    }

    public let exercise: Exercise
    private var engine: Engine

    public init(_ exercise: Exercise) {
        self.exercise = exercise
        engine = exercise == .squats ? .squats(SquatCounter()) : .pushups(PushupCounter())
        steady = SteadyGuidance(exercise == .squats ? .showLegs : .showShoulders)
    }

    public var reps: Int {
        switch engine {
        case .squats(let c): c.reps
        case .pushups(let c): c.reps
        }
    }

    public var isDown: Bool {
        switch engine {
        case .squats(let c): c.phase == .down
        case .pushups(let c): c.isDown
        }
    }

    /// 0 = start position, 1 = low enough to count.
    public var depth: Double {
        switch engine {
        case .squats(let c): max(0, c.depth / c.tuning.down)
        case .pushups(let c): c.depth
        }
    }

    /// When the way up of this rep began. Push-ups only.
    public var risingSince: Double? {
        if case .pushups(let c) = engine { c.risingSince } else { nil }
    }

    /// Steady enough to read and to speak: a problem has to last before it shows,
    /// so one bad frame or the bottom of a rep does not flash a message.
    public var guidance: Guidance { steady.guidance }
    private var steady: SteadyGuidance

    private var engineGuidance: Guidance {
        switch engine {
        case .squats(let c): c.guidance
        case .pushups(let c): c.guidance
        }
    }

    public mutating func add(_ frame: PoseFrame) {
        switch engine {
        case .squats(var c):
            c.add(frame)
            engine = .squats(c)
        case .pushups(var c):
            c.add(frame)
            engine = .pushups(c)
        }
        updateGuidance(frame)
    }

    private mutating func updateGuidance(_ frame: PoseFrame) {
        var next = engineGuidance
        // From the side a leg is hidden too, and stepping back would not help.
        // Someone still getting into position is not told off for standing sideways.
        if next != .getDown, Placement.isFromTheSide(frame) { next = .faceCamera }
        steady.add(next, at: frame.time)
    }
}

/// A problem has to last before it shows.
struct SteadyGuidance: Sendable {
    private(set) var guidance: Guidance
    private var pending: (guidance: Guidance, since: Double)?
    private static let problemDelay = 0.8
    private static let goodDelay = 0.3

    init(_ first: Guidance) { guidance = first }

    mutating func add(_ next: Guidance, at time: Double) {
        guard next != guidance else {
            pending = nil
            return
        }
        if pending?.guidance != next { pending = (next, time) }
        let delay = next == .good ? Self.goodDelay : Self.problemDelay
        if time - pending!.since >= delay {
            guidance = next
            pending = nil
        }
    }
}

struct SquatCounter: Sendable {
    enum Phase: Sendable { case calibrating, up, down }

    struct Tuning: Sendable {
        /// Hip drop as a share of the leg length.
        var down = 0.30
        var up = 0.12
        var minConfidence = 0.3
        var calibrationFrames = 15
        /// How much the hips may move, as a share of the leg, and still be "still".
        var stillness = 0.04
        /// Tracking lost for longer than this drops a half-finished rep.
        var lostTimeout = 1.0
    }

    private struct Measure {
        var hip: Double
        var leg: Double
    }

    let tuning = Tuning()
    private(set) var reps = 0
    private(set) var phase = Phase.calibrating
    private(set) var isTracking = false
    private(set) var depth = 0.0

    var guidance: Guidance { !isTracking ? .showLegs : phase == .calibrating ? .standStill : .good }

    private var calibration: [Measure] = []
    private var baseline: Measure?
    private var lastSeen: Double?

    mutating func add(_ frame: PoseFrame) {
        guard let now = measure(frame) else {
            isTracking = false
            return
        }
        isTracking = true
        if let lastSeen, frame.time - lastSeen > tuning.lostTimeout { restart() }
        lastSeen = frame.time

        guard let base = baseline else {
            calibrate(now)
            return
        }

        // Smooth a little: single-frame joint jumps are common.
        depth += 0.5 * ((now.hip - base.hip) / base.leg - depth)

        switch phase {
        case .calibrating:
            break
        case .up:
            // Clearly above the start position: calibrated while crouching.
            if depth < -tuning.up {
                restart()
            } else if depth > tuning.down {
                phase = .down
            }
        case .down:
            if depth < tuning.up {
                phase = .up
                reps += 1
            }
        }
    }

    /// Drops a half-finished rep, not the ones counted.
    mutating func restart() {
        phase = .calibrating
        baseline = nil
        calibration = []
        depth = 0
    }

    private mutating func calibrate(_ now: Measure) {
        calibration.append(now)
        if calibration.count > tuning.calibrationFrames { calibration.removeFirst() }
        guard calibration.count == tuning.calibrationFrames else { return }
        let n = Double(calibration.count)
        let hips = calibration.map(\.hip)
        let leg = calibration.map(\.leg).reduce(0, +) / n
        guard hips.max()! - hips.min()! < tuning.stillness * leg else { return }
        baseline = Measure(hip: hips.reduce(0, +) / n, leg: leg)
        phase = .up
    }

    private func measure(_ frame: PoseFrame) -> Measure? {
        func joint(_ name: JointName) -> Joint? {
            frame[name].flatMap { $0.confidence >= tuning.minConfidence ? $0 : nil }
        }
        guard
            let lh = joint(.leftHip), let rh = joint(.rightHip),
            let la = joint(.leftAnkle), let ra = joint(.rightAnkle)
        else { return nil }
        let hip = (lh.y + rh.y) / 2
        let leg = (la.y + ra.y) / 2 - hip
        return leg > 0.02 ? Measure(hip: hip, leg: leg) : nil
    }
}
