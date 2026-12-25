import CoreGraphics
import Foundation

/// What he can do with his body, for any story.
extension Script {
    /// There at `from`, and back again after `to`.
    mutating func hold(_ part: Part, _ value: Double, _ from: Double, _ to: Double, in rise: Double = 0.18, out fall: Double = 0.2) {
        move(part, [(from, 0), (from + rise, value), (to, value), (to + fall, 0)])
    }

    /// Looks the other way for a while.
    mutating func turnRound(_ from: Double, _ to: Double) { hold(.turn, 1, from, to, in: 0.16, out: 0.16) }

    /// On his hind legs, the front hooves free.
    mutating func upright(_ from: Double, _ to: Double) {
        move(.crouch, [(from - 0.16, 0), (from - 0.02, 12), (from + 0.2, -14), (to, -14), (to + 0.2, 8), (to + 0.38, 0)])
        hold(.lean, -46, from, to, in: 0.24, out: 0.22)
        hold(.nod, 34, from, to, in: 0.24, out: 0.22)
        hold(.headX, 6, from, to, in: 0.24, out: 0.22)
        for (i, x, y) in [(0, 17.0, 0.0), (1, 30, 50), (2, 14, 0), (3, 42, 44)] {
            hold(.footX(i), x, from, to, in: 0.22, out: 0.2)
            if y > 0 { hold(.footY(i), y, from, to, in: 0.22, out: 0.2) }
        }
    }

    /// Down on his hind part, like a dog.
    mutating func sit(_ from: Double, _ to: Double) {
        hold(.lean, -24, from, to, in: 0.24, out: 0.24)
        hold(.crouch, 10, from, to, in: 0.24, out: 0.24)
        hold(.nod, 20, from, to, in: 0.24, out: 0.24)
        hold(.footX(0), 16, from, to)
        hold(.footX(2), 18, from, to)
    }

    /// The feet drawn in, as a ball.
    mutating func tuck(_ from: Double, _ to: Double) {
        for (i, x, y) in [(0, 10.0, 22.0), (1, -14, 24), (2, 16, 20), (3, -12, 22)] {
            hold(.footX(i), x, from, to, in: 0.12, out: 0.12)
            hold(.footY(i), y, from, to, in: 0.12, out: 0.1)
        }
    }

    /// The world goes round: he sways, and cannot look straight.
    mutating func dizzy(_ from: Double, _ to: Double) {
        shake(.sway, by: 9, beat: 1.5, from, to)
        shake(.nod, by: 11, beat: 1.5, from, to, phase: 0.2)
        shake(.lookX, by: 6, beat: 1.5, from, to, phase: 0.45)
        shake(.lookY, by: 4, beat: 1.5, from, to, phase: 0.2)
        hold(.eyes, -0.45, from, to)
    }

    /// One hop for joy.
    mutating func cheer(_ from: Double, _ to: Double, height: Double = 26) {
        beam(from, to)
        jump(at: from + 0.12, height: height, air: 0.3, windup: 0.12)
    }

    /// Content: he sits, and the tail says the rest.
    mutating func content(_ from: Double, _ to: Double) {
        beam(from, to)
        sit(from, to - 0.3)
        shake(.tail, by: 20, beat: 3.2, from, to)
    }

    /// A bow of the head: yes.
    mutating func nods(_ from: Double, _ times: Int = 2) {
        for i in 0..<times {
            let at = from + 0.26 * Double(i)
            move(.nod, [(at, 0), (at + 0.11, 11), (at + 0.24, 0)])
        }
    }

    /// Where he is not to be seen at all.
    mutating func thrown(_ from: Double, _ to: Double, height: Double, flips: Double = 0) {
        move(.y, (0...16).map { i in
            let u = Double(i) / 16
            return (from + u * (to - from), 4 * height * u * (1 - u))
        }, flying: true)
        if flips != 0 { move(.spin, [(from + 0.03, 0), ((from + to) / 2, 185 * flips), (to - 0.05, 360 * flips), (to - 0.05, 0)]) }
        tuck(from + 0.02, to - 0.14)
        thud(at: to)
    }

    /// Down from high up, on all four.
    mutating func thud(at time: Double, _ k: Double = 1) {
        move(.squash, [(time - 0.04, 0), (time + 0.07, 0.24 * k), (time + 0.22, -0.06 * k), (time + 0.36, 0.015 * k), (time + 0.46, 0)])
        move(.crouch, [(time - 0.02, 0), (time + 0.08, 15 * k), (time + 0.26, -3 * k), (time + 0.4, 0)])
        move(.nod, [(time - 0.02, 0), (time + 0.1, 10 * k), (time + 0.3, -3 * k), (time + 0.44, 0)])
    }
}

extension BoarPose {
    /// Where something lies on his head, and where he has something in his mouth.
    func crown(_ reach: Double) -> CGPoint { onHead(CGPoint(x: 140, y: 58), reach: reach) }
    func bite(_ reach: Double) -> CGPoint { onHead(CGPoint(x: 151 + self[.lookX], y: 158 + self[.lookY]), reach: reach) }
    func nose(_ reach: Double) -> CGPoint { onHead(CGPoint(x: 151 + self[.lookX] * 1.4, y: 120 + self[.lookY] * 1.4), reach: reach) }
    func back(_ reach: Double) -> CGPoint { CGPoint(x: 72, y: 128).applying(trunk.concatenating(root(reach: reach))) }
}

/// Up and down again in this time: 0 at both ends, 1 in the middle.
func arc(_ time: Double, _ from: Double, _ to: Double) -> Double {
    let u = (time - from) / (to - from)
    return u <= 0 || u >= 1 ? 0 : 4 * u * (1 - u)
}

func mix(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }

/// Both sides at once, where something heavy comes down.
func puffs(landing time: Double, at x: Double = 104, _ count: Int = 4, now: Double, size: Double = 1) -> [Prop] {
    [-1.0, 1].flatMap { side in puffs(count, at: time, over: 0.05, now: now, side: 1.2 * side, size: size) { _ in CGPoint(x: x + 60 * side, y: Story.floor) } }
}

/// Stars go round over his head.
func stars(_ from: Double, _ to: Double, _ pose: BoarPose, _ reach: Double, now t: Double) -> [Prop] {
    guard t > from, t < to else { return [] }
    let at = pose.crown(reach), seen = ramp(t, from, from + 0.2) * (1 - ramp(t, to - 0.25, to))
    return (0..<4).map { i in
        let a = 2 * .pi * (1.1 * (t - from) + Double(i) / 4)
        return Prop(kind: .star, at: CGPoint(x: at.x + 66 * cos(a), y: at.y - 24 + 13 * sin(a)), size: 0.5 + 0.1 * sin(a), turn: 40 * sin(a), opacity: seen, isBehind: sin(a) < 0)
    }
}

/// Seen from `a` to `b`, and not cut off at either end.
func seen(_ time: Double, _ a: Double, _ b: Double, soft: Double = 0.25) -> Double { ramp(time, a, a + soft) * (1 - ramp(time, b - soft, b)) }

func item(_ kind: Prop.Kind, _ x: Double, _ y: Double, _ size: Double = 1, turn: Double = 0, width: Double = 1, seen: Double = 1, far: Bool = false) -> Prop {
    Prop(kind: kind, at: CGPoint(x: x, y: y), size: size, turn: turn, width: width, opacity: seen, isBehind: far)
}

func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
