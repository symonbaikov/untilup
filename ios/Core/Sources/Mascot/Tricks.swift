import CoreGraphics
import Foundation

/// At the desk, on the stage, and what he can do.
extension Story {
    /// A chair that turns, and nobody is looking.
    static func chair() -> Script {
        var s = Script(length: 4.0, still: 1.52)
        let seat = 66.0, off = 2.34, lands = 2.7
        s.move(.y, [(0, seat), (off, seat), (off + 0.14, seat + 26), (lands, 0)])
        s.sit(-0.3, off - 0.24)
        // A push, then round and round, slower at the end.
        let turns: [(Double, Double)] = [(0.4, 0), (0.62, 1), (0.8, 0), (0.96, 1), (1.12, 0), (1.3, 1), (1.52, 0), (1.8, 1), (2.14, 0)]
        s.move(.turn, turns)
        s.move(.crouch, [(0.1, 0), (0.3, 8), (0.42, 0)])
        s.hold(.mouth, 0.8, 0.5, 2.0)
        s.hold(.wind, -16, 0.6, 1.6, in: 0.2, out: 0.5)
        s.move(.eyes, [(0.5, 0), (0.6, -1), (1.9, -1), (2.02, 0)])
        s.thud(at: lands, 0.8)
        s.dizzy(lands + 0.05, 3.3)
        s.beam(3.36, 3.96)
        let round = Track(turns)
        s.props = { t, pose, reach in
            let wide = 1 - 2 * round.value(at: t), rolls = -330 * pow(max(0, t - off), 1.5)
            return [item(.chair, 104 + rolls, floor + 4, 1.05, width: abs(wide) < 0.08 ? 0.08 : wide, seen: 1 - ramp(t, 3.0, 3.4), far: true)] + stars(lands, 3.35, pose, reach, now: t) + puffs(landing: lands, now: t)
        }
        return s
    }

    /// Enough of that.
    static func laptop() -> Script {
        var s = Script(length: 3.8, still: 0.7)
        let shuts = 1.3
        s.move(.x, [(0, -40), (1.7, -40), (2.3, 0)])
        s.move(.lookX, [(0, 6), (1.7, 6), (1.9, 0)])
        s.shake(.lookX, by: 3, beat: 2.4, 0.05, 0.9)
        s.move(.lookY, [(0, 5), (1.7, 5), (1.9, 0)])
        s.move(.eyes, [(0, -0.35), (0.8, -0.4), (0.95, 0)])
        // The hoof comes down on it.
        s.move(.lean, [(0.86, 0), (1.1, -17), (shuts, 4), (shuts + 0.2, 0)])
        s.move(.footY(3), [(0.86, 0), (1.1, 62), (shuts - 0.03, 24), (shuts + 0.12, 26), (shuts + 0.36, 0)])
        s.move(.footX(3), [(0.86, 0), (1.1, 40), (shuts, 58), (shuts + 0.12, 56), (shuts + 0.36, 0)])
        s.move(.squash, [(shuts, 0), (shuts + 0.08, 0.05), (shuts + 0.24, 0)])
        s.nods(1.62, 1)
        // And off, with the head up.
        s.trot(1.8, 2.34, beat: 3, strength: 0.9)
        s.move(.nod, [(1.94, 0), (2.1, -9), (2.4, -7), (2.6, 0)])
        s.cheer(2.7, 3.74, height: 58)
        s.props = { t, _, _ in
            let shut = t > shuts, gone = 1 - ramp(t, 2.6, 3.1)
            return [item(.tile, 190, floor + 2, 0.01, seen: 0), item(shut ? .laptopShut : .laptop, 188, floor + 3 - (shut ? 7 * arc(t, shuts, shuts + 0.18) : 0), 1.2, seen: gone, far: false)]
                + burst(.spark, 8, at: shuts, from: at(188, 196), now: t, speed: 230, lasts: 0.45, size: 0.8) + puffs(3, at: shuts, over: 0.04, now: t, side: 1.6, size: 0.6) { _ in at(236, floor) }
        }
        return s
    }

    /// The finish, and nobody was faster.
    static func finish() -> Script {
        var s = Script(length: 3.7, still: 1.15)
        let tears = 0.62, stops = 1.2
        s.move(.edge, [(0, -1), (tears, -0.12), (stops, 0)], flying: true)
        s.gallop(0, tears + 0.2, beat: 4.4)
        s.upright(tears + 0.16, 2.2)
        s.move(.mouth, [(tears, 0), (tears + 0.1, 1), (2.1, 0.7), (2.3, 0)])
        s.shake(.sway, by: 5, beat: 1.8, 1.1, 2.2)
        for (i, phase) in [(1, 0.0), (3, 0.5)] { s.shake(.footY(i), by: 8, beat: 1.8, 1.1, 2.2, phase: phase) }
        s.move(.eyes, [(1.0, 0), (1.12, -1), (2.2, -1), (2.32, 0)])
        s.cheer(2.7, 3.64)
        s.props = { t, _, _ in
            let torn: Double = t - tears, gone = 1 - ramp(t, 2.6, 3.1)
            var all = [item(.post, 146, floor - 8, 1.25, seen: gone, far: true), item(.post, 170, floor + 5, 1.32, seen: gone)]
            if torn < 0 {
                all.append(item(.ribbon, 158, 118, 0.3, turn: 78))
            } else if torn < 1.5 {
                for side in [-1.0, 1] {
                    let y: Double = 118 - 90 * torn + 240 * torn * torn
                    all.append(item(.ribbon, 158 + (110 + 60 * side) * torn, min(floor - 4, y + 16 * side), 0.42, turn: 200 * torn * side + 40, seen: 1 - ramp(torn, 1, 1.5), far: side < 0))
                }
            }
            for (i, kind) in [Prop.Kind.scrap, .leaf, .lock, .spark].enumerated() {
                all += burst(kind, 9, at: tears + 0.04, from: at(150, 60), now: t, speed: 330, fall: 260, lasts: 1.7, size: 0.9, area: CGSize(width: 90, height: 30), isBehind: i % 2 == 0, salt: 6 * i)
            }
            return all
        }
        return s
    }

