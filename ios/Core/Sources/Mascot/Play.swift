import CoreGraphics
import Foundation

/// With a toy.
extension Story {
    /// A ball comes down on his head: once, twice, higher, and there it stays.
    static func header() -> Script {
        var s = Script(length: 3.7, still: 3.2)
        let hits = [0.72, 1.3, 1.92, 2.78], highs = [120.0, 135, 230]
        s.move(.lookY, [(0, -5), (0.3, -7), (2.78, -6), (3.0, 0)])
        s.move(.lookX, [(0, 5), (0.6, 0)])
        for (i, hit) in hits.dropLast().enumerated() {
            s.move(.crouch, [(hit - 0.2, 0), (hit - 0.02, 10), (hit + 0.1, -7), (hit + 0.26, 0)])
            s.move(.nod, [(hit - 0.2, 0), (hit - 0.02, 7), (hit + 0.09, -9), (hit + 0.28, 0)])
            s.jump(at: hit, height: 10 + 6 * Double(i), air: 0.2, windup: 0.08, tuck: 0.3)
        }
        s.thud(at: hits[3], 0.6)
        // Now hold still.
        s.shake(.sway, by: 6, beat: 1.7, 2.9, 3.6)
        s.shake(.nod, by: 4, beat: 1.7, 2.9, 3.6, phase: 0.5)
        s.beam(3.0, 3.66)
        s.props = { t, pose, reach in
            let top = pose.crown(reach)
            var high = max(0, 330 * (1 - pow(t / hits[0], 2))), side = 70 * max(0, 1 - t / hits[0])
            for i in 0..<3 where t >= hits[i] {
                high = highs[i] * arc(t, hits[i], hits[i + 1])
                side = [26.0, -30, 12][i] * arc(t, hits[i], hits[i + 1])
            }
            return [Prop(kind: .ball, at: CGPoint(x: top.x + side, y: top.y - 26 - high), size: 1.5, turn: 150 * min(t, hits[3]) + pose[.sway] * 5)]
                + burst(.spark, 7, at: hits[2], from: top, now: t, speed: 200, lasts: 0.5, size: 0.8)
        }
        return s
    }

    /// A balloon takes him along. It bursts, and that was fun.
    static func balloon() -> Script {
        var s = Script(length: 4.0, still: 1.9)
        let grabs = 0.62, lifts = 0.95, pops = 2.42, falls = 2.56, lands = 2.86
        s.move(.lookY, [(0, -4), (0.4, -7), (grabs, 0), (1.6, 6), (2.2, 6), (pops, -6), (falls, -6), (lands, 0)])
        s.move(.nod, [(0, 0), (0.4, -9), (grabs, -4), (lifts, -14), (pops, -14), (falls, 0)])
        s.move(.y, [(lifts, 0), (1.5, 50), (pops, 122), (falls, 124), (lands - 0.1, 60), (lands, 0)])
        s.move(.crouch, [(lifts - 0.1, 0), (lifts + 0.15, -7), (falls, -7), (lands - 0.05, 0)])
        s.move(.squash, [(lifts - 0.1, 0), (lifts + 0.2, -0.07), (falls, -0.06), (lands - 0.06, -0.1), (lands - 0.04, -0.1), (lands, 0)])
        // Is there ground down there?
        for (i, phase) in [0.0, 0.5, 0.25, 0.75].enumerated() {
            s.shake(.footX(i), by: 13, beat: 2.3, lifts + 0.2, lands - 0.1, phase: phase)
            s.hold(.footY(i), 5, lifts + 0.2, lands - 0.2, out: 0.15)
        }
        s.shake(.sway, by: 7, beat: 0.8, lifts, pops)
        s.thud(at: lands, 1.1)
        s.move(.mouth, [(pops, 0), (pops + 0.06, 0.8), (lands, 0.7), (lands + 0.1, 0)])
        s.shake(.nod, by: 7, beat: 5, lands + 0.3, lands + 0.6)
        s.jump(at: 3.46, height: 24, air: 0.3)
        s.beam(3.36, 3.96)
        s.props = { t, pose, reach in
            let mouth = pose.bite(reach), k = ramp(t, 0, grabs)
            var all: [Prop] = []
            if t < pops {
                all.append(Prop(
                    kind: .balloon, at: mix(CGPoint(x: 260 + 14 * sin(t * 6), y: 60), CGPoint(x: mouth.x, y: mouth.y + 4), k), size: 1.25 + 0.06 * ramp(t, pops - 0.3, pops),
                    turn: 8 * sin(t * 2.6)))
            }
            all += burst(.spark, 9, at: pops, from: CGPoint(x: 140, y: -140), now: t, speed: 300, lasts: 0.5)
            all += burst(.scrap, 9, at: pops, from: CGPoint(x: 140, y: -140), now: t, speed: 210, up: 0.7, fall: 420, lasts: 1.1, size: 1.1, salt: 4)
            return all + puffs(landing: lands, now: t, size: 1.1)
        }
        return s
    }

