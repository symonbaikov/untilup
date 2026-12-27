import Foundation

/// Notices when a set gets hard: the way up takes much longer than it did at first, or the next rep comes after a long rest.
/// Everybody is compared with their own first reps. Only somebody who moves is noticed, never somebody who just stays
/// where they are. It reads what was counted, and has no say in it.
public struct Effort: Sendable {
    struct Tuning: Sendable {
        /// The first reps say what is usual.
        var first = 3
        /// So many times the usual way up, and a little more, so that a quick set is not judged by a few pictures.
        var rise = 1.5
        var riseMore = 0.15
        var rest = 2.0
        var restMore = 1.2
    }

    let tuning = Tuning()
    /// Since the last rep, or in this one.
    public private(set) var isHard = false
    /// Seconds, of each rep.
    public private(set) var rises: [Double] = []
    public private(set) var rests: [Double] = []

    /// From the first push-up to the last one so far, with what lay between them.
    public var seconds: Double? { began.flatMap { began in ended.map { $0 - began } } }
    private var began: Double?
    private var ended: Double?
    private var reps = 0
    private var lastUp: Double?
    private var rising: Double?
    private var wasDown = false

    public init() {}

    /// `risingSince`: when the body left the lowest point of a rep that is not over yet.
    public mutating func add(at time: Double, reps now: Int, isDown: Bool, risingSince: Double?, isSeen: Bool) {
        if now > reps {
            began = began ?? time
            ended = time
        }
        guard isSeen else {
            // Whatever takes long now is not the push-up.
            (lastUp, rising, wasDown, reps) = (nil, nil, false, now)
            return
        }
        if now > reps {
            if let rising { rises.append(time - rising) }
            isHard = false
            lastUp = time
        } else if isDown, !wasDown, let lastUp {
            let rest = time - lastUp
            if rises.count >= tuning.first, let usual = usual(rests), rest > usual * tuning.rest + tuning.restMore { isHard = true }
            rests.append(rest)
        }
        if isDown, let risingSince, rises.count >= tuning.first, let usual = usual(rises),
            time - risingSince > usual * tuning.rise + tuning.riseMore {
            isHard = true
        }
        (reps, wasDown, rising) = (now, isDown, isDown ? risingSince : nil)
    }

    private func usual(_ all: [Double]) -> Double? { all.isEmpty ? nil : median(Array(all.prefix(tuning.first))) }

    /// He comes for the last ones only: about a third of the set, and not more than five.
    public static func isNearTheEnd(done: Int, of target: Int) -> Bool {
        let left = target - done
        return left > 0 && left <= max(2, min(5, (target + 2) / 3))
    }
}