    /// Up on the first place. He looks around: who else?
    static func podium() -> Script {
        var s = Script(length: 4.1, still: 1.5)
        let top = 66.0, hops = [0.5, 1.0], down = 3.0
        s.move(.x, [(0, -200), (hops[0], -140), (hops[0] + 0.3, -108), (hops[1], -108), (hops[1] + 0.36, 8), (down, 8), (down + 0.4, 0)])
        s.trot(0, hops[0], beat: 3.4, strength: 0.8)
        s.move(.y, [(hops[0], 0), (hops[0] + 0.18, 64), (hops[0] + 0.3, 40), (hops[1], 40), (hops[1] + 0.2, 104), (hops[1] + 0.36, top), (down, top), (down + 0.14, top + 34), (down + 0.4, 0)])
        for hit in [hops[0] + 0.3, hops[1] + 0.36] { s.move(.squash, [(hit - 0.03, 0), (hit + 0.07, 0.12), (hit + 0.22, 0)]) }
        // The chest out.
        s.hold(.lean, -13, 1.56, 2.7, in: 0.24)
        s.hold(.nod, -4, 1.56, 2.7, in: 0.24)
        s.move(.lookX, [(1.8, 0), (1.94, -7), (2.2, -7), (2.36, 7), (2.6, 7), (2.76, 0)])
        s.move(.eyes, [(1.5, 0), (1.6, -1), (1.8, -1), (1.92, 0)])
        s.hold(.glow, 0.8, 1.4, 2.8, in: 0.3, out: 0.4)
        s.thud(at: down + 0.4, 0.8)
        s.beam(3.46, 4.06)
        s.props = { t, _, _ in
            [item(.podium, 112, floor + 2, 1.12, seen: 1 - ramp(t, 3.2, 3.7), far: true)] + burst(.spark, 16, at: 1.42, from: at(116, 30), now: t, speed: 360, lasts: 0.9, isBehind: true) + puffs(landing: down + 0.4, now: t)
        }
        return s
    }

    /// Two wheels across the grass.
    static func cartwheel() -> Script {
        var s = Script(length: 3.5, still: 2.6)
        let from = 0.1, stops = 1.36
        s.move(.edge, [(0, -1), (from, -0.86), (stops, 0)], flying: true)
        // Round with open arms, not as a ball.
        s.move(.spin, [(from, 0), (stops - 0.05, 720), (stops - 0.05, 0)], flying: true)
        for (i, x) in [(0, -22.0), (1, 24), (2, -26), (3, 28)] { s.hold(.footX(i), x, from, stops - 0.2, in: 0.12, out: 0.14) }
        s.move(.y, [(from, 0), (0.24, 34), (0.4, 14), (0.56, 34), (0.72, 6), (0.88, 34), (1.04, 14), (1.2, 26), (stops, 0)])
        s.hold(.mouth, 0.8, from, stops)
        s.thud(at: stops, 0.7)
        s.upright(1.76, 2.3)
        s.beam(1.7, 2.6)
        s.nods(2.8, 1)
        s.beam(2.84, 3.46)
        s.props = { t, _, reach in
            var all = [Double](stride(from: -200, through: 380, by: 74)).enumerated().map { i, x in item(.tuft, x, floor + (i % 2 == 0 ? 3 : -3), 0.8 + 0.1 * Double(i % 4), turn: 4 * sin(t * 5 + x), seen: seen(t, -0.3, 3.4), far: i % 2 == 1) }
            all += burst(.flower, 7, at: stops, from: at(112, 190), now: t, speed: 280, lasts: 0.9, size: 0.7) + puffs(landing: stops, now: t, size: 0.8)
            return all
        }
        return s
    }

    /// On his head, and faster than anybody can look.
    static func headspin() -> Script {
        var s = Script(length: 4.0, still: 3.4)
        let over = 0.6, up = 2.4, lands = 2.8
        s.move(.crouch, [(0.05, 0), (0.24, 14), (0.36, 0)])
        s.move(.spin, [(0.28, 0), (over, 180), (up, 180), (lands - 0.04, 360), (lands - 0.04, 0)])
        s.move(.y, [(0.28, 0), (0.44, 46), (over, 22), (up, 22), (up + 0.18, 100), (lands, 0)])
        s.move(.flame, [(0.3, 0), (over, -0.66), (up, -0.66), (lands, 0.3), (lands + 0.4, 0)])
        var keys: [(Double, Double)] = [(over, 0)]
        // Half a turn each time, shorter and shorter.
        for (i, time) in [0.86, 1.06, 1.22, 1.36, 1.49, 1.62, 1.75, 1.88, 2.02, 2.2].enumerated() { keys.append((time, i % 2 == 0 ? 1 : 0)) }
        s.move(.turn, keys)
        for (i, x, y) in [(0, -20.0, 6.0), (1, 22, 14), (2, -24, 12), (3, 26, 4)] {
            s.hold(.footX(i), x, over, up, in: 0.24, out: 0.3)
            s.hold(.footY(i), y, over, up, in: 0.24, out: 0.3)
        }
        s.move(.eyes, [(over, 0), (over + 0.12, -1), (up, -1), (up + 0.12, 0)])
        s.hold(.mouth, 0.7, over, up)
        s.thud(at: lands, 0.9)
        // The end is a pose.
        s.sit(3.06, 3.6)
        s.turnRound(3.06, 3.56)
        s.beam(3.06, 3.96)
        s.props = { t, _, _ in
            puffs(10, at: over, over: 1.6, now: t, side: 1.8, size: 0.7) { _ in at(170, floor) } + puffs(10, at: over + 0.1, over: 1.6, now: t, side: -1.8, size: 0.7) { _ in at(50, floor) } + puffs(landing: lands, now: t)
                + burst(.spark, 12, at: 3.16, from: at(112, 90), now: t, speed: 300, lasts: 0.7, isBehind: true)
        }
        return s
    }