    /// A butterfly takes a rest on his nose. He does not breathe.
    static func butterfly() -> Script {
        var s = Script(length: 4.1, still: 1.9)
        let sits = 1.25, leaves = 2.45
        s.move(.lookX, [(0, 6), (0.5, 8), (0.9, -5), (sits, 0), (leaves, 0), (leaves + 0.3, 6), (2.95, 8), (3.3, 0)])
        s.move(.lookY, [(0, -5), (0.9, -7), (sits, 4), (leaves, 4), (leaves + 0.3, -6), (3.1, -7), (3.4, 0)])
        s.move(.nod, [(0, -4), (0.9, -8), (sits, 3), (leaves, 3), (leaves + 0.3, -9), (3.1, -9), (3.4, 0)])
        s.move(.squash, [(sits - 0.2, 0), (sits + 0.2, -0.06), (leaves, -0.07), (leaves + 0.25, 0.06), (leaves + 0.5, 0)])
        s.move(.crouch, [(sits - 0.1, 0), (sits + 0.2, -4), (leaves, -4), (leaves + 0.25, 4), (leaves + 0.5, 0)])
        s.shake(.tail, by: 12, beat: 6, 1.6, leaves)
        s.hold(.blush, 0.5, sits, leaves, in: 0.6)
        s.hold(.eyes, -0.12, sits, leaves)
        // One little hop after it.
        s.jump(at: 3.12, height: 34, air: 0.36)
        s.beam(3.4, 4.06)
        let x = Track([(0, 330), (0.35, 210), (0.7, 60), (1.0, 110), (sits, 151)]), y = Track([(0, 20), (0.35, 60), (0.7, 0), (1.0, 40), (sits, 112)])
        let awayX = Track([(leaves, 0), (2.8, 70), (3.1, 40), (3.5, 150), (4.0, 330)]), awayY = Track([(leaves, 0), (2.8, -70), (3.1, -120), (3.5, -100), (4.0, -210)])
        s.props = { t, pose, reach in
            let nose = pose.nose(reach), at: CGPoint
            if t < leaves {
                let k = ramp(t, sits - 0.3, sits)
                at = mix(CGPoint(x: x.value(at: t), y: y.value(at: t)), CGPoint(x: nose.x, y: nose.y - 8), k)
            } else {
                guard t < 4.0 else { return [] }
                at = CGPoint(x: nose.x + awayX.value(at: t), y: nose.y - 8 + awayY.value(at: t))
            }
            let isSitting = t > sits && t < leaves
            return [Prop(
                kind: .butterfly, at: CGPoint(x: at.x, y: at.y + (isSitting ? 0 : 5 * sin(t * 15))), size: 1.6, turn: isSitting ? 0 : 14 * sin(t * 7),
                width: 0.6 + 0.4 * cos(2 * .pi * (isSitting ? 1.6 : 7) * t))]
        }
        return s
    }

