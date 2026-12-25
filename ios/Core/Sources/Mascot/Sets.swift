import CoreGraphics
import Foundation

/// The exercise once more, in his own way. Only after that exercise.
extension Story {
    /// Squats: on two legs, as people do it.
    static func upright() -> Script {
        var s = Script(length: 4.1, still: 1.24)
        let up = 0.36, down = 2.95
        s.upright(up, down)
        for (i, at) in [0.8, 1.44, 2.08].enumerated() {
            let low = at + 0.28, k = i == 2 ? 1.25 : 1
            s.move(.crouch, [(at, 0), (low, 26 * k), (low + 0.06 + 0.08 * Double(i), 26 * k), (low + 0.36, 0)])
            s.move(.squash, [(at, 0), (low, 0.09 * k), (low + 0.36, 0)])
            s.move(.headY, [(at, 0), (low, 6), (low + 0.36, 0)])
            // The arms go forward.
            for j in [1, 3] { s.move(.footX(j), [(at, 0), (low, 22), (low + 0.4, 0)]) }
        }
        s.shake(.sway, by: 1.6, beat: 12, 2.34, 2.7)
        s.hold(.blush, 0.8, 1.8, 3.0, in: 0.6)
        s.move(.mood, [(2.2, 0), (2.3, -0.75), (2.7, -0.75), (2.8, 0)])
        s.move(.eyes, [(2.26, 0), (2.36, -1), (2.66, -1), (2.78, 0)])
        s.beam(3.3, 4.06)
        s.jump(at: 3.42, height: 28, air: 0.3)
        s.props = { t, pose, reach in
            [(2.3, 90.0, -1.0), (2.5, 196, 1)].enumerated().flatMap { i, drop in
                burst(.drop, 1, at: drop.0, from: pose.onHead(CGPoint(x: drop.1, y: 92), reach: reach), now: t, speed: 90, up: 1.3, lasts: 0.6, side: drop.2, salt: i)
            } + puffs(landing: 3.72, 3, now: t, size: 0.7)
        }
        return s
    }

    /// Squats: with a log on his back.
    static func log() -> Script {
        var s = Script(length: 4.1, still: 1.3)
        s.move(.edge, [(0, -1), (0.45, -0.18), (0.7, 0)], flying: true)
        s.trot(0, 0.74, beat: 3, strength: 0.8)
        s.move(.crouch, [(0, 5), (0.7, 4), (0.86, 0)])
        s.squat(at: 0.92, down: 0.34, up: 0.34, depth: 1)
        s.squat(at: 1.68, down: 0.36, up: 0.4, depth: 1.05)
        s.shake(.sway, by: 1.6, beat: 12, 1.98, 2.4)
        s.hold(.blush, 0.8, 1.6, 2.9, in: 0.6)
        // Off with it.
        let toss = 2.72, falls = 3.24
        s.squat(at: 2.5, down: 0.2, up: 0.1, depth: 0.9)
        s.jump(at: toss + 0.04, height: 20, air: 0.24, windup: 0.12, tuck: 0.4)
        s.move(.lookX, [(toss, 0), (toss + 0.2, -8), (3.4, -8), (3.54, 0)])
        s.move(.y, [(falls, 0), (falls + 0.08, 12), (falls + 0.18, 0)])
        s.beam(3.44, 4.06)
        let roll = Track([(falls, 0), (4.05, -330)], flying: true)
        s.props = { t, pose, reach in
            let back = pose.back(reach)
            var at = CGPoint(x: back.x - 22, y: back.y - 26)
            if t >= toss + 0.06 {
                let u: Double = (t - toss - 0.06) / (falls - toss - 0.06), rolls = roll.value(at: t)
                let y: Double = u < 1 ? 102 - 110 * 4 * u * (1 - u) + (floor - 132) * u * u : floor - 30 - 16 * arc(t, falls, falls + 0.24)
                at = CGPoint(x: 50 - 80 * min(1, u) + rolls, y: y)
            }
            return [Prop(kind: .log, at: at, size: 1.55, turn: t < toss ? 6 * sin(t * 5) : (at.x - 60) * 1.8, opacity: 1 - ramp(t, 3.8, 4.05))]
                + puffs(landing: falls, at: -20, 4, now: t, size: 0.9)
        }
        return s
    }