    /// He walks forward and goes backward. How does he do it?
    static func moonwalk() -> Script {
        var s = Script(length: 4.0, still: 2.1)
        let stops = 2.3
        s.move(.x, [(0, 210), (0.3, 190), (stops, -66), (3.0, -66), (3.4, 0)])
        s.trot(0.05, stops + 0.1, beat: 2.1, strength: 0.75)
        s.hold(.lean, -8, 0.0, stops)
        for i in 0..<5 {
            let time = 0.2 + 0.42 * Double(i)
            s.move(.headX, [(time, 0), (time + 0.2, 7), (time + 0.4, 0)])
        }
        s.move(.eyes, [(0.3, 0), (0.44, -1), (2.1, -1), (2.24, 0)])
        s.turnRound(stops + 0.14, 2.62)
        s.upright(2.8, 3.16)
        s.beam(3.3, 3.96)
        s.move(.lookX, [(3.2, 0), (3.3, 0)])
        s.props = { t, _, _ in
            var all = [item(.light, 100 + 210 * (1 - ramp(t, 0, stops)) - 50 * ramp(t, 0.4, stops) * (1 - ramp(t, 3, 3.4)), floor + 2, 1, seen: seen(t, 0, 3.8), far: true)]
            for i in 0..<5 {
                let a: Double = t - 0.3 - 0.42 * Double(i)
                guard a > 0, a < 1 else { continue }
                all.append(item(.note, 250 - 86 * Double(i) + 14 * sin(a * 6), 60 - 110 * a, 1.1, turn: 12 * sin(a * 7), seen: 1 - ramp(a, 0.6, 1), far: true))
            }
            return all + burst(.spark, 14, at: 2.94, from: at(60, 60), now: t, speed: 330, lasts: 0.8, isBehind: true)
        }
        return s
    }

    /// The curtain opens. A bow, and thank you.
    static func curtain() -> Script {
        var s = Script(length: 4.1, still: 1.9)
        s.sit(-0.3, 0.9)
        s.move(.eyes, [(0.7, 0), (0.78, -1), (0.86, 0)])
        for (from, to) in [(1.5, 2.1), (2.5, 3.0)] {
            // One hoof back, and down.
            s.hold(.lean, 14, from, to, in: 0.26, out: 0.28)
            s.hold(.crouch, 9, from, to, in: 0.26, out: 0.28)
            s.hold(.nod, 13, from, to, in: 0.26, out: 0.28)
            s.hold(.headY, 9, from, to, in: 0.26, out: 0.28)
            s.hold(.footX(3), 30, from, to, in: 0.26, out: 0.28)
            s.hold(.footX(0), -16, from, to, in: 0.26, out: 0.28)
            s.move(.eyes, [(from, 0), (from + 0.16, -1), (to, -1), (to + 0.14, 0)])
        }
        s.beam(3.34, 4.06)
        s.shake(.tail, by: 16, beat: 3, 1, 4)
        s.props = { t, _, _ in
            var all = [item(.light, 112, floor + 2, 1, seen: 0.9 * (1 - ramp(t, 3.5, 4)), far: true), item(.curtain, 120, floor + 8, 1, turn: 1.12 * ramp(t, 0.16, 1.2), seen: 1 - ramp(t, 1.2, 1.5))]
            for i in 0..<8 {
                let a: Double = t - 1.8 - 0.14 * Double(i), x = -50 + 330 * chance(i, 1)
                guard a > 0 else { continue }
                let y: Double = min(floor - 2, -200 + 330 * a + 160 * a * a)
                all.append(item(.flower, x + 40 * a, y, 1, turn: 300 * min(a, 0.9), seen: 1 - ramp(t, 3.5, 4), far: i % 2 == 0))
            }
            return all
        }
        return s
    }

