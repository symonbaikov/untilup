import CoreGraphics
import Foundation

/// The first ones, for ordinary breaks and extra sets.
extension Story {
    static let floor = BoarPose.ground

    /// Runs in from the left and skids to a stop in the middle.
    static func enter(_ s: inout Script, by stop: Double) {
        s.move(.edge, [(0, -1), (stop * 0.72, -0.17), (stop, -0.02), (stop + 0.14, 0.012), (stop + 0.42, 0)], flying: true)
        s.gallop(0, stop - 0.08)
        let b = stop - 0.14
        s.move(.lean, [(b, 0), (b + 0.13, -11), (b + 0.3, -7), (b + 0.46, 3.5), (b + 0.68, 0)])
        s.move(.squash, [(b, 0), (b + 0.16, 0.07), (b + 0.42, 0.05), (b + 0.56, -0.03), (b + 0.76, 0)])
        s.move(.crouch, [(b, 0), (b + 0.16, 9), (b + 0.36, 6), (b + 0.56, -2), (b + 0.74, 0)])
        s.move(.nod, [(b, 0), (b + 0.12, -7), (b + 0.34, 7), (b + 0.56, -2), (b + 0.76, 0)])
        for (i, x) in [(0, 9.0), (1, 21), (2, 11), (3, 23)] { s.move(.footX(i), [(b, 0), (b + 0.12, x), (b + 0.32, x * 0.8), (b + 0.56, 0)]) }
    }

    /// Runs in and simply stops: something else is about to happen.
    static func arrive(_ s: inout Script, by stop: Double, at x: Double = 0) {
        s.move(.edge, [(0, -1), (stop * 0.65, -0.24), (stop, 0)], flying: true)
        if x != 0 { s.move(.x, [(0, x)]) }
        s.gallop(0, stop)
        s.move(.lean, [(stop - 0.12, 0), (stop + 0.02, -5), (stop + 0.2, 2), (stop + 0.36, 0)])
        s.move(.squash, [(stop - 0.08, 0), (stop + 0.06, 0.05), (stop + 0.22, -0.02), (stop + 0.36, 0)])
    }

    /// In at full speed, and he brakes with all four.
    static func dash() -> Script {
        var s = Script(length: 1.9, still: 1.55)
        enter(&s, by: 0.6)
        s.beam(1.24, 1.86)
        s.jump(at: 1.22, height: 34, air: 0.36)
        s.props = { t, _, _ in puffs(7, at: 0.46, over: 0.34, now: t) { b in CGPoint(x: 158 + 60 * (b - 0.5), y: floor) } }
        return s
    }

    /// Falls in from above. Two squats, and out of the third he leaps.
    static func squat() -> Script {
        var s = Script(length: 3.0, still: 2.36)
        let down = 0.34
        s.move(.y, [(0, 420), (down * 0.5, 235), (down, 0)], flying: true)
        s.move(.squash, [(0, -0.12), (down - 0.04, -0.12), (down + 0.07, 0.24), (down + 0.22, -0.06), (down + 0.36, 0.015), (down + 0.46, 0)])
        s.move(.crouch, [(down - 0.02, 0), (down + 0.08, 16), (down + 0.26, -3), (down + 0.4, 0)])
        s.move(.nod, [(down - 0.02, -6), (down + 0.1, 10), (down + 0.3, -3), (down + 0.44, 0)])
        for (i, y) in [6.0, 9, 5, 10].enumerated() { s.move(.footY(i), [(0, y), (down - 0.06, y), (down, 0)]) }
        s.squat(at: 0.82)
        s.squat(at: 1.4)
        // The third one is deeper, and it takes a run-up.
        let leap = 2.24
        s.squat(at: 1.94, down: 0.24, up: 0.1, depth: 1.05)
        s.jump(at: leap, height: 92, air: 0.52, windup: 0.16, tuck: 1.5)
        s.beam(leap + 0.02, 2.98)
        s.props = { t, _, _ in
            puffs(4, at: down, over: 0.05, now: t, side: 1.3) { _ in CGPoint(x: 166, y: floor) }
                + puffs(4, at: down, over: 0.05, now: t, side: -1.3) { _ in CGPoint(x: 38, y: floor) }
                + puffs(3, at: leap + 0.52, over: 0.04, now: t, side: 1.1, size: 0.8) { _ in CGPoint(x: 162, y: floor) }
                + puffs(3, at: leap + 0.52, over: 0.04, now: t, side: -1.1, size: 0.8) { _ in CGPoint(x: 42, y: floor) }
        }
        return s
    }

