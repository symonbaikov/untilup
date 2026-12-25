import CoreGraphics
import Foundation

/// Loud things: a fair, a kitchen, a night with fireworks.
extension Story {
    /// Soap bubbles. He gets them all, and the last one gets him.
    static func bubbles() -> Script {
        var s = Script(length: 4.0, still: 1.3)
        let pops: [(Double, Double, Double)] = [(0.86, 40, 74), (1.6, -34, 90), (2.34, 30, 60)], last = 3.0
        for (time, x, high) in pops {
            s.jump(at: time - 0.17, height: high, air: 0.4, windup: 0.16)
            s.move(.x, [(time - 0.2, 0), (time + 0.05, x), (time + 0.5, 0)])
            s.move(.lookY, [(time - 0.45, 0), (time - 0.25, -7), (time, 0)])
        }
        s.move(.lookY, [(2.62, 0), (last - 0.04, 5), (last + 0.1, 0)])
        s.move(.eyes, [(last - 0.02, 0), (last + 0.05, -1), (last + 0.4, -1), (last + 0.5, 0)])
        s.move(.nod, [(last, 0), (last + 0.08, -9), (last + 0.26, 5), (last + 0.42, 0)])
        s.cheer(3.5, 3.96)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            for (i, pop) in pops.enumerated() {
                let place = at(146 + pop.1, 62 - pop.2), u: Double = pop.0 - t
                if u > 0 { all.append(item(.bubble, Double(place.x) + 70 * u + 9 * sin(t * 4 + Double(i)), Double(place.y) - 46 * u, 1.7 + 0.3 * Double(i), seen: ramp(t, 0, 0.3))) }
                all += burst(.drop, 8, at: pop.0, from: place, now: t, speed: 170, up: 0.8, lasts: 0.45, size: 0.7, salt: i)
            }
            let nose = pose.nose(reach)
            if t > 1.8, t < last {
                let k = ramp(t, 1.8, 2.8)
                all.append(item(.bubble, Double(nose.x) + 130 * (1 - k), Double(nose.y) - 24 - 150 * (1 - k), 1.6, seen: ramp(t, 1.8, 2)))
            }
            return all + burst(.drop, 9, at: last, from: nose, now: t, speed: 170, up: 0.8, lasts: 0.5, size: 0.7, salt: 9)
        }
        return s
    }

    /// Out of a cannon, over himself, and on his feet.
    static func cannon() -> Script {
        var s = Script(length: 3.7, still: 2.4)
        let bang = 0.72, lands = 1.66
        s.move(.x, [(0, -190), (bang, -190), (lands, 0)], flying: false)
        s.move(.near, [(0, -0.9), (bang, -0.9), (bang + 0.16, -0.1), (lands, 0)])
        s.move(.y, [(0, 40), (bang, 40), (bang + 0.1, 76), (1.12, 190), (lands - 0.12, 60), (lands, 0)])
        s.move(.spin, [(bang, 0), (lands - 0.05, 720), (lands - 0.05, 0)])
        s.tuck(bang - 0.2, lands - 0.14)
        s.thud(at: lands, 1.1)
        s.dizzy(lands + 0.35, 2.5)
        s.shiver(2.5, 2.9)
        s.cheer(3.0, 3.66)
        s.props = { t, pose, reach in
            let kick = 14 * arc(t, bang, bang + 0.3), shakes = t < bang ? 2 * sin(t * 60) * ramp(t, 0.2, bang) : 0
            var all = [item(.cannon, -70 - kick + shakes, floor + 4, 1.05, seen: 1 - ramp(t, 2.7, 3.2))]
            if t < bang { all.append(item(.ember, -104 + 6 * t, 160, 0.9 + 0.2 * sin(t * 30))) }
            for i in 0..<3 { all += puffs(4, at: bang + 0.03 * Double(i), over: 0.12, now: t, side: 2.2, size: 1.6) { _ in at(0, 150 - 14 * Double(i)) } }
            all += burst(.spark, 12, at: bang, from: at(0, 140), now: t, speed: 330, lasts: 0.6, side: 0.8)
            return all + stars(lands + 0.3, 2.55, pose, reach, now: t) + puffs(landing: lands, now: t, size: 1.2)
        }
        return s
    }

    /// Through a ring of fire. For a fire boar that is not much.
    static func ring() -> Script {
        var s = Script(length: 3.7, still: 2.9)
        let leap = 0.62, air = 0.64, lands = 1.26, pans = 1.7, over = 2.4, far = 150.0
        s.move(.edge, [(0, -1), (leap, -0.06), (leap + 0.1, 0)], flying: true)
        s.move(.x, [(0, -60), (leap, -84), (lands, far), (pans, far), (over, 0)])
        s.gallop(0, leap, beat: 4)
        s.jump(at: leap, height: 66, air: air, windup: 0.14, tuck: 1.9)
        s.move(.flame, [(leap + 0.2, 0), (leap + 0.36, 0.6), (over, 0.4), (3.2, 0)])
        s.trot(pans, over, beat: 3, strength: 0.6)
        s.move(.lookX, [(lands + 0.1, 0), (lands + 0.26, -8), (over, -8), (over + 0.2, 0)])
        s.content(2.6, 3.66)
        s.props = { t, _, _ in
            let x = 146 - far * ramp(t, pans, over), seen = 1 - ramp(t, 2.9, 3.4), live = 1 + 0.02 * sin(t * 22)
            return [item(.ringBack, x, 104, 1.12 * live, seen: seen, far: true), item(.ringFront, x, 104, 1.12 * live, seen: seen), item(.post, x, floor + 4, 0.2, seen: 0, far: true)]
                + burst(.ember, 12, at: leap + 0.34, from: at(150, 104), now: t, speed: 260, lasts: 0.7, size: 0.8, side: 0.5) + puffs(landing: lands, at: 104 + far, now: t)
        }
        return s
    }

    /// He is the ball. All ten? All of them.
    static func bowling() -> Script {
        var s = Script(length: 3.9, still: 2.9)
        let hits = 0.8, opens = 1.12
        s.move(.edge, [(0, -1), (hits, -0.06), (opens, 0)], flying: true)
        s.move(.spin, [(0, 0), (hits, 660), (opens, 720), (opens, 0)], flying: true)
        s.tuck(-0.2, opens - 0.08)
        s.move(.y, [(0, 4), (opens - 0.1, 4), (opens, 0)])
        s.move(.flame, [(0, -0.4), (opens, -0.4), (opens + 0.3, 0)])
        s.move(.eyes, [(0, -1), (opens, -1), (opens + 0.14, 0)])
        s.thud(at: opens, 0.7)
        // One is left. He looks at it, and it falls.
        let falls = 2.36
        s.move(.lookX, [(1.3, 0), (1.5, 8), (falls + 0.3, 8), (falls + 0.5, 0)])
        s.move(.headX, [(1.4, 0), (1.7, 10), (falls, 10), (falls + 0.2, 0)])
        s.move(.mouth, [(1.9, 0), (2.1, 0.5), (falls, 0.3), (falls + 0.1, 0)])
        s.move(.squash, [(1.7, 0), (2.06, -0.08), (2.2, 0.05), (falls, 0)])
        s.cheer(2.8, 3.84, height: 44)
        s.props = { t, _, _ in
            var all: [Prop] = []
            for i in 0..<6 {
                let a: Double = t - hits - 0.02 * Double(i), x = 178 + 19 * Double(i), up = 260 + 170 * chance(i, 1), side = (chance(i, 2) - 0.3) * 330
                if a < 0 { all.append(item(.pin, x, floor + (i % 2 == 0 ? 2 : -5), 1.15, far: i % 2 == 1)); continue }
                guard a < 1.3 else { continue }
                all.append(item(.pin, x + side * a, min(floor, floor - up * a + 420 * a * a), 1.15, turn: (chance(i, 3) - 0.4) * 900 * a, seen: 1 - ramp(a, 0.9, 1.3), far: i % 2 == 1))
            }
            let tips: Double = 9 * sin((t - hits) * 7) * (t > hits ? 1 - 0.4 * ramp(t, 1, 2.2) : 0), down = 84 * ramp(t, falls - 0.16, falls + 0.14)
            all.append(item(.pin, 258, floor, 1.25, turn: down > 0 ? tips + down : tips, seen: 1 - ramp(t, 3.2, 3.6)))
            return all + burst(.spark, 9, at: hits, from: at(180, 170), now: t, speed: 280, lasts: 0.5) + puffs(landing: falls + 0.1, at: 262, 2, now: t, size: 0.6)
        }
        return s
    }

    /// Two drums, and he knows only one piece.
    static func drums() -> Script {
        var s = Script(length: 4.0, still: 1.9)
        let up = 0.42, down = 3.1
        s.upright(up, down)
        s.move(.x, [(0.1, 0), (0.42, -34), (down, -34), (down + 0.36, 0)])
        let hits: [(Double, Int)] = [(0.8, 3), (1.05, 1), (1.3, 3), (1.42, 1), (1.55, 3), (1.86, 1), (2.1, 3), (2.24, 1), (2.36, 3), (2.48, 1), (2.6, 3), (2.86, 1), (2.88, 3)]
        for (time, foot) in hits {
            s.move(.footY(foot), [(time - 0.11, 0), (time - 0.05, 18), (time + 0.02, -8), (time + 0.1, 0)])
            s.move(.nod, [(time - 0.06, 0), (time + 0.02, 5), (time + 0.1, 0)])
        }
        s.shake(.tail, by: 18, beat: 4, up, down)
        s.move(.eyes, [(1.8, 0), (1.94, -1), (2.9, -1), (3.0, 0)])
        s.hold(.mouth, 0.5, 1.8, 2.9)
        s.cheer(3.42, 3.96)
        s.props = { t, _, _ in
            let gone = seen(t, 0.05, 3.5)
            var all: [Prop] = []
            for (k, foot) in [1, 3].enumerated() {
                let press = hits.map { $0.1 == foot ? arc(t, $0.0 - 0.02, $0.0 + 0.12) : 0 }.max() ?? 0
                all.append(item(.drum, k == 0 ? 186 : 132, floor + (k == 0 ? -2 : 5) + 3 * press, 1.02, turn: (k == 0 ? 6 : -4) * press, seen: gone))
            }
            for (i, hit) in hits.enumerated() {
                let a: Double = t - hit.0
                guard a > 0, a < 0.8, i % 2 == 0 else { continue }
                all.append(item(.note, 180 + 26 * Double(i % 4) + 20 * a, 120 - 150 * a, 1.05, turn: 12 * sin(a * 8), seen: 1 - ramp(a, 0.4, 0.8), far: true))
            }
            return all + burst(.spark, 12, at: 2.88, from: at(160, 160), now: t, speed: 320, lasts: 0.6)
        }
        return s
    }

    /// A present, and what is in it moves.
    static func gift() -> Script {
        var s = Script(length: 3.7, still: 2.5)
        let opens = 1.36, lands = 1.96
        s.move(.near, [(0, -0.999), (opens, -0.999), (opens + 0.2, 0), (lands, 0.1), (2.5, 0)])
        s.move(.y, [(0, 20), (opens, 20), (opens + 0.2, 170), (opens + 0.36, 176), (lands, 0)])
        s.move(.squash, [(opens, 0), (opens + 0.12, -0.14), (opens + 0.4, 0)])
        s.tuck(opens + 0.1, lands - 0.14)
        s.thud(at: lands)
        s.move(.mouth, [(opens, 0), (opens + 0.14, 1), (lands, 0.8), (lands + 0.2, 0)])
        s.cheer(2.4, 3.64, height: 34)
        s.nods(3.0, 2)
        s.props = { t, _, _ in
            let hop = 24 * arc(t, 0.3, 0.5) + 30 * arc(t, 0.74, 0.96), shakes = 7 * sin(t * 34) * (arc(t, 0.2, 0.6) + arc(t, 0.7, 1.04) + arc(t, 1.1, opens + 0.1))
            let seen = 1 - ramp(t, 2.5, 3.0)
            var all = [item(t < opens ? .gift : .giftOpen, 112, floor + 4 - hop, 1.1, turn: shakes, seen: seen, far: t > opens + 0.3)]
            all += burst(.spark, 18, at: opens, from: at(112, 90), now: t, speed: 420, lasts: 1, size: 1.1)
            for (i, kind) in [Prop.Kind.scrap, .leaf, .lock].enumerated() { all += burst(kind, 9, at: opens, from: at(112, 90), now: t, speed: 380, fall: 460, lasts: 1.2, salt: 5 * i + 2) }
            return all + puffs(landing: lands, now: t)
        }
        return s
    }

    /// Corn falls into the fire on his head. What happens then is known.
    static func popcorn() -> Script {
        var s = Script(length: 4.1, still: 2.2)
        let first = 1.2, catches = 3.0
        s.move(.lookY, [(0.1, 0), (0.3, -7), (1.0, -7), (1.2, 0), (2.5, 0), (2.7, -7), (catches, 0)])
        for i in 0..<9 {
            let time = first + 0.05 + 0.15 * Double(i), k = i % 2 == 0 ? 1.0 : -1
            s.move(.nod, [(time, 0), (time + 0.05, 5 * k), (time + 0.13, 0)])
            s.move(.squash, [(time, 0), (time + 0.05, 0.05), (time + 0.13, 0)])
        }
        s.move(.flame, [(0.9, 0), (1.2, 0.4), (2.5, 0.4), (2.8, 0)])
        s.move(.mouth, [(2.6, 0), (catches - 0.05, 1), (catches + 0.05, 0)])
        s.jump(at: catches - 0.2, height: 32, air: 0.36, windup: 0.12)
        s.shake(.headY, by: 3, beat: 5, 3.2, 3.6)
        s.beam(3.3, 4.06)
        s.props = { t, pose, reach in
            let top = pose.crown(reach), bite = pose.bite(reach)
            var all: [Prop] = []
            for i in 0..<9 {
                let falls: Double = t - 0.12 - 0.07 * Double(i), x = 104 + 9 * Double(i)
                if falls > 0, falls < 0.55 { all.append(item(.kernel, x, Double(top.y) + 6 - 400 * (1 - pow(falls / 0.55, 2)), 1.1, turn: 400 * falls)) }
                for k in 0..<2 {
                    let a: Double = t - first - 0.075 * Double(2 * i + k), side = (chance(i, 4 + k) - 0.5) * 520
                    guard a > 0, a < 1.05 else { continue }
                    all.append(item(.popcorn, 140 + side * a, 40 - (330 + 130 * chance(i, 6 + k)) * a + 430 * a * a, 1.15 * ramp(a, -0.05, 0.06), turn: 300 * a, seen: 1 - ramp(a, 0.75, 1.05), far: k == 0))
                }
            }
            if t > 2.5, t < catches { all.append(item(.popcorn, Double(bite.x), Double(bite.y) - 260 * (1 - pow((t - 2.5) / (catches - 2.5), 2)), 1.5, turn: 200 * t)) }
            return all
        }
        return s
    }

    /// A marshmallow over his own fire. Golden, please.
    static func toast() -> Script {
        var s = Script(length: 4.1, still: 1.7)
        let eats = 2.5
        s.sit(0.1, 2.2)
        s.hold(.lookY, -7, 0.3, 2.1)
        s.move(.flame, [(0.3, 0), (0.6, -0.3), (2.0, -0.2), (2.4, 0)])
        s.shake(.lookX, by: 4, beat: 0.8, 0.4, 2.1)
        s.move(.mouth, [(1.5, 0), (1.9, 0.35), (2.2, 0.3), (eats - 0.05, 1), (eats + 0.06, 0)])
        s.jump(at: eats - 0.2, height: 24, air: 0.32, windup: 0.12)
        s.hold(.blush, 0.8, eats, 3.5)
        s.shake(.headY, by: 3.4, beat: 4, eats + 0.14, 3.3)
        s.move(.eyes, [(eats + 0.1, 0), (eats + 0.2, -1), (3.9, -1), (4.04, 0)])
        s.shake(.tail, by: 20, beat: 3, eats, 3.9)
        s.move(.mouth, [(3.3, 0), (3.46, 0.7), (3.9, 0.6), (4.04, 0)])
        s.props = { t, pose, reach in
            guard t < eats else { return burst(.spark, 6, at: eats, from: pose.bite(reach), now: t, speed: 160, lasts: 0.4, size: 0.7) }
            let top = pose.crown(reach), bite = pose.bite(reach), k = ramp(t, 2.12, eats), comes = ramp(t, 0.05, 0.45)
            let place = mix(at(Double(top.x) + 2 - 260 * (1 - comes), Double(top.y) - 66 + 4 * sin(t * 5)), at(Double(bite.x), Double(bite.y)), k)
            // The turn is its colour here.
            var all = [item(.marshmallow, Double(place.x), Double(place.y) - 60 * k * (1 - k), 1.25, turn: ramp(t, 0.7, 2.1), seen: 1)]
            for i in 0..<5 {
                let a: Double = (t * 0.9 + 0.2 * Double(i)).truncatingRemainder(dividingBy: 1)
                all.append(item(.spark, Double(top.x) - 20 + 11 * Double(i), Double(top.y) - 10 - 70 * a, 0.4, seen: (1 - a) * comes * (1 - k)))
            }
            return all
        }
        return s
    }

    /// Three candles. He only has to walk past.
    static func candles() -> Script {
        var s = Script(length: 3.8, still: 2.3)
        s.move(.x, [(0, -150), (0.2, -150), (1.75, 88), (2.0, 88), (2.5, 0)])
        s.move(.edge, [(0, -0.6), (0.4, 0)], flying: true)
        s.trot(0, 1.85, beat: 2.8, strength: 0.9)
        s.trot(2.0, 2.55, beat: 3, strength: 0.6)
        s.move(.turn, [(1.94, 0), (2.08, 1), (2.44, 1), (2.6, 0)])
        s.move(.nod, [(0.3, 0), (0.6, 8), (1.6, 8), (1.85, 0)])
        s.move(.glow, [(2.5, 0), (2.7, 0.7), (3.7, 0)])
        s.content(2.66, 3.74)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            for (i, x) in [20.0, 118, 216].enumerated() {
                let lit = 0.62 + 0.46 * Double(i), gone = 1 - ramp(t, 3.2, 3.7)
                all.append(item(.candle, x, floor - 6, 1.7, seen: gone, far: true))
                if t > lit { all.append(item(.wisp, x, floor - 128, (1.3 + 0.1 * sin(t * 17 + Double(i))) * ramp(t, lit, lit + 0.2), seen: gone, far: true)) }
                all += burst(.spark, 6, at: lit, from: at(x, floor - 126), now: t, speed: 130, lasts: 0.45, size: 0.7, isBehind: true, salt: i)
            }
            return all
        }
        return s
    }

    /// He lights the fuse, ducks, and looks up.
    static func fireworks() -> Script {
        var s = Script(length: 4.1, still: 2.9)
        let lit = 0.74, off = 1.4
        s.move(.x, [(0, -20), (0.3, -20), (0.6, 0), (0.9, 0), (1.14, -46), (2.6, -46), (3.1, 0)])
        s.move(.lean, [(0.4, 0), (0.64, 11), (0.84, 11), (1.0, 0)])
        s.move(.nod, [(0.4, 0), (0.64, 16), (0.84, 16), (1.0, 0)])
        s.trot(0.86, 1.18, beat: 4, strength: 0.7)
        // Low, with the ears down.
        s.hold(.crouch, 14, 1.12, 1.6)
        s.hold(.earLeft, 34, 1.12, 1.62)
        s.hold(.earRight, 34, 1.12, 1.62)
        s.move(.eyes, [(1.12, 0), (1.24, -1), (1.56, -1), (1.68, 0)])
        s.move(.nod, [(1.6, 0), (1.84, -13), (3.0, -13), (3.2, 0)])
        s.move(.lookY, [(1.6, 0), (1.84, -7), (3.0, -7), (3.2, 0)])
        s.move(.mouth, [(1.76, 0), (1.94, 0.7), (3.0, 0.6), (3.12, 0)])
        s.cheer(3.36, 4.06)
        s.props = { t, _, _ in
            var all: [Prop] = []
            let up: Double = t > off ? 900 * pow(t - off, 2) + 60 * (t - off) : 0
            if up < 420 { all.append(item(.firework, 216 + (t > lit ? 1.4 * sin(t * 70) : 0), floor - up, 1.15)) }
            if t > lit, t < off { all.append(item(.spark, 216, floor - 6, 0.8 + 0.4 * sin(t * 50), turn: t * 500)) }
            all += puffs(7, at: off, over: 0.2, now: t, side: -1.4, size: 1.2) { _ in at(214, floor) }
            let places: [(Double, Double, Double)] = [(1.98, 60, -120), (2.3, 210, -90), (2.62, 120, -160)]
            for (i, p) in places.enumerated() {
                all += burst(.spark, 22, at: p.0, from: at(p.1, p.2), now: t, speed: 250, up: 0.2, fall: 170, lasts: 1, size: 1.25, area: CGSize(width: 8, height: 8), spread: 1, isBehind: true, salt: 11 * i)
                all += burst(.spark, 14, at: p.0, from: at(p.1, p.2), now: t, speed: 250, up: 1, fall: 200, lasts: 1, size: 1.1, isBehind: true, salt: 11 * i + 3)
                all += burst(.ember, 12, at: p.0, from: at(p.1, p.2), now: t, speed: 170, up: 0.9, fall: 160, lasts: 0.9, size: 0.8, isBehind: true, salt: 11 * i + 6)
            }
            return all
        }
        return s
    }

    /// In a wheel, faster and faster. And then it does not stop when he does.
    static func wheel() -> Script {
        var s = Script(length: 4.1, still: 1.3)
        let stops = 1.95, round = 2.7
        s.gallop(0.1, stops, beat: 4.4, strength: 0.9)
        s.shake(.x, by: 5, beat: 1.4, 0.2, stops)
        s.hold(.mouth, 0.4, 0.8, stops)
        // Once all the way round with it.
        s.move(.spin, [(stops, 0), (round, -360), (round, 0)])
        s.move(.y, [(stops, 0), (stops + 0.12, 12), (round - 0.1, 12), (round, 0)])
        s.move(.eyes, [(stops, 0), (stops + 0.1, 0), (round - 0.2, -0.4), (round, 0)])
        s.tuck(stops, round - 0.12)
        s.dizzy(round + 0.05, 3.4)
        s.cheer(3.5, 4.06)
        let turn = Track([(0, 0), (0.8, 260), (stops, 1060), (round, 1420), (3.3, 1480)])
        s.props = { t, pose, reach in
            let gone = seen(t, -0.3, 3.8)
            return [item(.wheel, 112, floor - 118, 1.02, turn: -turn.value(at: t), seen: gone, far: true)] + stars(round, 3.45, pose, reach, now: t)
        }
        return s
    }

    /// The alarm rings. He knows what to do with it.
    static func clock() -> Script {
        var s = Script(length: 3.8, still: 2.7)
        let leap = 0.94, lands = 1.4
        s.move(.earLeft, [(0.05, 0), (0.2, 30), (leap, 30), (lands, 0)])
        s.move(.earRight, [(0.05, 0), (0.2, 26), (leap, 26), (lands, 0)])
        s.move(.lookX, [(0.1, 0), (0.3, 8), (leap, 8), (lands, 0)])
        s.move(.lookY, [(0.1, 0), (0.3, 4), (leap, 4), (lands, 0)])
        s.shake(.headX, by: 1.6, beat: 12, 0.1, 0.8)
        s.move(.x, [(0, -52), (leap, -52), (lands, 62), (2.0, 62), (2.5, 0)])
        s.jump(at: leap, height: 118, air: lands - leap, windup: 0.22, tuck: 1.4)
        // He stands on it. Quiet.
        s.move(.y, [(lands - 0.08, 0), (lands, 26), (2.02, 26), (2.12, 40), (2.34, 0)])
        s.move(.lookX, [(1.6, 0), (1.72, -7), (1.86, 7), (2.0, 0)])
        s.content(2.6, 3.76)
        s.props = { t, _, _ in
            let rings = t < lands, shakes = rings ? 7 * sin(t * 70) : 0, hop = rings ? 9 * abs(sin(t * 17)) : 0
            var all = [item(.clock, 176, floor + 2 - hop, rings ? 1.15 : 1.15, turn: shakes, width: rings ? 1 : 1.05, seen: 1 - ramp(t, 2.9, 3.4), far: false)]
            if !rings {
                let flat = 0.45 + 0.55 * ramp(t, 2.0, 2.2)
                all[0].size = 1.15 * flat
                all[0].width = 1.15 / flat * 0.9
            }
            for i in 0..<4 {
                let a: Double = (t * 2.4 + 0.25 * Double(i)).truncatingRemainder(dividingBy: 1)
                if rings { all.append(item(.spark, 176 + (i % 2 == 0 ? 1 : -1) * (40 + 46 * a), 120 - 26 * a - 10 * Double(i / 2), 0.8, seen: 1 - a)) }
            }
            return all + puffs(landing: lands, at: 176, now: t) + burst(.spark, 9, at: lands, from: at(176, 170), now: t, speed: 260, lasts: 0.5)
        }
        return s
    }
}
