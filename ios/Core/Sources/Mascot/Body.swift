import CoreGraphics
import Foundation

/// With nothing but himself.
extension Story {
    /// Up to the glass he comes: is somebody there?
    static func glass() -> Script {
        var s = Script(length: 4.1, still: 1.9)
        let there = 1.15, leaves = 2.75, back = 3.3
        s.move(.near, [(0.2, 0), (0.6, 0.45), (there, 1.5), (leaves, 1.5), (back, 0)])
        s.trot(0.2, there, beat: 3, strength: 0.8)
        s.trot(leaves, back, beat: 3.4, strength: 0.8)
        // A push with the nose.
        s.move(.squash, [(there - 0.05, 0), (there + 0.08, 0.06), (there + 0.24, -0.02), (there + 0.36, 0)])
        s.move(.nod, [(1.4, 0), (1.62, -13), (1.86, -13), (2.08, 12), (2.34, 12), (2.56, 0)])
        s.move(.lookX, [(1.4, 0), (1.6, -7), (1.86, -7), (2.08, 7), (2.34, 7), (2.56, 0)])
        s.move(.eyes, [(2.0, 0), (2.06, -1), (2.12, 0), (2.44, 0), (2.54, -1), (leaves + 0.2, -1), (leaves + 0.3, 0)])
        s.move(.mouth, [(2.44, 0), (2.56, 0.7), (leaves + 0.1, 0.6), (leaves + 0.3, 0)])
        s.shake(.earLeft, by: 16, beat: 4, 1.3, 1.7)
        s.jump(at: 3.48, height: 30, air: 0.32)
        s.beam(3.44, 4.06)
        s.props = { t, pose, reach in
            // His breath on the glass.
            [there + 0.1, 1.95].enumerated().map { i, at in
                Prop(kind: .fog, at: CGPoint(x: 176, y: 92), size: 1.3 + 0.5 * ramp(t, at, at + 0.5), opacity: 0.8 * ramp(t, at, at + 0.25) * (1 - ramp(t, at + 0.35, at + 0.9)))
            }
        }
        return s
    }

    /// From far, far away.
    static func afar() -> Script {
        var s = Script(length: 3.4, still: 2.7)
        let stops = 1.75
        s.move(.near, [(0, -0.9), (0.5, -0.82), (1.1, -0.55), (stops, 0.42), (stops + 0.4, 0.3), (2.5, 0)], flying: true)
        s.move(.x, [(0, 130), (0.45, -110), (0.95, 120), (1.4, -30), (stops, 0)])
        // This way and that: the way is long.
        s.move(.turn, [(0, 1), (0.4, 1), (0.52, 0), (0.88, 0), (1.0, 1), (1.32, 1), (1.44, 0)])
        s.gallop(0, stops, beat: 4)
        s.move(.lean, [(stops - 0.14, 0), (stops, -12), (stops + 0.2, -7), (stops + 0.4, 3), (stops + 0.6, 0)])
        s.move(.squash, [(stops - 0.1, 0), (stops + 0.05, 0.1), (stops + 0.3, -0.04), (stops + 0.5, 0)])
        s.move(.lookX, [(stops + 0.3, 0), (stops + 0.44, -6), (stops + 0.6, 6), (stops + 0.8, 0)])
        s.jump(at: 2.62, height: 34, air: 0.36)
        s.beam(2.56, 3.36)
        s.props = { t, _, _ in puffs(9, at: stops - 0.12, over: 0.3, now: t, side: 1.4, size: 1.3) { b in CGPoint(x: 60 + 200 * (b - stops + 0.12) / 0.3, y: floor + 6) } }
        return s
    }

