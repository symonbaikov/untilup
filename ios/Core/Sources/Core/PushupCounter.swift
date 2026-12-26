import Foundation

/// Counts push-ups from the shoulders going down and up again. Arms help when they
/// are visible but are never required, and there is no "hold still" step.
///
/// All distances are in shoulder widths, so they do not depend on how far the phone is.
struct PushupCounter: Sendable {
    struct Tuning: Sendable {
        var minConfidence = 0.3
        /// How far the shoulders must go down. A full push-up is about 0.9.
        var descent = 0.50
        /// Enough when an elbow is also seen bending by `elbowBend` degrees.
        var descentWithElbow = 0.40
        var elbowBend = 25.0
        /// Or: the shoulders look this much wider, because the body came closer.
        var growth = 0.35
        /// The top of a rep is the highest point within this many seconds.
        var window = 4.0
        /// Joints may vanish for this long without losing the rep.
        var maxGap = 2.5
        /// Down for longer than this is resting on the floor, or a false start.
        var maxDown = 8.0
        /// Hips this far below the shoulders: standing, sitting or kneeling up.
        var upright = 0.8
    }

    let tuning = Tuning()
    private(set) var reps = 0
    private(set) var isDown = false
    private(set) var guidance = Guidance.showShoulders
    /// 1 = low enough to count.
    private(set) var depth = 0.0
    /// How far the hands went down with the shoulders in the last rep. On the floor they stay, 0;
    /// in a squat they come along, 1. nil when they were not seen.
    private(set) var handsCameAlong: Double?
    /// When the shoulders left the lowest point of a rep that is not over yet. nil: they are not on the way up.
    var risingSince: Double? { descent.flatMap { $0.lowestAt < (smooth?.time ?? 0) ? $0.lowestAt : nil } }

    private struct Sample {
        var time: Double
        var y: Double
        var scale: Double
        var width: Double?
        var elbow: Double?
        /// The lower wrist.
        var hand: Double?
    }

    private struct Descent {
        var start: Double
        var top: Double
        var lowest: Double
        /// When they were last down there, or nearly.
        var lowestAt: Double
        var scale: Double
        var needed: Double
        /// Where the hand was at the top, and at the lowest point.
        var hand: (top: Double, low: Double)?
        /// Set when only the growing width showed the descent.
        var width: (top: Double, widest: Double)?
    }

    private var window: [Sample] = []
    private var recentY: [Double] = []
    private var smooth: Sample?
    private var noseOffset: Double?
    private var descent: Descent?
    private var lastSeen: Double?

    mutating func add(_ frame: PoseFrame) {
        if let lastSeen, frame.time - lastSeen > tuning.maxGap { restart() }
        guard let now = read(frame) else { return }
        lastSeen = frame.time
        let sample = smoothed(now)
        if descent == nil { goingDown(sample) } else { comingUp(sample) }
        isDown = descent != nil
    }

    private mutating func goingDown(_ now: Sample) {
        window.append(now)
        window.removeAll { now.time - $0.time > tuning.window }

        let top = window.map(\.y).min()!
        let scale = median(window.map(\.scale))
        let drop = (now.y - top) / scale
        let straightest = window.compactMap(\.elbow).max()
        let bent = now.elbow.map { straightest! - $0 > tuning.elbowBend } ?? false
        let needed = bent ? tuning.descentWithElbow : tuning.descent

        // Turning sideways changes the width too, so some drop is required as well.
        let narrow = window.compactMap(\.width).min()
        let growth = drop > 0.15 ? now.width.map { $0 / narrow! - 1 } ?? 0 : 0

        depth = max(0, drop / needed, growth / tuning.growth)
        let topHand = window.min { $0.y < $1.y }?.hand
        let hand = topHand.flatMap { top in now.hand.map { (top: top, low: $0) } }
        if drop >= needed {
            descent = Descent(start: now.time, top: top, lowest: now.y, lowestAt: now.time, scale: scale, needed: needed, hand: hand)
        } else if growth >= tuning.growth {
            descent = Descent(
                start: now.time, top: top, lowest: now.y, lowestAt: now.time, scale: scale, needed: needed, hand: hand,
                width: (narrow!, now.width!))
        }
    }