    /// Two push-ups go well. The third is hard, and he makes it.
    static func pushup() -> Script {
        var s = Script(length: 3.5, still: 3.1)
        arrive(&s, by: 0.48)
        // Feet apart.
        let from = 0.56, to = 2.86
        for (i, x) in [(0, -22.0), (1, 24), (2, -24), (3, 26)] {
            s.move(.footX(i), [(from, 0), (from + 0.16, x), (to, x), (to + 0.14, 0)])
            s.move(.footY(i), [(from, 0), (from + 0.08, 7), (from + 0.16, 0), (to, 0), (to + 0.07, 6), (to + 0.14, 0)])
        }
        let up = -9.0, low = 23.0
        s.move(.crouch, [
            (from, 0), (from + 0.2, up), (0.98, low), (1.2, up), (1.5, low), (1.72, up), (2.02, low), (2.2, low - 1), (2.62, up + 3), (2.78, up), (to + 0.1, 0),
        ])
        s.move(.lean, [(from, 0), (from + 0.2, -3), (0.98, 5), (1.2, -3), (1.5, 5), (1.72, -3), (2.02, 6), (2.2, 6), (2.62, -6), (to + 0.1, 0)])
        s.move(.nod, [(from, 0), (0.98, -5), (1.2, 3), (1.5, -5), (1.72, 3), (2.02, -4), (2.3, 5), (2.7, -7), (to + 0.1, 0)])
        // With all his might.
        s.shake(.sway, by: 1.7, beat: 13, 2.08, 2.72)
        s.shake(.headX, by: 1.5, beat: 13, 2.08, 2.72, phase: 0.3)
        s.move(.eyes, [(2.06, 0), (2.16, -1), (2.66, -1), (2.8, 0)])
        s.move(.mood, [(2.06, 0), (2.14, -0.75), (2.7, -0.75), (2.8, 0)])
        s.move(.blush, [(2.0, 0), (2.4, 0.9), (2.8, 0.6), (3.3, 0)])
        s.move(.flame, [(2.06, 0), (2.5, 0.35), (2.8, 0.1), (3.2, 0)])
        s.beam(2.98, 3.46)
        s.jump(at: 3.02, height: 26, air: 0.3, windup: 0.14)
        s.props = { t, pose, reach in
            [(2.2, 88.0, -1.0), (2.42, 194, 1), (2.6, 86, -1)].enumerated().flatMap { i, drop in
                burst(.drop, 1, at: drop.0, from: pose.onHead(CGPoint(x: drop.1, y: 92), reach: reach), now: t, speed: 90, up: 1.3, lasts: 0.6, side: drop.2, salt: i)
            }
        }
        return s
    }

    /// An ember leaves his mane. He watches it, creeps up, pounces, and has it on his nose.
    static func chase() -> Script {
        var s = Script(length: 3.8, still: 2.9)
        arrive(&s, by: 0.46)
        let leaves = 0.6, lands = 1.66, leap = 2.12, air = 0.38, caught = leap + air, home = 3.16
        s.move(.lookX, [(leaves, 0), (0.95, 3), (1.3, 8), (leap, 8), (caught, 3), (caught + 0.2, 0)])
        s.move(.lookY, [(leaves, 0), (0.92, -7), (1.25, -4), (lands, 6), (leap, 5), (caught, 5), (caught + 0.24, -5), (home, -7), (home + 0.24, 0)])
        s.move(.nod, [(leaves, 0), (0.92, -11), (1.25, -5), (lands, 7), (leap, 6), (leap + 0.12, 0)])
        s.move(.headX, [(leaves, 0), (lands, 5), (leap, 7), (leap + 0.12, 0)])
        // The hind part up, and it can hardly wait.
        s.move(.lean, [(1.5, 0), (1.72, 9), (leap - 0.02, 9), (leap + 0.08, 0)])
        s.move(.crouch, [(1.5, 0), (1.72, 10), (leap - 0.02, 12), (leap + 0.06, 0)])
        s.shake(.sway, by: 4.5, beat: 5, 1.7, 2.1)
        s.shake(.tail, by: 18, beat: 5, 1.66, 2.12, phase: 0.3)
        s.jump(at: leap, height: 54, air: air, windup: 0.1)
        s.move(.x, [(leap, 0), (caught, 66), (2.98, 66), (3.3, 0)], flying: false)
        // Where is it?
        s.shake(.nod, by: 5, beat: 2.2, caught + 0.28, home - 0.1)
        s.jump(at: 3.0, height: 20, air: 0.28, windup: 0.12, tuck: 0.6)
        s.move(.flame, [(home, 0), (home + 0.13, 0.4), (home + 0.36, 0.05), (home + 0.6, 0)])
        s.beam(home, 3.74)
        let x = Track([(leaves, 128), (0.85, 118), (1.1, 190), (1.32, 238), (lands, 246), (caught, 246)])
        let y = Track([(leaves, 30), (0.95, -34), (1.3, 60), (lands, 210), (caught, 210)])
        let nose = Track([(caught - 0.02, 0), (caught + 0.3, 1)]), hop = Track([(caught - 0.02, 0), (caught + 0.14, 62), (caught + 0.3, 0)])
        let crown = Track([(home - 0.24, 0), (home, 1)]), over = Track([(home - 0.24, 0), (home - 0.1, 34), (home, 0)])
        s.props = { t, pose, reach in
            var all = puffs(4, at: caught, over: 0.05, now: t, side: 1.1, size: 0.8) { _ in CGPoint(x: 236, y: floor) }
            if t > leaves, t < home {
                let a = pose.onHead(CGPoint(x: 151, y: 104), reach: reach), b = pose.onHead(CGPoint(x: 134, y: 52), reach: reach)
                let n = nose.value(at: t), c = crown.value(at: t)
                let on = CGPoint(x: a.x + (b.x - a.x) * c, y: a.y + (b.y - a.y) * c)
                all.append(Prop(
                    kind: .wisp, at: CGPoint(x: x.value(at: t) * (1 - n) + on.x * n, y: y.value(at: t) * (1 - n) + on.y * n - hop.value(at: t) - over.value(at: t)),
                    size: 1.6 * ramp(t, leaves, leaves + 0.2) * (1 + 0.1 * sin(t * 21)), turn: 14 * sin(t * 7) * (1 - n) + 5 * sin(t * 11)))
            }
            return all + burst(.spark, 8, at: home, from: CGPoint(x: 134, y: 44), now: t, speed: 180, lasts: 0.6, size: 0.8, isBehind: true)
        }
        return s
    }
}