    /// On tiptoe. Did somebody hear that? No. Good.
    static func tiptoe() -> Script {
        var s = Script(length: 4.1, still: 1.7)
        let stops = 1.36, goes = 2.3, end = 3.0
        s.move(.x, [(0, -190), (0.3, -160), (0.5, -140), (0.72, -120), (0.92, -96), (1.14, -76), (stops, -56), (goes, -56), (end, 0)])
        s.trot(0, stops, beat: 2.3, strength: 1.5)
        s.hold(.squash, -0.1, -0.2, stops)
        s.hold(.crouch, -5, -0.2, stops)
        s.move(.earLeft, [(0, 26), (stops, 26), (stops + 0.1, -20), (goes, 0)])
        s.move(.earRight, [(0, 26), (stops, 26), (stops + 0.1, -20), (goes, 0)])
        // A stone, and it was loud.
        s.move(.y, [(stops, 0), (stops + 0.07, 16), (stops + 0.17, 0)])
        s.move(.lookX, [(0, 5), (stops, 5), (stops + 0.2, -8), (1.84, -8), (2.0, 8), (2.24, 8), (goes + 0.1, 0)])
        s.move(.squash, [(stops + 0.1, 0), (stops + 0.24, 0.07), (goes, 0.05), (goes + 0.2, 0)])
        s.move(.crouch, [(stops + 0.1, 0), (stops + 0.24, 9), (goes, 8), (goes + 0.2, 0)])
        s.gallop(goes + 0.05, end, beat: 5, strength: 0.7)
        s.cheer(3.2, 4.06)
        s.props = { t, _, _ in
            [item(.stone, 76 + 230 * ramp(t, stops, stops + 0.5), floor - 26 * arc(t, stops, stops + 0.36), 1.1, turn: 400 * ramp(t, stops, stops + 0.5), seen: 1 - ramp(t, 2.6, 3.0))]
                + burst(.spark, 5, at: stops, from: at(76, floor - 10), now: t, speed: 170, lasts: 0.4, size: 0.7) + puffs(6, at: goes + 0.05, over: 0.4, now: t, side: -1.5, size: 0.8) { _ in at(20, floor) }
        }
        return s
    }