    /// An apple on the head. Well then: lunch.
    static func apple() -> Script {
        var s = Script(length: 4.0, still: 1.75)
        let bonk = 0.5, ground = 0.92, second = 1.2, bite = 1.86, gone = 2.5
        s.thud(at: bonk, 0.8)
        s.move(.eyes, [(bonk - 0.02, 0), (bonk + 0.06, -1), (bonk + 0.3, -1), (bonk + 0.42, 0)])
        s.move(.lookX, [(0.8, 0), (1.0, 8), (bite, 7), (gone, 0)])
        s.move(.lookY, [(0.8, 0), (1.0, 5), (bite, 5), (gone, 0)])
        // Down to it.
        s.move(.lean, [(1.15, 0), (1.5, 9), (gone, 9), (gone + 0.25, 0)])
        s.move(.headX, [(1.15, 0), (1.5, 12), (gone, 12), (gone + 0.25, 0)])
        s.move(.headY, [(1.15, 0), (1.5, 16), (gone, 16), (gone + 0.25, 0)])
        s.move(.crouch, [(1.15, 0), (1.5, 10), (gone, 10), (gone + 0.25, 0)])
        s.move(.x, [(1.05, 0), (1.45, 22), (gone + 0.1, 22), (gone + 0.5, 0)])
        s.trot(1.05, 1.5, beat: 3.4, strength: 0.6)
        // Two bites.
        s.move(.mouth, [(1.5, 0), (bite - 0.1, 0.9), (bite, 0), (bite + 0.3, 0), (gone - 0.12, 1), (gone, 0)])
        s.shake(.nod, by: 5, beat: 5, bite, bite + 0.34)
        // With full cheeks.
        s.hold(.blush, 0.8, gone, 3.2)
        s.shake(.headY, by: 3.4, beat: 4.5, gone + 0.12, 3.2)
        s.shake(.squash, by: 0.03, beat: 4.5, gone + 0.12, 3.2, phase: 0.5)
        s.move(.eyes, [(gone + 0.2, 0), (gone + 0.3, -1), (3.86, -1), (3.98, 0)])
        s.move(.mouth, [(3.3, 0), (3.44, 0.7), (3.84, 0.6), (3.98, 0)])
        s.shake(.tail, by: 18, beat: 3, gone, 3.7)
        s.props = { t, pose, reach in
            guard t < gone else { return burst(.scrap, 5, at: gone, from: CGPoint(x: 200, y: 200), now: t, speed: 130, lasts: 0.4, size: 0.45, salt: 3) }
            let top = pose.crown(reach), at: CGPoint
            if t < bonk {
                at = CGPoint(x: top.x + 4, y: top.y - 14 - 420 * (1 - pow(t / bonk, 2)))
            } else if t < ground {
                let u = (t - bonk) / (ground - bonk)
                at = CGPoint(x: 144 + 72 * u, y: 46 + 160 * u * u - 90 * u * (1 - u))
            } else {
                at = CGPoint(x: 216 + 12 * ramp(t, ground, second + 0.2), y: 204 - 26 * arc(t, ground, second))
            }
            return [Prop(kind: t < bite ? .apple : .core, at: at, size: 1.25, turn: 300 * ramp(t, bonk, second + 0.2) + 60)]
                + burst(.spark, 6, at: bonk, from: top, now: t, speed: 190, lasts: 0.45, size: 0.8)
                + burst(.scrap, 5, at: bite, from: CGPoint(x: 214, y: 196), now: t, speed: 130, lasts: 0.4, size: 0.45)
        }
        return s
    }

