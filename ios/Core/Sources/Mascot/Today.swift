import CoreGraphics
import Foundation

/// On the start screen, when there is nothing to do.
extension Story {
    /// Nothing left today, a day off, time off: asleep, with a bubble at his nose.
    static func sleep() -> Script {
        var s = Script(length: 12, still: 2)
        s.isLoop = true
        // Lying down.
        s.move(.crouch, [(0, 25)])
        s.move(.headY, [(0, 19)])
        s.move(.headX, [(0, 7)])
        s.move(.nod, [(0, 6)])
        s.move(.eyes, [(0, -1)])
        s.move(.mood, [(0, -1.75)])
        s.move(.flame, [(0, -0.36)])
        for (i, x) in [(0, -9.0), (1, 26), (2, -12), (3, 28)] { s.move(.footX(i), [(0, x)]) }
        // Four seconds a breath.
        s.shake(.squash, by: 0.022, beat: 0.25, 0, 12, phase: -0.25)
        s.shake(.headY, by: 2.4, beat: 0.25, 0, 12, phase: 0.18)
        s.shake(.tail, by: 4, beat: 0.25, 0, 12, phase: 0.1)
        // The second bubble bursts, and an ear hears it.
        let pops = 7.25
        s.shake(.earRight, by: 15, beat: 5, pops + 0.03, pops + 0.6)
        s.shake(.earLeft, by: 9, beat: 5, pops + 0.12, pops + 0.6)
        s.move(.nod, [(pops, 0), (pops + 0.12, -3.5), (pops + 0.7, 0)])
        s.move(.lookX, [(pops, 0), (pops + 0.14, -3), (pops + 0.9, 0)])
        // He dreams of running.
        s.shake(.footX(3), by: 6, beat: 3.5, 9.3, 10.2)
        s.shake(.footX(1), by: 6, beat: 3.5, 9.4, 10.3, phase: 0.5)
        s.move(.mouth, [(9.1, 0), (9.4, 0.3), (10.2, 0.25), (10.7, 0)])
        s.props = { t, pose, reach in
            let nose = pose.onHead(CGPoint(x: 168 + pose[.lookX], y: 139), reach: reach)
            // Out it grows, in it shrinks.
            let breath = 0.5 - 0.5 * cos(2 * .pi * t / 4), burst0 = t > pops && t < 8
            var all: [Prop] = []
            if !burst0 {
                let size = 0.2 + 1.5 * breath
                all.append(Prop(kind: .bubble, at: CGPoint(x: nose.x + 14 * size, y: nose.y - 4 * size), size: size, opacity: ramp(breath, 0.02, 0.2)))
            }
            all += burst(.drop, 6, at: pops, from: CGPoint(x: nose.x + 8, y: nose.y), now: t, speed: 90, up: 0.7, fall: 420, lasts: 0.5, size: 0.6)
            return all
        }
        return s
    }

    /// The streak was frozen, and it holds: out of the ice he comes.
    static func thaw() -> Script {
        var s = Script(length: 4.1, still: 2.38)
        let cracks = 1.0, free = 1.86, shakes = 2.4
        s.move(.fire, [(0, -1), (free - 0.1, -1), (free + 0.1, 0)])
        s.move(.flame, [(0, -0.3), (free - 0.04, -0.3), (free + 0.16, 0.5), (free + 0.5, 0), (3.0, 0)])
        // Only his eyes can move.
        s.move(.lookX, [(0.2, 0), (0.36, -7), (0.6, -7), (0.76, 7), (cracks, 7), (cracks + 0.14, 0)])
        s.move(.eyes, [(cracks + 0.1, 0), (cracks + 0.2, -1), (free - 0.02, -1), (free + 0.08, 0)])
        s.move(.mood, [(cracks + 0.08, 0), (cracks + 0.18, -0.75), (free - 0.02, -0.75), (free + 0.08, 0)])
        s.shake(.x, by: 2, beat: 13, cracks + 0.05, cracks + 0.4)
        s.shake(.x, by: 3.4, beat: 13, cracks + 0.46, free)
        s.move(.crouch, [(cracks, 0), (free - 0.05, 12), (free + 0.06, -4), (free + 0.2, 0)])
        s.jump(at: free, height: 44, air: 0.42, windup: 0.1, tuck: 1.4)
        s.move(.mouth, [(free, 0), (free + 0.1, 0.8), (free + 0.4, 0.2), (shakes, 0)])
        s.shiver(shakes, 3.0)
        s.jump(at: 3.26, height: 26, air: 0.32)
        s.beam(3.2, 4.0)
        let cracked = Track([(cracks + 0.05, 0), (cracks + 0.2, 0.3), (cracks + 0.42, 0.34), (cracks + 0.56, 0.7), (free, 1)])
        s.props = { t, pose, _ in
            var all: [Prop] = []
            if t < free + 0.02 {
                all.append(Prop(kind: .ice, at: CGPoint(x: 112 + pose[.x], y: floor), turn: cracked.value(at: t)))
            }
            all += burst(
                .shard, 20, at: free, from: CGPoint(x: 112, y: 118), now: t, speed: 330, up: 0.95, fall: 900, lasts: 0.75, size: 2.1,
                area: CGSize(width: 112, height: 92), spread: 1.15, salt: 1)
            all += burst(.flake, 6, at: free, from: CGPoint(x: 112, y: 90), now: t, speed: 220, up: 0.9, fall: 300, lasts: 0.95, size: 0.7, area: CGSize(width: 90, height: 40), isBehind: true, salt: 5)
            for (i, at) in [shakes + 0.1, shakes + 0.24, shakes + 0.38].enumerated() {
                all += burst(.drop, 7, at: at, from: CGPoint(x: 118, y: 76), now: t, speed: 330, up: 0.9, lasts: 0.6, size: 1.05, area: CGSize(width: 60, height: 20), spread: 1.3, salt: 7 + i)
            }
            return all
        }
        return s
    }
}