    /// He comes in as a ball, and then the world goes on turning.
    static func roll() -> Script {
        var s = Script(length: 4.0, still: 1.9)
        let opens = 0.95
        s.move(.edge, [(0, 1), (0.7, 0.12), (opens, 0)], flying: true)
        s.move(.turn, [(0, 1), (opens, 1), (opens + 0.16, 0)])
        s.move(.spin, [(0, 0), (0.75, -640), (opens, -720), (opens, 0)], flying: true)
        s.tuck(-0.2, opens - 0.08)
        s.move(.y, [(0, 4), (0.24, 14), (0.44, 4), (0.62, 12), (opens - 0.1, 3), (opens, 0)])
        s.move(.flame, [(0, -0.4), (opens, -0.4), (opens + 0.2, 0.1), (opens + 0.5, 0)])
        s.move(.wind, [(0, 0), (0.1, 0)])
        s.move(.eyes, [(0, -1), (opens, -1), (opens + 0.14, 0)])
        s.thud(at: opens, 0.8)
        s.dizzy(1.2, 2.7)
        for (i, x) in [(0, -9.0), (1, 9), (2, -11), (3, 11)] { s.hold(.footX(i), x, 1.15, 2.7) }
        // Once shaken, all is well.
        s.shiver(2.76, 3.2)
        s.beam(3.3, 3.96)
        s.props = { t, pose, reach in
            stars(1.15, 2.75, pose, reach, now: t) + puffs(6, at: 0.1, over: 0.7, now: t, side: 1.4, size: 0.7) { b in CGPoint(x: 130 + reach * max(0, 0.9 - b), y: floor) }
                + puffs(landing: opens, 3, now: t, size: 0.8)
        }
        return s
    }

    /// On his back, all four in the air: that is the best place to scratch.
    static func backrub() -> Script {
        var s = Script(length: 4.1, still: 1.6)
        let over = 0.62, up = 2.85, lands = 3.2
        arrive(&s, by: 0.36)
        s.move(.spin, [(0.36, 0), (over, 178), (up, 182), (lands - 0.04, 360), (lands - 0.04, 0)])
        s.move(.y, [(0.36, 0), (0.5, 40), (over, 16), (up - 0.06, 16), (up + 0.16, 80), (lands, 0)])
        s.move(.flame, [(0.4, 0), (over, -0.62), (up, -0.62), (lands, 0.2), (lands + 0.4, 0)])
        // From side to side, and the feet run in the air.
        s.shake(.x, by: 12, beat: 2.3, over + 0.1, up)
        s.shake(.lean, by: 9, beat: 2.3, over + 0.1, up, phase: 0.25)
        s.shake(.nod, by: 13, beat: 2.3, over + 0.1, up, phase: 0.6)
        for (i, phase) in [0.0, 0.5, 0.3, 0.8].enumerated() {
            s.shake(.footX(i), by: 15, beat: 2.3, over, up + 0.1, phase: phase)
            s.move(.footY(i), [(over - 0.1, 0), (over + 0.1, 5), (up, 5), (lands - 0.08, 0)])
        }
        s.move(.eyes, [(over, 0), (over + 0.14, -1), (up, -1), (up + 0.1, 0)])
        s.move(.mouth, [(over, 0), (over + 0.2, 0.9), (up, 0.8), (up + 0.14, 0)])
        s.thud(at: lands, 0.8)
        s.shiver(3.36, 3.74)
        s.beam(3.7, 4.08)
        s.props = { t, _, _ in
            let rubs = t > over && t < up, seen = ramp(t, 0.1, 0.4) * (1 - ramp(t, 3.4, 3.9))
            var all: [Prop] = []
            for (i, x) in [-104.0, -58, 74, 116].enumerated() {
                let bends: Double = 5 * sin(t * 14 + Double(i)) * (rubs ? 1 : 0.2), isFar = i % 2 == 1
                all.append(Prop(kind: .tuft, at: CGPoint(x: 112 + x, y: floor + (isFar ? -3 : 3)), size: 1.1 + 0.12 * Double(i), turn: bends, opacity: seen, isBehind: isFar))
            }
            for i in 0..<6 {
                let side = i % 2 == 0 ? 1.0 : -1
                all += puffs(2, at: over + 0.2 + 0.36 * Double(i), over: 0.05, now: t, side: 1.6 * side, size: 0.7) { _ in CGPoint(x: 112 + 78 * side, y: floor) }
            }
            return all
        }
        return s
    }