    /// In on a board, a jump with it, and off. The board goes on alone.
    static func skate() -> Script {
        var s = Script(length: 3.5, still: 2.2)
        let pops = 0.95, air = 0.62, lands = pops + air, off = 2.15, down = 2.5, deck = 30.0
        s.move(.edge, [(0, -1), (pops, -0.34), (lands, -0.13), (off, 0)], flying: true)
        s.move(.y, [(0, deck), (off, deck), (off + 0.14, deck + 22), (down, 0)])
        s.jump(at: pops, height: 120, air: air, windup: 0.3, tuck: 1.4)
        // Low, like one who knows how.
        s.move(.lean, [(0, 9), (0.5, 6), (pops - 0.1, -12), (pops + 0.1, -14), (lands, 4), (off, 0)])
        s.move(.crouch, [(0, 7), (0.6, 9), (pops, 0), (lands, 0), (lands + 0.1, 9), (off, 0)])
        s.shake(.sway, by: 3, beat: 2.4, 0, pops)
        s.move(.squash, [(0, 0.04), (pops - 0.3, 0.03), (pops - 0.2, 0)])
        s.thud(at: down, 0.7)
        s.move(.lookX, [(2.1, 0), (2.3, 8), (2.6, 8), (2.7, 0)])
        s.beam(2.9, 3.46)
        s.move(.mouth, [(pops, 0), (pops + 0.12, 0.7), (lands, 0.5), (lands + 0.2, 0)])
        s.jump(at: 3.06, height: 18, air: 0.26, windup: 0.1)
        let way = Track([(0, -1), (pops, -0.34), (lands, -0.13), (off, 0), (3.1, 1.1)], flying: true)
        s.props = { t, pose, reach in
            let up = 104 * arc(t, pops, lands)
            return [Prop(
                kind: .board, at: CGPoint(x: 100 + way.value(at: t) * reach, y: floor + 2 - up), size: 1.05, turn: -16 * arc(t, pops - 0.12, pops + 0.2) + 360 * ramp(t, pops + 0.06, lands - 0.08),
                opacity: 1 - ramp(t, 3.0, 3.1))]
                + burst(.spark, 8, at: lands, from: CGPoint(x: 60, y: floor - 6), now: t, speed: 170, lasts: 0.4, size: 0.7) + puffs(landing: down, 3, now: t, size: 0.8)
        }
        return s
    }

    /// Down on a trampoline, up, over, and up out of the picture.
    static func trampoline() -> Script {
        var s = Script(length: 4.1, still: 1.72)
        let mat = 38.0, hits = [0.36, 0.98, 1.76, 2.92], highs = [70.0, 150, 330]
        s.move(.y, [(0, 420), (0.18, 260), (hits[0], mat)], flying: true)
        for i in 0..<3 {
            let a = hits[i], b = hits[i + 1]
            s.move(.y, (0...16).map { k in
                let u = Double(k) / 16
                return (a + u * (b - a), 4 * highs[i] * u * (1 - u))
            }, flying: true)
        }
        s.move(.y, [(hits[3], 0), (hits[3] + 0.16, 40), (hits[3] + 0.4, -mat)], flying: true)
        // The mat gives way under him.
        let press = Track([(0, 0), (hits[0], 0), (hits[0] + 0.07, 0.6), (hits[0] + 0.18, -0.2), (hits[0] + 0.3, 0), (hits[1], 0), (hits[1] + 0.07, 0.8), (hits[1] + 0.18, -0.3), (hits[1] + 0.34, 0), (hits[2], 0), (hits[2] + 0.07, 1), (hits[2] + 0.18, -0.4), (hits[2] + 0.4, 0), (hits[3], 0), (hits[3] + 0.07, 0.7), (hits[3] + 0.2, -0.2), (hits[3] + 0.36, 0)])
        for (i, hit) in hits.enumerated() {
            s.move(.squash, [(hit - 0.05, 0), (hit + 0.05, 0.14), (hit + 0.16, -0.1), (hit + 0.34, 0)])
            s.move(.crouch, [(hit - 0.04, 0), (hit + 0.06, 10 + 2 * Double(i)), (hit + 0.18, 0)])
        }
        for i in 0..<3 {
            s.hold(.footY(0), 9, hits[i] + 0.1, hits[i + 1] - 0.24)
            s.hold(.footY(3), 14, hits[i] + 0.1, hits[i + 1] - 0.24)
            s.hold(.footX(3), 14, hits[i] + 0.1, hits[i + 1] - 0.24)
            s.hold(.footX(2), -14, hits[i] + 0.1, hits[i + 1] - 0.24)
        }
        // Once over.
        s.move(.spin, [(hits[1] + 0.1, 0), (hits[2] - 0.36, 190), (hits[2] - 0.08, 360), (hits[2] - 0.08, 0)])
        s.move(.mouth, [(hits[0], 0), (hits[1], 0.7), (hits[3], 0.9), (3.3, 0.2), (3.4, 0)])
        s.thud(at: hits[3] + 0.4, 0.7)
        s.beam(3.44, 4.06)
        s.props = { t, _, _ in
            let gone = 1 - ramp(t, 3.5, 3.9)
            return [Prop(kind: .trampoline, at: CGPoint(x: 110, y: floor), turn: press.value(at: t), opacity: gone, isBehind: true)]
                + burst(.spark, 9, at: hits[2] + 0.02, from: CGPoint(x: 112, y: 190), now: t, speed: 240, lasts: 0.6, isBehind: true) + puffs(landing: hits[3] + 0.4, now: t)
        }
        return s
    }