    private mutating func comingUp(_ now: Sample) {
        guard var rep = descent else { return }
        if now.y > rep.lowest, let hand = now.hand { rep.hand?.low = hand }
        rep.lowest = max(rep.lowest, now.y)
        if rep.lowest - now.y < 0.05 * rep.scale { rep.lowestAt = now.time }
        let full = (rep.lowest - rep.top) / rep.scale
        let up = (rep.lowest - now.y) / rep.scale
        // Capped, so getting down onto the floor first does not spoil the first rep.
        var isUp = up >= max(rep.needed * 0.9, 0.6 * min(full, 1))
        if var width = rep.width, let seen = now.width {
            width.widest = max(width.widest, seen)
            rep.width = width
            isUp = isUp || seen < width.top + 0.4 * (width.widest - width.top)
        }
        descent = rep
        depth = max(0, (full - up) / rep.needed)
        if isUp {
            reps += 1
            handsCameAlong = rep.hand.map { ($0.low - $0.top) / max(rep.lowest - rep.top, 0.001) }
        }
        if isUp || now.time - rep.start > tuning.maxDown {
            descent = nil
            window = [now]
        }
    }

    /// Drops a half-finished rep, not the ones counted.
    mutating func restart() {
        window = []
        recentY = []
        smooth = nil
        descent = nil
        isDown = false
        depth = 0
    }

    /// Median of three against single-frame jumps, then a light low-pass.
    private mutating func smoothed(_ raw: Sample) -> Sample {
        recentY.append(raw.y)
        if recentY.count > 3 { recentY.removeFirst() }
        var next = raw
        next.y = median(recentY)
        if let last = smooth {
            func mix(_ old: Double?, _ new: Double?, _ share: Double) -> Double? {
                guard let old, let new else { return new }
                return old + share * (new - old)
            }
            next.y = mix(last.y, next.y, 0.5)!
            next.scale = mix(last.scale, raw.scale, 0.2)!
            next.width = mix(last.width, raw.width, 0.3)
            next.elbow = mix(last.elbow, raw.elbow, 0.4)
        }
        smooth = next
        return next
    }

    private mutating func read(_ frame: PoseFrame) -> Sample? {
        func joint(_ name: JointName) -> Joint? {
            frame[name].flatMap { $0.confidence >= tuning.minConfidence ? $0 : nil }
        }
        func length(_ a: Joint, _ b: Joint) -> Double { hypot(a.x - b.x, a.y - b.y) }

        let left = joint(.leftShoulder), right = joint(.rightShoulder)
        let seen = [left, right].compactMap { $0 }
        let nose = joint(.nose)

        let y: Double
        if !seen.isEmpty {
            y = seen.map(\.y).reduce(0, +) / Double(seen.count)
            if let nose { noseOffset = y - nose.y }
        } else if let nose, let noseOffset {
            y = nose.y + noseOffset
        } else {
            guidance = .showShoulders
            return nil
        }

        // Shoulder width, or what it should be judging by the torso or an arm:
        // from the side the shoulders are nearly on top of each other.
        var scales: [Double] = []
        let width = left.flatMap { l in right.map { length(l, $0) } }
        if let width { scales.append(width) }
        for (shoulder, hip) in [(left, joint(.leftHip)), (right, joint(.rightHip))] {
            if let shoulder, let hip { scales.append(length(shoulder, hip) / 1.4) }
        }
        var arms: [(angle: Double, confidence: Double)] = []
        let hand = [joint(.leftWrist), joint(.rightWrist)].compactMap { $0?.y }.max()
        for (shoulder, elbow, wrist) in [
            (left, joint(.leftElbow), joint(.leftWrist)),
            (right, joint(.rightElbow), joint(.rightWrist)),
        ] {
            guard let shoulder, let elbow, let wrist else { continue }
            scales.append((length(shoulder, elbow) + length(elbow, wrist)) / 1.6)
            arms.append((
                jointAngle(shoulder, elbow, wrist),
                min(shoulder.confidence, elbow.confidence, wrist.confidence)))
        }
        guard let scale = scales.max() ?? smooth?.scale, scale > 0.02 else {
            guidance = .showShoulders
            return nil
        }

        let hips = [joint(.leftHip), joint(.rightHip)].compactMap { $0 }
        if !hips.isEmpty {
            let hip = hips.map(\.y).reduce(0, +) / Double(hips.count)
            if (hip - y) / scale > tuning.upright {
                guidance = .getDown
                return nil
            }
        }
        guidance = (width ?? 0) > 0.42 ? .moveBack : .good
        return Sample(
            time: frame.time, y: y, scale: scale, width: width,
            elbow: arms.max { $0.confidence < $1.confidence }?.angle, hand: hand)
    }
}

func median(_ values: [Double]) -> Double {
    values.sorted()[values.count / 2]
}

/// Degrees at `b`; 180 = straight.
func jointAngle(_ a: Joint, _ b: Joint, _ c: Joint) -> Double {
    let raw = abs(atan2(a.y - b.y, a.x - b.x) - atan2(c.y - b.y, c.x - b.x)) * 180 / .pi
    return raw > 180 ? 360 - raw : raw
}