    /// What is that behind him? After it, round and round.
    static func tailchase() -> Script {
        var s = Script(length: 4.0, still: 2.9)
        s.move(.lookX, [(0.1, 0), (0.3, -8), (0.56, -8), (0.66, 0)])
        s.move(.nod, [(0.1, 0), (0.3, -8), (0.56, -6), (0.66, 0)])
        s.shake(.tail, by: 26, beat: 5, 0.1, 0.6)
        // Rounds, each quicker than the one before.
        let turns = [0.66, 1.0, 1.32, 1.58, 1.82, 2.03, 2.22]
        var faces: [(Double, Double)] = [(turns[0] - 0.12, 0)], sides: [(Double, Double)] = [(0.5, 0)], depths: [(Double, Double)] = [(0.5, 0)]
        for (i, at) in turns.enumerated() {
            sides.append((at, i % 2 == 0 ? 30 : -30))
            guard i + 1 < turns.count else { break }
            let next = turns[i + 1], face = i % 2 == 0 ? 1.0 : 0
            faces += [(at + 0.02, face), (next - 0.11, face)]
            depths.append(((at + next) / 2, i % 2 == 0 ? -0.16 : 0.16))
        }
        s.move(.turn, faces)
        s.move(.x, sides + [(2.45, 0)])
        s.move(.near, depths + [(2.4, 0)])
        s.gallop(0.6, 2.3, beat: 5)
        s.hold(.wind, -14, 0.8, 2.2)
        s.dizzy(2.36, 3.3)
        s.sit(2.44, 3.3)
        s.beam(3.4, 3.96)
        s.jump(at: 3.56, height: 18, air: 0.24, windup: 0.1)
        s.props = { t, pose, reach in
            stars(2.4, 3.35, pose, reach, now: t) + puffs(12, at: 0.7, over: 1.6, now: t, side: -1.3, size: 0.8) { b in CGPoint(x: 112 + 80 * sin(b * 11), y: floor) }
        }
        return s
    }

    /// He hears music.
    static func dance() -> Script {
        var s = Script(length: 4.1, still: 2.3)
        let beat = 0.38
        for i in 0..<8 {
            let at = 0.2 + beat * Double(i), side = i % 2 == 0 ? 1.0 : -1
            s.move(.nod, [(at, 0), (at + beat * 0.45, 13 * side), (at + beat, 0)])
            s.move(.crouch, [(at, 0), (at + beat * 0.45, 9), (at + beat, 0)])
            s.move(.squash, [(at, 0), (at + beat * 0.45, 0.05), (at + beat, 0)])
            s.move(.footY(i % 2 == 0 ? 3 : 2), [(at, 0), (at + beat * 0.4, 17), (at + beat * 0.85, 0)])
            s.move(.footY(i % 2 == 0 ? 0 : 1), [(at, 0), (at + beat * 0.4, 12), (at + beat * 0.85, 0)])
        }
        s.move(.x, [(0.2, 0), (0.95, 34), (1.7, -34), (2.4, 30), (3.1, 0)])
        s.turnRound(0.96, 1.55)
        s.turnRound(2.4, 2.9)
        s.shake(.tail, by: 20, beat: 1 / beat, 0.2, 3.2)
        s.move(.eyes, [(0.5, 0), (0.62, -1), (3.0, -1), (3.12, 0)])
        s.hold(.mouth, 0.45, 1.5, 3.0)
        // And the end, as on a stage.
        s.upright(3.3, 3.62)
        s.beam(3.3, 4.06)
        s.props = { t, _, _ in
            var all = burst(.spark, 12, at: 3.42, from: CGPoint(x: 116, y: 70), now: t, speed: 300, lasts: 0.65, isBehind: true)
            for i in 0..<7 {
                let a: Double = t - 0.15 - 0.4 * Double(i), life = 1.25, side = i % 2 == 0 ? 1.0 : -1
                guard a > 0, a < life else { continue }
                let place = CGPoint(x: 116 + side * (74 + 34 * a) + 10 * sin(a * 7), y: 92 - 118 * a)
                all.append(Prop(
                    kind: .note, at: place, size: (1.1 + 0.3 * chance(i, 3)) * ramp(a, 0, 0.15), turn: 13 * sin(a * 6 + Double(i)), opacity: 1 - ramp(a, life * 0.6, life), isBehind: true))
            }
            return all
        }
        return s
    }