    /// Push-ups: and off the ground with all four.
    static func clap() -> Script {
        var s = Script(length: 3.7, still: 1.34)
        let from = 0.16, to = 2.96
        for (i, x) in [(0, -22.0), (1, 24), (2, -24), (3, 26)] { s.hold(.footX(i), x, from, to, in: 0.16, out: 0.16) }
        for (i, at) in [0.44, 1.2, 1.98].enumerated() {
            let off = at + 0.42, high = [34.0, 58, 100][i], air = [0.26, 0.3, 0.42][i]
            s.move(.crouch, [(at, 0), (at + 0.24, 22), (at + 0.34, 22), (off + 0.02, -9), (off + air * 0.5, -4), (off + air, 6), (off + air + 0.12, 0)])
            s.move(.nod, [(at, 0), (at + 0.24, -6), (off + 0.05, 5), (off + air, 0)])
            s.move(.y, (0...12).map { k in
                let u = Double(k) / 12
                return (off + u * air, 4 * high * u * (1 - u))
            }, flying: true)
            // Together in the air.
            s.move(.footX(1), [(off, 0), (off + air * 0.4, -22), (off + air * 0.9, 0)])
            s.move(.footX(3), [(off, 0), (off + air * 0.4, 12), (off + air * 0.9, 0)])
            for j in [1, 3] { s.move(.footY(j), [(off, 0), (off + air * 0.4, 22), (off + air * 0.9, 0)]) }
            s.move(.squash, [(off + air - 0.03, 0), (off + air + 0.07, 0.12), (off + air + 0.22, 0)])
        }
        s.hold(.blush, 0.7, 1.4, 2.9, in: 0.5)
        s.beam(3.06, 3.66)
        s.jump(at: 3.16, height: 22, air: 0.28, windup: 0.12)
        s.props = { t, _, _ in
            [(0.86, 0.26), (1.62, 0.3), (2.4, 0.42)].enumerated().flatMap { i, hop in
                puffs(landing: hop.0 + hop.1, 2 + i, now: t, size: 0.6 + 0.2 * Double(i)) + burst(.spark, 5, at: hop.0 + hop.1 * 0.4, from: CGPoint(x: 150, y: floor - [40.0, 64, 104][i]), now: t, speed: 150, lasts: 0.35, size: 0.7, salt: i)
            }
        }
        return s
    }

    /// Push-ups: with one hoof, because he can. Then the other.
    static func onefoot() -> Script {
        var s = Script(length: 4.2, still: 1.1)
        let from = 0.14, to = 3.2
        for (i, x) in [(0, -22.0), (1, 14), (2, -24), (3, 14)] { s.hold(.footX(i), x, from, to, in: 0.16, out: 0.16) }
        // Up in the air with it.
        for (j, a, b) in [(3, 0.4, 1.66), (1, 1.82, 3.08)] {
            s.hold(.footY(j), 42, a, b, in: 0.2, out: 0.16)
            s.hold(.footX(j), j == 3 ? 46 : 30, a, b, in: 0.2, out: 0.16)
            s.hold(.sway, j == 3 ? -6 : 6, a, b)
            s.shake(.footY(j), by: 4, beat: 3, a + 0.2, b)
        }
        for at in [0.62, 1.12, 2.04, 2.54] {
            s.move(.crouch, [(at, 0), (at + 0.22, 23), (at + 0.46, 0)])
            s.move(.lean, [(at, 0), (at + 0.22, 6), (at + 0.46, 0)])
            s.move(.nod, [(at, 0), (at + 0.22, -6), (at + 0.46, 0)])
        }
        s.hold(.blush, 0.7, 1.4, 3.1, in: 0.6)
        s.move(.lookX, [(0.4, 0), (0.6, 5), (1.6, 5), (1.9, -5), (3.0, -5), (3.2, 0)])
        s.beam(3.3, 4.06)
        s.upright(3.36, 3.7)
        s.props = { t, _, _ in burst(.spark, 10, at: 3.52, from: CGPoint(x: 116, y: 70), now: t, speed: 280, lasts: 0.55, isBehind: true) }
        return s
    }