    /// As in the circus: in on a ball that is larger than he is brave.
    static func circus() -> Script {
        var s = Script(length: 4.0, still: 1.5)
        let top = 92.0, stops = 1.5, leaps = 2.5, lands = 3.02
        s.move(.edge, [(0, -1), (0.9, -0.2), (stops, 0)], flying: true)
        s.move(.y, [(0, top), (leaps, top), (leaps + 0.2, top + 60), (lands, 0)])
        s.trot(0, stops + 0.1, beat: 3.4, strength: 0.8)
        // It will not stand still.
        s.shake(.lean, by: 9, beat: 1.1, 0.5, leaps - 0.1)
        s.shake(.sway, by: 8, beat: 1.1, 0.5, leaps - 0.1, phase: 0.4)
        s.shake(.nod, by: 8, beat: 1.1, 0.5, leaps - 0.1, phase: 0.6)
        s.shake(.tail, by: 24, beat: 2.2, 0.5, leaps)
        for i in 0..<4 { s.move(.footX(i), [(0, [14.0, -14, 16, -12][i]), (leaps, [14.0, -14, 16, -12][i]), (leaps + 0.2, 0)]) }
        s.trot(stops, leaps - 0.1, beat: 2.2, strength: 0.4)
        s.move(.mouth, [(1.5, 0), (1.7, 0.5), (2.2, 0.5), (2.4, 0)])
        s.move(.spin, [(leaps + 0.06, 0), (lands - 0.24, 200), (lands - 0.04, 360), (lands - 0.04, 0)])
        s.move(.crouch, [(leaps - 0.2, 0), (leaps - 0.03, 12), (leaps + 0.08, 0)])
        s.thud(at: lands)
        s.beam(lands + 0.2, 3.96)
        s.move(.nod, [(3.36, 0), (3.52, 13), (3.7, 12), (3.9, 0)])
        s.move(.lean, [(3.36, 0), (3.52, 8), (3.7, 8), (3.9, 0)])
        let way = Track([(0, -1), (0.9, -0.2), (stops, 0), (leaps, 0), (3.6, 1.1)], flying: true)
        s.props = { t, pose, reach in
            let x = 100 + way.value(at: t) * reach + (t < leaps ? pose[.sway] * 0.8 : 0)
            return [Prop(kind: .ball, at: CGPoint(x: x, y: floor - 48), size: 2.45, turn: (x - 100) / 49 * 57.3, isBehind: t > leaps + 0.1)] + puffs(landing: lands, now: t)
                + burst(.spark, 10, at: lands + 0.04, from: CGPoint(x: 112, y: 90), now: t, speed: 300, lasts: 0.8, isBehind: true)
        }
        return s
    }