    /// Hiccups, each larger than the one before. He holds his breath.
    static func hiccup() -> Script {
        var s = Script(length: 4.1, still: 2.7)
        let hics: [(Double, Double)] = [(0.4, 14), (0.98, 26), (1.62, 48)]
        for (time, high) in hics {
            s.move(.y, [(time, 0), (time + 0.09, high), (time + 0.2 + high / 400, 0)])
            s.move(.squash, [(time - 0.04, 0), (time + 0.05, -0.09), (time + 0.22 + high / 400, 0.08), (time + 0.42, 0)])
            s.move(.nod, [(time, 0), (time + 0.07, -11), (time + 0.3, 0)])
            s.move(.mouth, [(time - 0.02, 0), (time + 0.05, 0.7), (time + 0.2, 0)])
        }
        s.move(.lookX, [(0.6, 0), (0.7, -6), (0.86, 6), (0.96, 0)])
        // Full of air, and rounder.
        let holds = 2.1, lets = 3.1
        s.move(.near, [(holds, 0), (holds + 0.4, 0.16), (lets, 0.2), (lets + 0.14, 0)])
        s.move(.squash, [(holds, 0), (holds + 0.4, -0.09), (lets, -0.1), (lets + 0.12, 0.1), (lets + 0.3, 0)])
        s.move(.blush, [(holds, 0), (lets, 1.4), (lets + 0.4, 0)])
        s.move(.eyes, [(holds + 0.5, 0), (holds + 0.62, -1), (lets, -1), (lets + 0.12, 0)])
        s.move(.mood, [(holds + 0.4, 0), (holds + 0.54, -0.75), (lets, -0.75), (lets + 0.14, 0)])
        s.shake(.sway, by: 1.6, beat: 12, holds + 0.5, lets)
        s.move(.mouth, [(lets - 0.02, 0), (lets + 0.08, 0.8), (lets + 0.3, 0)])
        s.beam(3.4, 4.06)
        s.nods(3.44, 2)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            for (i, hic) in hics.enumerated() {
                let a: Double = t - hic.0
                if a > 0, a < 0.8 { all.append(item(.bubble, 190 + 60 * a, 130 - 120 * a, (0.5 + 0.35 * Double(i)) * ramp(a, 0, 0.12), seen: 1 - ramp(a, 0.55, 0.8))) }
            }
            return all + puffs(5, at: lets, over: 0.2, now: t, side: 1.8, size: 0.9) { _ in at(190, 160) }
        }
        return s
    }

    /// Of all places, there.
    static func banana() -> Script {
        var s = Script(length: 4.0, still: 2.4)
        let slips = 0.66, lands = 1.3
        s.move(.edge, [(0, -1), (slips, -0.16), (lands, 0)], flying: true)
        s.trot(0, slips, beat: 3.6, strength: 1.2)
        s.move(.lookY, [(0, -5), (slips - 0.05, -5), (slips, 0)])
        s.move(.eyes, [(0, -1), (slips - 0.04, -1), (slips + 0.05, 0)])
        s.move(.y, [(slips, 0), (slips + 0.3, 124), (lands, 0)])
        s.move(.spin, [(slips, 0), (lands - 0.05, -360), (lands - 0.05, 0)])
        for (i, phase) in [0.0, 0.5, 0.25, 0.75].enumerated() { s.shake(.footX(i), by: 20, beat: 4, slips, lands - 0.04, phase: phase) }
        s.move(.mouth, [(slips, 0), (slips + 0.1, 0.9), (lands, 0.7), (lands + 0.16, 0)])
        s.thud(at: lands, 1.2)
        s.sit(lands + 0.12, 2.9)
        // Did you see that?
        s.move(.lookX, [(1.7, 0), (1.84, -7), (2.04, 7), (2.2, 0)])
        s.beam(2.24, 3.1)
        s.shake(.squash, by: 0.035, beat: 5, 2.3, 3.0)
        s.shake(.headY, by: 3, beat: 5, 2.3, 3.0, phase: 0.5)
        s.cheer(3.3, 3.96, height: 18)
        s.props = { t, pose, reach in
            let a: Double = t - slips, x: Double = a < 0 ? 72 : 72 + 190 * a, y: Double = a < 0 ? floor + 2 : floor + 2 - 460 * a + 520 * a * a
            var all: [Prop] = []
            // It comes down where it hurts least: on his head.
            if a < 0.7 { all.append(item(.banana, x, min(floor + 2, y), 1.2, turn: a < 0 ? 0 : 620 * a)) }
            let top = pose.crown(reach)
            if a >= 0.7 { all.append(item(.banana, Double(top.x), Double(top.y) + 10 - 260 * (1 - ramp(t, slips + 0.7, 1.8)), 1.2, turn: 360 * (1 - ramp(t, slips + 0.7, 1.8)) + Double(pose[.nod]), seen: ramp(t, slips + 0.7, slips + 0.8) * (1 - ramp(t, 3.5, 3.9)))) }
            return all + puffs(landing: lands, now: t, size: 1.1)
        }
        return s
    }

    /// Hop, hop, hop.
    static func pogo() -> Script {
        var s = Script(length: 3.8, still: 1.24)
        let hits = [0.34, 0.8, 1.26, 1.72, 2.36], highs = [70.0, 84, 100, 170], foot = 34.0
        s.move(.x, [(0, -210), (hits[3], 0), (hits[4], 0)])
        s.move(.y, [(0, 130), (0.12, 110), (hits[0], foot)], flying: true)
        for i in 0..<4 {
            let a = hits[i], b = hits[i + 1]
            s.move(.y, (0...12).map { k in
                let u = Double(k) / 12
                return (a + u * (b - a), 4 * highs[i] * u * (1 - u))
            }, flying: true)
        }
        s.move(.y, [(hits[3] + 0.36, 0), (hits[4], -foot)])
        for hit in hits.dropLast() { s.move(.squash, [(hit - 0.05, 0), (hit + 0.05, 0.13), (hit + 0.16, -0.08), (hit + 0.3, 0)]) }
        s.shake(.lean, by: 5, beat: 2.17, 0, hits[3])
        for (i, x) in [(0, 14.0), (1, -12), (2, 16), (3, -14)] { s.hold(.footX(i), x, -0.2, hits[3] + 0.1) }
        s.hold(.mouth, 0.7, 0.2, hits[4])
        s.move(.spin, [(hits[3] + 0.1, 0), (hits[4] - 0.08, 360), (hits[4] - 0.08, 0)])
        s.thud(at: hits[4])
        s.cheer(2.9, 3.74)
        s.props = { t, pose, reach in
            let a: Double = t - hits[3], x = 104 + Double(pose[.x]), up = Double(pose[.y])
            var all: [Prop] = []
            if a < 0 {
                all.append(item(.pogo, x, floor + 34 - up + 4, 1.05, turn: Double(pose[.lean])))
            } else if a < 1.2 {
                all.append(item(.pogo, x - 190 * a, min(floor - 4, floor - 330 * a + 560 * a * a), 1.05, turn: -90 * ramp(a, 0, 0.6) - 200 * arc(a, 0, 0.6), seen: 1 - ramp(a, 0.8, 1.2), far: true))
            }
            for (i, hit) in hits.dropLast().enumerated() { all += puffs(landing: hit, at: 104 - 210 * (1 - hit / hits[3]), 2, now: t, size: 0.5 + 0.1 * Double(i)) }
            return all + puffs(landing: hits[4], now: t)
        }
        return s
    }

    /// One wheel, four hooves.
    static func unicycle() -> Script {
        var s = Script(length: 4.1, still: 1.7)
        let seat = 78.0, off = 2.7, lands = 3.06
        s.move(.x, [(0, 230), (0.6, 60), (1.1, -40), (1.6, 34), (2.1, -14), (off, 0)], flying: true)
        s.move(.turn, [(0, 1), (0.98, 1), (1.14, 0)])
        s.move(.y, [(0, seat), (off, seat), (off + 0.12, seat + 24), (lands, 0)])
        for (i, phase) in [(0, 0.0), (1, 0.5), (2, 0.5), (3, 0.0)] {
            s.shake(.footX(i), by: 11, beat: 2.6, 0, off, phase: phase)
            s.shake(.footY(i), by: 5, beat: 2.6, 0, off, phase: phase + 0.25)
            s.hold(.footY(i), 6, -0.2, off)
            s.hold(.footX(i), [16.0, -16, 18, -14][i], -0.2, off)
        }
        s.shake(.lean, by: 11, beat: 1, 0.3, off)
        s.shake(.nod, by: 9, beat: 1, 0.3, off, phase: 0.5)
        s.shake(.tail, by: 26, beat: 2, 0.3, off)
        s.hold(.mouth, 0.5, 1.2, 2.5)
        s.thud(at: lands, 0.9)
        s.cheer(3.4, 4.06)
        let way = Track([(0, 230), (0.6, 60), (1.1, -40), (1.6, 34), (2.1, -14), (off, 0), (3.6, -330)], flying: true)
        s.props = { t, _, _ in
            let x = 104 + way.value(at: t)
            return [item(.unicycle, x, floor - 40, 1.05, turn: (x - 104) / 40 * 57.3, seen: 1 - ramp(t, 3.4, 3.7), far: t > off)] + puffs(landing: lands, now: t)
        }
        return s
    }

    /// Hot air goes up, and he has plenty.
    static func hotair() -> Script {
        var s = Script(length: 4.2, still: 1.6)
        let lands = 2.7
        s.move(.x, [(0, -200), (lands, 0)])
        s.move(.y, [(0, 60), (0.9, 150), (1.6, 110), (2.2, 60), (lands, 0)])
        for i in 0..<4 { s.hold(.footX(i), [5.0, -4, 6, -5][i], -0.2, lands - 0.1) }
        s.shake(.lean, by: 5, beat: 0.6, 0, lands)
        s.move(.flame, [(0, 0.1), (0.3, 0.7), (0.9, 0.5), (1.2, -0.3), (lands, -0.3), (3.0, 0)])
        s.move(.lookY, [(0, -6), (0.9, -6), (1.3, 6), (2.5, 6), (lands, 0)])
        s.move(.lookX, [(0, 0), (1.3, 5), (2.5, 5), (lands, 0)])
        s.thud(at: lands, 0.5)
        s.cheer(3.3, 4.16)
        s.props = { t, pose, _ in
            let falls = ramp(t, lands + 0.05, 3.5), x = 116 + Double(pose[.x]) + 120 * falls, y = 78 - Double(pose[.y]) + 4 * sin(t * 2)
            var all = [item(.canopy, x, y + 90 * falls, 1.05 - 0.3 * falls, turn: Double(pose[.lean]) * 0.8 + 60 * falls, seen: 1 - ramp(t, 3.0, 3.6), far: true)]
            for i in 0..<3 { all.append(item(.cloud, 330 - 190 * Double(i) - 60 * t, -140 + 100 * Double(i % 2), 0.55, seen: 0.75 * (1 - ramp(t, 2.6, 3.2)), far: true)) }
            return all + puffs(landing: lands, 3, now: t, size: 0.7)
        }
        return s
    }

    /// Against the wind. And then it stops.
    static func windy() -> Script {
        var s = Script(length: 4.0, still: 1.2)
        let ends = 2.2, falls = 2.44
        s.hold(.wind, -34, 0.0, ends, in: 0.2, out: 0.24)
        s.hold(.lean, 16, 0.1, ends + 0.06, in: 0.3, out: 0.36)
        s.hold(.crouch, 7, 0.1, ends, in: 0.3)
        s.hold(.eyes, -0.25, 0.2, ends)
        s.hold(.earLeft, 26, 0.0, ends)
        s.hold(.earRight, -22, 0.0, ends)
        s.move(.x, [(0, 40), (0.6, 10), (0.8, 24), (1.3, -34), (1.5, -14), (ends, -60), (falls + 0.1, 20), (3.2, 0)])
        s.trot(0.3, ends, beat: 3, strength: 0.8)
        s.shake(.sway, by: 2.4, beat: 9, 0.1, ends)
        // On his nose.
        s.move(.nod, [(ends, 0), (falls, 24), (falls + 0.3, 20), (2.96, 0)])
        s.move(.headY, [(ends, 0), (falls, 22), (falls + 0.3, 18), (2.96, 0)])
        s.move(.crouch, [(ends + 0.05, 0), (falls, 14), (falls + 0.3, 11), (2.96, 0)])
        s.move(.squash, [(falls - 0.04, 0), (falls + 0.06, 0.14), (falls + 0.24, 0)])
        s.shiver(2.9, 3.2)
        s.beam(3.26, 3.96)
        s.props = { t, _, _ in
            let blows = seen(t, -0.2, ends + 0.2)
            var all: [Prop] = []
            for i in 0..<14 {
                let u: Double = (t * (1.1 + 0.5 * chance(i, 1)) + chance(i, 2)).truncatingRemainder(dividingBy: 1), y: Double = -150 + 350 * chance(i, 3)
                let kind: Prop.Kind = i % 5 == 0 ? .paper : i % 2 == 0 ? .leaf : .rain
                all.append(item(kind, 400 - 640 * u, y + 16 * sin(u * 9 + Double(i)), kind == .rain ? 1.4 : 0.95 + Double(i % 3) / 97, turn: kind == .rain ? 84 : 700 * u, seen: blows * (kind == .rain ? 0.6 : 1) * arc(u, -0.1, 1.1), far: i % 3 != 0))
            }
            return all + puffs(landing: falls, at: 150, 3, now: t, size: 0.8)
        }
        return s
    }

    /// Here! No, there! Behind you!
    static func poof() -> Script {
        var s = Script(length: 3.9, still: 2.9)
        let jumps: [(Double, Double)] = [(0.6, -120), (1.2, 130), (1.8, -60)], back = 2.4
        // Gone while he is too small to be seen.
        var small: [(Double, Double)] = [(0.4, 0)], way: [(Double, Double)] = [(0, 0)], last = 0.0
        for (time, x) in jumps + [(back, 0)] {
            small += [(time - 0.09, 0), (time, -0.999), (time + 0.05, -0.999), (time + 0.16, 0)]
            way += [(time + 0.005, last), (time + 0.045, x)]
            last = x
        }
        s.move(.near, small)
        s.move(.x, way)
        for (i, jump) in jumps.enumerated() {
            let time = jump.0 + 0.16
            s.move(.lookX, [(time, 0), (time + 0.1, i % 2 == 0 ? 8 : -8), (time + 0.24, i % 2 == 0 ? 8 : -8), (time + 0.3, 0)])
            s.move(.mouth, [(time, 0), (time + 0.1, 0.6), (time + 0.24, 0.5), (time + 0.3, 0)])
        }
        s.move(.near, [(back + 0.1, 0), (back + 0.3, 0.3), (3.1, 0)])
        s.upright(2.76, 3.1)
        s.beam(2.7, 3.86)
        s.props = { t, _, _ in
            var all: [Prop] = [], old = 0.0
            for (i, jump) in (jumps + [(back, 0.0)]).enumerated() {
                for x in [old, jump.1] {
                    for k in 0..<5 {
                        let angle = Double(k) / 5 * 2 * .pi
                        all += puffs(2, at: jump.0 - 0.1, over: 0.12, now: t, side: 1.6 * cos(angle), size: 2.1) { _ in at(112 + x + 34 * cos(angle), 140 + 46 * sin(angle)) }
                    }
                }
                all += burst(.spark, 8, at: jump.0 + 0.04, from: at(112 + jump.1, 130), now: t, speed: 260, lasts: 0.5, salt: i)
                old = jump.1
            }
            return all + burst(.spark, 14, at: 2.8, from: at(112, 70), now: t, speed: 340, lasts: 0.9, isBehind: true)
        }
        return s
    }

    /// Round the corner of the picture. And round the other one. And from above?
    static func peek() -> Script {
        var s = Script(length: 4.0, still: 3.2)
        let falls = 2.6, lands = 2.86
        // `edge` 1 is out of sight, so two thirds of it show his face.
        s.move(.edge, [(0, -1), (0.1, -1), (0.36, -0.7), (0.74, -0.7), (0.92, -1), (0.92, 1), (1.02, 1), (1.26, 0.7), (1.62, 0.7), (1.8, 1), (1.84, 1), (2.04, 0)])
        s.move(.turn, [(0.92, 0), (0.92, 1), (1.82, 1), (1.82, 0)])
        s.move(.nod, [(0.1, 0), (0.4, 13), (0.74, 13), (0.92, 0), (1.02, 0), (1.3, 13), (1.6, 13), (1.8, 0)])
        s.move(.eyes, [(0.5, 0), (0.56, -1), (0.62, 0), (1.4, 0), (1.46, -1), (1.52, 0)])
        // Upside down, from the ceiling.
        s.move(.spin, [(1.82, 0), (1.82, 180), (falls, 180), (lands - 0.03, 360), (lands - 0.03, 0)])
        s.move(.y, [(1.82, 0), (1.82, 420), (1.98, 420), (2.2, 262), (2.44, 262), (falls, 290), (lands, 0)])
        s.thud(at: lands, 1.1)
        s.cheer(3.3, 3.96)
        s.props = { t, _, _ in puffs(landing: lands, now: t, size: 1.1) }
        return s
    }

    /// So small? He breathes in, three times.
    static func tiny() -> Script {
        var s = Script(length: 3.9, still: 2.3)
        let puffs3 = [0.7, 1.24, 1.8]
        s.move(.near, [(0, -0.78), (0.6, -0.78), (0.84, -0.5), (1.14, -0.52), (1.38, -0.16), (1.7, -0.2), (1.98, 0.5), (2.5, 0.46), (2.76, -0.08), (3.0, 0)])
        s.move(.x, [(0, 0)])
        for time in puffs3 {
            s.move(.squash, [(time - 0.24, 0), (time, 0.1), (time + 0.14, -0.13), (time + 0.32, 0)])
            s.move(.mouth, [(time - 0.24, 0), (time - 0.06, 0.6), (time + 0.1, 0)])
            s.move(.nod, [(time - 0.24, 0), (time, -9), (time + 0.16, 4), (time + 0.32, 0)])
            s.move(.blush, [(time, 0), (time + 0.12, 0.6), (time + 0.34, 0)])
        }
        s.move(.lookY, [(0, 0), (0.14, -6), (0.4, -6), (0.5, 0), (2.04, 0), (2.16, 7), (2.46, 7), (2.6, 0)])
        s.move(.lookX, [(2.1, 0), (2.2, 5), (2.34, -5), (2.5, 0)])
        s.move(.squash, [(2.5, 0), (2.62, -0.08), (2.8, 0.09), (3.0, 0)])
        s.cheer(3.16, 3.86)
        s.props = { t, _, _ in
            puffs3.enumerated().flatMap { i, time in burst(.spark, 6 + 3 * i, at: time + 0.08, from: at(112, 180 - 34 * Double(i)), now: t, speed: 170 + 80 * Double(i), lasts: 0.55, size: 0.6 + 0.2 * Double(i), salt: i) }
                + puffs(6, at: 2.52, over: 0.24, now: t, side: 1.8) { _ in at(190, 150) }
        }
        return s
    }

    /// A tower. He puts the last one on top, very, very carefully.
    static func tower() -> Script {
        var s = Script(length: 4.1, still: 2.4)
        let leap = 0.9, sets = 1.24, holds = 1.7
        s.move(.x, [(0, -56), (3.0, -56), (3.4, -20)])
        s.move(.lookX, [(0, 7), (3.0, 7), (3.2, 0)])
        s.move(.lookY, [(0, -4), (0.7, -6), (sets, 0), (holds, -5), (2.8, -5), (3.0, 0)])
        s.jump(at: leap, height: 96, air: 0.62, windup: 0.3, tuck: 0.8)
        // It sways. He sways with it.
        s.shake(.sway, by: 7, beat: 1.3, holds, 2.7)
        s.shake(.nod, by: 7, beat: 1.3, holds, 2.7, phase: 0.1)
        s.hold(.squash, -0.05, holds, 2.7)
        s.hold(.earLeft, 18, holds, 2.7)
        s.cheer(3.0, 4.06, height: 40)
        s.props = { t, pose, reach in
            let mouth = pose.bite(reach), sway = 5 * sin(2 * .pi * 1.3 * (t - sets)) * (t > sets ? exp(-0.9 * (t - sets)) : 0), gone = 1 - ramp(t, 3.7, 4.05)
            var all: [Prop] = []
            for i in 0..<4 { all.append(item(.block, 204 + sway * Double(i) * 0.9, floor + 2 - 60 * Double(i), 1.1, turn: Double(i), seen: gone * (i == 3 ? 0 : 1))) }
            let top = at(204 + sway * 2.7, floor + 2 - 180), k = ramp(t, sets - 0.18, sets)
            let place = mix(at(Double(mouth.x) + 24, Double(mouth.y) + 28), top, k)
            all.append(item(.block, Double(place.x), Double(place.y), 1.1, turn: 3, seen: gone))
            return all + burst(.spark, 12, at: 3.0, from: at(204, 0), now: t, speed: 260, lasts: 0.8)
        }
        return s
    }

    /// The feather must not touch the ground.
    static func feather() -> Script {
        var s = Script(length: 4.1, still: 1.0)
        let blows = [0.8, 1.6, 2.4], lands = 3.3
        let x = Track([(0, 60), (blows[0], 14), (1.2, -40), (blows[1], -20), (2.0, 46), (blows[2], 16), (2.8, -14), (lands, 0)])
        for (i, blow) in blows.enumerated() {
            s.move(.nod, [(blow - 0.3, 0), (blow - 0.04, 6), (blow + 0.1, -16), (blow + 0.36, 0)])
            s.move(.squash, [(blow - 0.3, 0), (blow - 0.04, 0.09), (blow + 0.1, -0.09), (blow + 0.3, 0)])
            s.move(.mouth, [(blow - 0.05, 0), (blow + 0.04, 0.4), (blow + 0.24, 0)])
            s.move(.x, [(blow - 0.5, 0), (blow - 0.1, [14.0, -26, 18][i]), (blow + 0.3, 0)])
        }
        s.trot(0.3, 2.5, beat: 3.4, strength: 0.5)
        s.move(.lookY, [(0, -6), (2.9, -7), (lands, 4), (3.6, 4), (3.74, 0)])
        s.shake(.lookX, by: 6, beat: 0.6, 0, 2.8)
        s.move(.eyes, [(lands, 0), (lands + 0.1, -1), (3.96, -1), (4.08, 0)])
        s.move(.mouth, [(3.4, 0), (3.56, 0.7), (3.96, 0.6), (4.08, 0)])
        s.props = { t, pose, reach in
            let nose = pose.nose(reach)
            var high: Double = 30 + 150 * max(0, 1 - t / blows[0])
            if t > blows[0], t < blows[1] { high = 30 + 190 * sin(.pi * pow((t - blows[0]) / 0.8, 0.6)) }
            if t >= blows[1], t < blows[2] { high = 30 + 210 * sin(.pi * pow((t - blows[1]) / 0.8, 0.6)) }
            if t >= blows[2] { high = 30 * (1 - ramp(t, blows[2], lands)) + 230 * sin(.pi * pow(min(1, (t - blows[2]) / (lands - blows[2])), 0.6)) }
            let base = at(148, 118), k = ramp(t, 2.9, lands), place = mix(base, nose, k)
            var all = [item(.feather, Double(place.x) + x.value(at: t), Double(place.y) - 6 - high, 1.25, turn: 70 + 34 * sin(t * 4.4) * (1 - ramp(t, 3, lands)))]
            for (i, blow) in blows.enumerated() { all += puffs(3, at: blow, over: 0.12, now: t, side: 0.6, size: 0.5) { _ in at(150 + 8 * Double(i), 96) } }
            return all
        }
        return s
    }

    /// The wave is right behind him. That is where it belongs.
    static func surf() -> Script {
        var s = Script(length: 4.0, still: 1.3)
        let ride = 78.0, ends = 2.3, lands = 2.8
        s.move(.edge, [(0, -1), (0.7, -0.1), (1.1, 0)], flying: true)
        s.move(.y, [(0, ride - 20), (0.5, ride + 26), (1.0, ride), (1.6, ride + 22), (ends, ride - 10), (ends + 0.16, ride + 20), (lands, 0)])
        s.hold(.lean, -14, -0.2, ends, in: 0.1)
        s.shake(.lean, by: 7, beat: 0.9, 0.3, ends)
        s.hold(.crouch, 9, -0.2, ends)
        for (i, x) in [(0, -14.0), (1, 14), (2, -16), (3, 16)] { s.hold(.footX(i), x, -0.2, ends) }
        s.hold(.wind, -22, 0, ends, in: 0.2, out: 0.4)
        s.hold(.mouth, 0.8, 0.5, ends)
        s.thud(at: lands, 0.8)
        s.shiver(3.0, 3.36)
        s.beam(3.4, 3.96)
        s.props = { t, pose, reach in
            let x = 100 + Double(pose[.edge]) * reach, sinks = 150 * ramp(t, ends - 0.1, ends + 0.6), up = Double(pose[.y])
            var all = [
                item(.wave, x + 30, floor - (up - 78) * 0.5 + 34 + sinks, 1.25, far: true),
                item(.board, x + 2, floor + 2 - up + (t > ends ? up * 0.0 : 0) + sinks, 1.1, turn: Double(pose[.lean]) * 0.7, seen: 1 - ramp(t, ends, ends + 0.3)),
            ]
            for i in 0..<9 { all += burst(.drop, 4, at: 0.3 + 0.23 * Double(i), from: at(x + 60, floor - 60), now: t, speed: 230, up: 0.9, lasts: 0.6, size: 1.1, side: -0.4, salt: 3 * i) }
            for i in 0..<3 { all += burst(.drop, 7, at: 3.06 + 0.11 * Double(i), from: at(116, 90), now: t, speed: 320, up: 0.9, lasts: 0.55, spread: 1.3, salt: 40 + i) }
            return all
        }
        return s
    }
}