    /// Squats: one for each paper plane. Down!
    static func planes() -> Script {
        var s = Script(length: 4.0, still: 2.5)
        let passes = [0.7, 1.45, 2.2]
        for (i, time) in passes.enumerated() {
            s.squat(at: time - 0.3, down: 0.26, up: 0.3, depth: 1.1)
            s.hold(.earLeft, 26, time - 0.2, time + 0.12)
            s.hold(.earRight, 26, time - 0.2, time + 0.12)
            s.hold(.headY, 24, time - 0.24, time + 0.06, in: 0.18)
            let side = i % 2 == 0 ? 1.0 : -1
            s.move(.lookX, [(time - 0.6 + (i == 0 ? 0.05 : 0), 0), (time - 0.36, 7 * side), (time, 7 * side), (time + 0.14, 0)])
        }
        // The last one lands on him.
        s.move(.lookY, [(2.6, 0), (2.8, -7), (3.1, -7), (3.3, 0)])
        s.move(.squash, [(3.1, 0), (3.18, 0.06), (3.32, 0)])
        s.beam(3.34, 3.96)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            for (i, time) in passes.enumerated() {
                let side = i % 2 == 0 ? 1.0 : -1, u: Double = t - time
                guard abs(u) < 0.62 else { continue }
                all.append(item(.plane, 120 - side * 560 * u, 62 + 8 * sin(t * 11), 1.35, turn: -5 * side, width: -side))
            }
            if t > 2.4 {
                let top = pose.crown(reach), k = ramp(t, 2.4, 3.12)
                all.append(item(.plane, Double(top.x) - 330 * (1 - k), Double(top.y) + 2 - 150 * (1 - k) + 26 * sin(k * 9) * (1 - k), 1.35, turn: 20 * sin(k * 6) * (1 - k) - 4))
            }
            return all
        }
        return s
    }

    /// Squats: they fill a balloon. One too many.
    static func pump() -> Script {
        var s = Script(length: 4.1, still: 2.1)
        let pumps = [0.4, 0.95, 1.5, 2.05], bang = 2.52
        s.move(.x, [(0, -46), (3.2, -46), (3.6, 0)])
        s.move(.lookX, [(0, 6), (bang, 7), (bang + 0.2, 0)])
        s.upright(0.2, bang - 0.04)
        for time in pumps {
            s.move(.crouch, [(time, 0), (time + 0.2, 25), (time + 0.46, 0)])
            s.move(.squash, [(time, 0), (time + 0.2, 0.08), (time + 0.46, 0)])
            for i in [1, 3] { s.move(.footY(i), [(time, 0), (time + 0.2, -20), (time + 0.46, 0)]) }
        }
        s.hold(.blush, 0.7, 1.2, 2.6, in: 0.5)
        s.move(.eyes, [(2.2, 0), (bang - 0.02, 0), (bang + 0.05, -1), (bang + 0.3, -1), (bang + 0.42, 0)])
        s.move(.wind, [(bang, 0), (bang + 0.1, -32), (bang + 0.5, 0)])
        s.move(.earLeft, [(bang, 0), (bang + 0.08, 34), (bang + 0.5, 0)])
        s.trot(3.2, 3.6, beat: 3.4, strength: 0.6)
        s.beam(3.3, 4.06)
        s.props = { t, _, _ in
            let press = pumps.map { arc(t, $0, $0 + 0.44) }.max() ?? 0, full = pumps.enumerated().map { i, time in ramp(t, time, time + 0.26) }.reduce(0, +)
            let gone = 1 - ramp(t, 3.0, 3.4), size = 0.6 + 0.72 * full + 0.04 * sin(t * 30) * ramp(t, 2.2, bang)
            var all = [item(.post, 150, floor - 22 + 26 * press, 0.7, seen: gone), item(.pump, 150, floor + 2, 1.05, seen: gone), item(.hose, 156, floor - 6, 1.05, seen: gone)]
            if t < bang { all.append(item(.ball, 246, floor - 4 - 20 * size, size, turn: 12 + 4 * sin(t * 9))) }
            for (i, kind) in [Prop.Kind.scrap, .leaf, .spark].enumerated() { all += burst(kind, 10, at: bang, from: at(246, 150), now: t, speed: 400, up: 0.8, lasts: 0.9, salt: 6 * i) }
            return all
        }
        return s
    }

    /// Push-ups: a stone more each time. Then all of them off.
    static func stack() -> Script {
        var s = Script(length: 4.1, still: 2.1)
        let from = 0.1, to = 2.96, lands = [0.5, 1.2, 1.9], off = 2.74
        for (i, x) in [(0, -22.0), (1, 24), (2, -24), (3, 26)] { s.hold(.footX(i), x, from, to, in: 0.16, out: 0.16) }
        for (i, time) in lands.enumerated() {
            let deep = 18.0 + 2.5 * Double(i), slow = 0.42 + 0.08 * Double(i)
            s.move(.crouch, [(time - 0.02, 0), (time + 0.14, deep), (time + slow, -4), (time + slow + 0.14, 0)])
            s.move(.squash, [(time - 0.02, 0), (time + 0.08, 0.07), (time + 0.3, 0)])
            s.move(.nod, [(time - 0.02, 0), (time + 0.14, 6), (time + slow, -5), (time + slow + 0.14, 0)])
        }
        s.shake(.sway, by: 1.8, beat: 12, 2.06, 2.5)
        s.move(.eyes, [(2.0, 0), (2.1, -1), (2.44, -1), (2.56, 0)])
        s.move(.mood, [(1.98, 0), (2.08, -0.75), (2.44, -0.75), (2.58, 0)])
        s.hold(.blush, 0.9, 1.3, 2.8, in: 0.6)
        s.jump(at: off, height: 40, air: 0.3, windup: 0.14, tuck: 0.5)
        s.beam(3.2, 4.06)
        s.upright(3.42, 3.66)
        s.props = { t, pose, reach in
            let back = pose.back(reach)
            var all: [Prop] = []
            for (i, time) in lands.enumerated() {
                let falls: Double = 1 - pow(min(1, max(0, (t - time + 0.4) / 0.4)), 2), a: Double = t - off - 0.05
                var place = at(Double(back.x) - 4 + 3 * Double(i % 2), Double(back.y) - 8 - 21 * Double(i) - 420 * falls)
                if a > 0 { place = at(64 - (70 + 50 * Double(i)) * a, min(floor - 4, 110 - 21 * Double(i) - 250 * a + 700 * a * a)) }
                all.append(item(.pad, Double(place.x), Double(place.y) - 6, 0.62 - 0.06 * Double(i), turn: a > 0 ? -260 * min(a, 0.8) : 0, seen: 1 - ramp(a, 0.7, 1.1)))
            }
            return all + puffs(landing: 3.04, 3, now: t, size: 0.8) + burst(.spark, 10, at: 3.5, from: at(116, 70), now: t, speed: 280, lasts: 0.55, isBehind: true)
        }
        return s
    }

    /// Push-ups: it is not him going up, it is the ground going down.
    static func quake() -> Script {
        var s = Script(length: 3.9, still: 1.52)
        let from = 0.1, to = 2.9, hits = [0.62, 1.32, 2.06]
        for (i, x) in [(0, -22.0), (1, 24), (2, -24), (3, 26)] { s.hold(.footX(i), x, from, to, in: 0.16, out: 0.16) }
        for (i, hit) in hits.enumerated() {
            let k = 1 + 0.15 * Double(i)
            s.move(.crouch, [(hit - 0.3, 0), (hit, 23), (hit + 0.1, 23), (hit + 0.34, -10), (hit + 0.5, 0)])
            s.move(.nod, [(hit - 0.3, 0), (hit, 5), (hit + 0.34, -6), (hit + 0.5, 0)])
            s.shake(.x, by: 3.4 * k, beat: 13, hit, hit + 0.34)
            s.move(.y, [(hit + 0.04, 0), (hit + 0.1, 5 * k), (hit + 0.18, 0)])
        }
        s.move(.lookX, [(2.4, 0), (2.54, -7), (2.74, 7), (2.9, 0)])
        s.hold(.blush, 0.8, 1.2, 2.8, in: 0.6)
        s.cheer(3.1, 3.84)
        s.props = { t, _, _ in
            var all: [Prop] = []
            // At each push something comes out of the ground.
            let grows: [(Prop.Kind, Double, Double, Int)] = [(.tuft, -20, 1.3, 0), (.mushroom, 244, 0.5, 0), (.tuft, 286, 1.2, 1), (.mushroom, -66, 0.62, 1), (.tuft, 206, 1, 2), (.mushroom, 306, 0.8, 2), (.tuft, -112, 1.4, 2)]
            for (kind, x, size, i) in grows {
                let hit = hits[i], up = ramp(t, hit + 0.03, hit + 0.2), over = 1 + 0.3 * arc(t, hit + 0.12, hit + 0.4)
                all.append(item(kind, x, floor + 2, size * up * over, turn: 7 * sin(t * 30) * (1 - ramp(t, hit + 0.1, hit + 0.6)), seen: 1 - ramp(t, 3.2, 3.7), far: true))
            }
            for (i, hit) in hits.enumerated() {
                all += puffs(landing: hit + 0.03, 3 + 2 * i, now: t, size: 0.9 + 0.2 * Double(i))
                all += burst(.dirt, 7 + 3 * i, at: hit + 0.03, from: at(108, floor - 4), now: t, speed: 210 + 50 * Double(i), lasts: 0.5, size: 0.8, area: CGSize(width: 120, height: 2), salt: i * 7)
            }
            return all
        }
        return s
    }
}