    /// Three embers of his own, kept in the air with the front hooves.
    static func juggle() -> Script {
        var s = Script(length: 4.0, still: 1.7)
        let up = 0.5, down = 3.0
        s.jump(at: 0.16, height: 16, air: 0.2, windup: 0.12)
        s.upright(up, down)
        for (i, phase) in [(1, 0.0), (3, 0.5)] {
            s.shake(.footY(i), by: 9, beat: 2.4, up + 0.2, down, phase: phase)
            s.shake(.footX(i), by: 7, beat: 2.4, up + 0.2, down, phase: phase + 0.25)
        }
        s.shake(.lookX, by: 5, beat: 1.2, up + 0.2, down)
        s.hold(.lookY, -5, up + 0.1, down)
        s.shake(.sway, by: 3, beat: 1.2, up + 0.2, down)
        s.shake(.tail, by: 14, beat: 2.4, up, down)
        s.move(.flame, [(up, 0), (up + 0.3, -0.2), (down + 0.1, -0.2), (down + 0.34, 0.5), (down + 0.7, 0)])
        s.move(.glow, [(down + 0.1, 0), (down + 0.3, 0.8), (down + 0.9, 0)])
        s.beam(down + 0.3, 3.96)
        s.props = { t, pose, reach in
            let crown = pose.crown(reach)
            var all: [Prop] = []
            if t > up, t < down + 0.26 {
                let grows = ramp(t, up, up + 0.3), home = ramp(t, down, down + 0.22)
                for i in 0..<3 {
                    let u = ((t - up) * 0.8 + Double(i) / 3).truncatingRemainder(dividingBy: 1), back = u > 0.72
                    // A high way over, a short way back.
                    let v = back ? (u - 0.72) / 0.28 : u / 0.72
                    let air = CGPoint(x: 196 + (back ? 42 - 84 * v : -42 + 84 * v), y: 104 - (back ? -10 * 4 * v * (1 - v) : 150 * 4 * v * (1 - v)))
                    all.append(Prop(kind: .wisp, at: mix(air, crown, home), size: 1.7 * grows, turn: 10 * sin(t * 9 + Double(i))))
                }
            }
            return all + burst(.spark, 14, at: down + 0.2, from: CGPoint(x: 134, y: 46), now: t, speed: 300, lasts: 0.8, isBehind: true)
        }
        return s
    }

    /// With a rope: four times, and the last ones quicker.
    static func rope() -> Script {
        var s = Script(length: 3.6, still: 1.18)
        // When it passes under him.
        let under = [0.62, 1.14, 1.64, 2.04, 2.36, 2.66]
        for (i, at) in under.enumerated() {
            let air = i < 3 ? 0.32 : 0.24
            s.jump(at: at - air / 2, height: i < 3 ? 40 : 28, air: air, windup: 0.1, tuck: 0.7)
        }
        s.move(.lookY, [(0.1, 0), (0.3, -4), (2.6, -2), (2.8, 0)])
        s.hold(.mouth, 0.5, 0.9, 2.7)
        s.hold(.blush, 0.6, 1.4, 2.9, in: 0.8)
        s.beam(2.92, 3.56)
        s.sit(2.86, 3.24)
        let turn = Track([(0.1, 0)] + under.enumerated().map { ($1, 0.5 + Double($0)) } + [(3.0, 6.1)])
        s.props = { t, _, _ in
            let a = 2 * .pi * (turn.value(at: t) + 0.5), seen = ramp(t, 0.05, 0.25) * (1 - ramp(t, 2.9, 3.15))
            // Down it goes in front of him, up behind.
            return [Prop(kind: .rope, at: CGPoint(x: 112, y: 188), size: 1, turn: cos(a) > 0 ? 1.02 * cos(a) : 2 * cos(a), opacity: seen, isBehind: sin(a) > 0)]
                + under.flatMap { at in puffs(2, at: at + 0.15, over: 0.04, now: t, side: 1, size: 0.5) { _ in CGPoint(x: 160, y: floor) } }
        }
        return s
    }
}