    /// Asleep. A yawn, a stretch at both ends, and the fire is up as well.
    static func wake() -> Script {
        var s = Script(length: 4.1, still: 1.75)
        let wakes = 0.62, rises = 1.0, yawns = 1.4, stretch = 2.15, up = 2.9
        for (part, value) in [(BoarPose.Part.crouch, 25.0), (.headY, 19), (.headX, 7), (.nod, 6)] { s.move(part, [(0, value), (rises, value), (rises + 0.34, 0)]) }
        for (i, x) in [(0, -9.0), (1, 26), (2, -12), (3, 28)] { s.move(.footX(i), [(0, x), (rises, x), (rises + 0.3, 0)]) }
        s.move(.flame, [(0, -0.42), (up - 0.1, -0.36), (up + 0.12, 0.7), (up + 0.4, 0.1), (up + 0.8, 0)])
        s.move(.eyes, [(0, -1), (wakes, -1), (wakes + 0.14, -0.4), (wakes + 0.3, -0.45), (yawns - 0.1, -0.3), (yawns + 0.1, -1), (stretch + 0.5, -1), (up, 0)])
        s.move(.mood, [(0, -1.75), (stretch, -1.6), (stretch + 0.3, 0)])
        s.shake(.squash, by: 0.02, beat: 0.6, 0, wakes)
        // What a yawn.
        s.move(.mouth, [(yawns - 0.06, 0), (yawns + 0.24, 1), (yawns + 0.5, 1), (stretch, 0)])
        s.move(.nod, [(yawns - 0.1, 0), (yawns + 0.26, -17), (yawns + 0.5, -16), (stretch, 0)])
        s.move(.squash, [(yawns - 0.1, 0), (yawns + 0.26, -0.08), (yawns + 0.5, -0.07), (stretch, 0)])
        // Front down, hind part up.
        s.hold(.lean, 17, stretch, up - 0.2, in: 0.26)
        s.hold(.crouch, 9, stretch, up - 0.2, in: 0.26)
        s.hold(.headY, 9, stretch, up - 0.2, in: 0.26)
        s.hold(.footX(1), 30, stretch, up - 0.2, in: 0.26)
        s.hold(.footX(3), 32, stretch, up - 0.2, in: 0.26)
        s.shake(.sway, by: 1.6, beat: 9, stretch + 0.2, up - 0.1)
        s.shake(.tail, by: 12, beat: 9, stretch + 0.2, up - 0.1)
        s.move(.glow, [(up - 0.04, 0), (up + 0.1, 0.8), (up + 0.8, 0)])
        s.jump(at: 3.2, height: 32, air: 0.34)
        s.beam(up + 0.1, 4.06)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            if t < wakes {
                let nose = pose.onHead(CGPoint(x: 168, y: 139), reach: reach), size = 1.1 + 0.5 * ramp(t, 0, wakes)
                all.append(Prop(kind: .bubble, at: CGPoint(x: nose.x + 14 * size, y: nose.y - 4 * size), size: size))
            }
            return all + burst(.drop, 6, at: wakes, from: CGPoint(x: 196, y: 152), now: t, speed: 90, up: 0.7, fall: 420, lasts: 0.5, size: 0.6)
                + burst(.spark, 13, at: up, from: CGPoint(x: 134, y: 44), now: t, speed: 300, lasts: 0.8, isBehind: true)
        }
        return s
    }
}
