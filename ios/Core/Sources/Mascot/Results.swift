import CoreGraphics
import Foundation

/// When something came of it.
extension Story {
    /// The walk is done: the ground goes by under him, and a stone is no trouble.
    static func trot() -> Script {
        var s = Script(length: 3.5, still: 0.8)
        let leap = 1.34, air = 0.46, stop = 2.75
        s.move(.edge, [(0, -1), (0.5, -0.16), (0.8, 0)], flying: true)
        s.trot(0, leap - 0.02, beat: 2.6, strength: 1.35)
        s.trot(leap + air + 0.04, stop + 0.12, beat: 2.6, strength: 1.25)
        s.move(.lookX, [(0.5, 0), (0.75, 6), (leap, 6), (leap + 0.4, 0)])
        s.jump(at: leap, height: 62, air: air, windup: 0.14, tuck: 1.5)
        // Glad about the fresh air.
        s.move(.eyes, [(1.95, 0), (2.05, -1), (2.5, -1), (2.62, 0)])
        s.move(.nod, [(1.9, 0), (2.1, -8), (2.5, -7), (2.75, 0)])
        s.move(.lean, [(stop - 0.05, 0), (stop + 0.12, -5), (stop + 0.3, 2), (stop + 0.46, 0)])
        s.beam(stop + 0.1, 3.46)
        // As fast as his feet go back.
        let way = Track([(0, 0), (2.5, 2.5 * 215), (2.95, 2.5 * 215 + 50)], flying: true)
        s.props = { t, pose, _ in
            // The stone is under him in the middle of the leap.
            let under = way.value(at: leap + air * 0.46), gone = 1 - ramp(t, 2.95, 3.4)
            let things: [(Prop.Kind, Double, Double, Bool)] = [
                (.tuft, -130, 1.1, true), (.tuft, 95, 0.8, false), (.stone, 118 - 118 + under, 1.6, false), (.tuft, 340, 1.2, true),
                (.stone, 440, 0.7, true), (.tuft, 480, 0.9, false), (.tuft, 640, 1.1, true), (.stone, 700, 0.8, false), (.tuft, 810, 1, false),
            ]
            var all = things.compactMap { kind, x, size, isBehind -> Prop? in
                let at = 118 + x - way.value(at: t)
                guard abs(at - 118) < 520 else { return nil }
                return Prop(kind: kind, at: CGPoint(x: at, y: floor + (isBehind ? -4 : 2)), size: size, turn: kind == .tuft ? 4 * sin(t * 6 + x) : 0, opacity: gone, isBehind: isBehind)
            }
            all += puffs(8, at: 0.5, over: 0.8, now: t, side: -2, size: 0.6) { _ in CGPoint(x: 52, y: floor) }
            return all
        }
        return s
    }

    /// An extra set: something heavy falls down, and up it goes.
    static func lift() -> Script {
        var s = Script(length: 3.9, still: 2.2)
        arrive(&s, by: 0.46, at: -50)
        let thud = 0.74, grip = 1.24, high = 1.94, sinks = 2.62, down = 2.9
        s.move(.lookY, [(0.44, 0), (0.6, -6), (thud, 5), (1.0, 4), (high, -4), (sinks, -3), (down, 4), (down + 0.3, 0)])
        s.move(.lookX, [(0.44, 0), (0.6, 6), (1.0, 7), (grip, 3), (high, 0)])
        // It shakes the ground.
        s.move(.y, [(thud, 0), (thud + 0.09, 15), (thud + 0.2, 0)])
        s.move(.squash, [(thud, 0), (thud + 0.08, -0.05), (thud + 0.26, 0.05), (thud + 0.4, 0)])
        s.move(.lean, [(0.98, 0), (grip, 7), (grip + 0.14, 8), (high, -13), (sinks, -12), (down, 6), (down + 0.36, 0)])
        s.move(.crouch, [(0.98, 0), (grip, 9), (grip + 0.16, 12), (high, -9), (sinks, -8), (down, 8), (down + 0.34, -2), (down + 0.48, 0)])
        s.move(.headX, [(0.98, 0), (grip, 10), (high, 5), (sinks, 5), (down, 9), (down + 0.34, 0)])
        s.move(.headY, [(0.98, 0), (grip, 2), (high, -12), (sinks, -11), (down, 2), (down + 0.34, 0)])
        s.move(.nod, [(0.98, 0), (grip, 3), (grip + 0.14, 5), (high, -9), (sinks, -8), (down, 3), (down + 0.34, 0)])
        s.move(.squash, [(grip, 0), (grip + 0.14, 0.05), (high, -0.05), (sinks, -0.04), (down, 0.05), (down + 0.4, 0)])
        for (i, x) in [(0, -14.0), (1, 9), (2, -16), (3, 11)] {
            s.move(.footX(i), [(1.12, 0), (1.26, x), (down + 0.1, x), (down + 0.26, 0)])
            s.move(.footY(i), [(1.12, 0), (1.19, 6), (1.26, 0), (down + 0.1, 0), (down + 0.18, 6), (down + 0.26, 0)])
        }
        s.shake(.sway, by: 1.8, beat: 12, grip + 0.2, sinks)
        s.shake(.headX, by: 1.6, beat: 12, grip + 0.2, sinks, phase: 0.3)
        s.move(.eyes, [(grip + 0.06, 0), (grip + 0.16, -1), (high - 0.06, -1), (high + 0.08, 0)])
        s.move(.mood, [(grip, 0), (grip + 0.1, -0.75), (high - 0.04, -0.75), (high + 0.1, 0)])
        s.move(.blush, [(grip, 0), (high, 0.9), (down, 0.5), (down + 0.5, 0)])
        s.move(.flame, [(grip, 0), (high, 0.5), (sinks, 0.35), (down + 0.3, 0)])
        // Two steps to it, and one hop away.
        s.move(.x, [(0.94, 0), (grip - 0.02, 46), (down + 0.4, 46), (down + 0.74, 24)])
        s.trot(0.94, grip + 0.06, beat: 3.4, strength: 0.7)
        s.jump(at: down + 0.42, height: 28, air: 0.32, windup: 0.16)
        s.beam(down + 0.4, 3.86)
        let drop = Track([(0.46, 420), (thud, 0)], flying: true)
        let held = Track([(grip - 0.02, 0), (grip + 0.14, 1), (down - 0.02, 1), (down + 0.06, 0)])
        let wobble = Track([(thud, 0), (thud + 0.08, 7), (thud + 0.2, -4), (thud + 0.32, 0)])
        s.props = { t, pose, reach in
            guard t > 0.46 else { return [] }
            let k = held.value(at: t), mouth = pose.onHead(CGPoint(x: 151, y: 159), reach: reach)
            let stands = CGPoint(x: 184, y: floor - drop.value(at: t))
            let swing = 4 * sin(2 * .pi * 1.6 * (t - grip)) * k
            var all = [Prop(
                kind: .kettlebell, at: CGPoint(x: stands.x + (mouth.x - swing - stands.x) * k, y: min(floor, stands.y + (mouth.y + 63 - stands.y) * k)),
                size: 1.45, turn: wobble.value(at: t) + swing)]
            for side in [-1.0, 1] {
                all += puffs(4, at: thud, over: 0.05, now: t, side: side, size: 0.9) { _ in CGPoint(x: 184 + 26 * side, y: floor) }
                all += puffs(4, at: down, over: 0.05, now: t, side: side, size: 0.9) { _ in CGPoint(x: 184 + 26 * side, y: floor) }
            }
            return all
        }
        return s
    }

    /// Back after a pause: the flame is small, and one good shake gets it going again.
    static func rekindle() -> Script {
        var s = Script(length: 3.5, still: 2.5)
        let breath = 0.75, shakes = 1.3, lit = 1.86
        s.move(.flame, [(0, -0.6), (breath, -0.6), (shakes, -0.5), (lit - 0.04, -0.58), (lit + 0.16, 0.75), (lit + 0.42, 0.1), (lit + 0.64, 0.24), (lit + 1.1, 0)])
        // Oh, so small?
        s.move(.lookY, [(0.1, 0), (0.3, -7), (0.62, -7), (breath + 0.1, 0)])
        s.move(.lookX, [(0.1, 0), (0.3, -5), (0.62, -5), (breath + 0.1, 0)])
        s.move(.nod, [(0.1, 0), (0.32, -9), (0.6, -8), (breath + 0.05, 0), (shakes - 0.1, -8), (shakes + 0.06, 4), (lit, 6), (lit + 0.14, -12), (lit + 0.5, -4), (lit + 0.8, 0)])
        // A deep breath.
        s.move(.squash, [(breath - 0.05, 0), (shakes - 0.08, -0.11), (shakes + 0.08, 0.06), (lit - 0.02, 0.09), (lit + 0.14, -0.1), (lit + 0.34, 0.03), (lit + 0.5, 0)])
        s.move(.crouch, [(breath, 0), (shakes - 0.08, -5), (shakes + 0.08, 8), (lit - 0.02, 12), (lit + 0.12, -4), (lit + 0.34, 0)])
        s.move(.eyes, [(breath, 0), (breath + 0.16, -1), (shakes, -1), (shakes + 0.08, 0)])
        s.move(.mouth, [(breath + 0.05, 0), (shakes - 0.15, 0.4), (shakes, 0)])
        s.shiver(shakes, lit)
        s.move(.glow, [(lit - 0.02, 0), (lit + 0.12, 1), (lit + 0.95, 0)])
        s.jump(at: 2.52, height: 38, air: 0.38)
        s.beam(lit + 0.12, 3.42)
        s.props = { t, pose, reach in
            burst(.spark, 6, at: shakes + 0.12, from: CGPoint(x: 130, y: 70), now: t, speed: 190, lasts: 0.55, size: 0.6)
                + burst(.spark, 6, at: shakes + 0.32, from: CGPoint(x: 130, y: 70), now: t, speed: 210, lasts: 0.55, size: 0.7, salt: 3)
                + burst(.ember, 9, at: lit + 0.03, from: CGPoint(x: 130, y: 40), now: t, speed: 320, up: 1.1, lasts: 0.9, size: 0.85, spread: 0.8, isBehind: true, salt: 6)
                + burst(.spark, 14, at: lit + 0.03, from: CGPoint(x: 130, y: 40), now: t, speed: 330, lasts: 0.9, size: 0.95, isBehind: true, salt: 9)
        }
        return s
    }

    /// The day counts: a bolt comes down, he snaps it up, and throws it into his mane.
    static func bolt() -> Script {
        var s = Script(length: 3.2, still: 1.62)
        let leap = 0.86, air = 0.5, catches = leap + air * 0.46, toss = 2.05, home = 2.52
        arrive(&s, by: 0.46)
        // He sees it.
        s.move(.lookX, [(0.4, 0), (0.56, 7), (leap, 6), (catches, 0)])
        s.move(.lookY, [(0.4, 0), (0.56, -7), (leap, -6), (catches, 0), (toss, 0), (toss + 0.12, -7), (home, -6), (home + 0.25, 0)])
        s.move(.nod, [(0.4, 0), (0.6, -10), (leap, -9), (leap + 0.15, 0)])
        s.move(.mouth, [(leap, 0), (catches - 0.05, 1), (catches + 0.04, 0.1), (toss, 0.1), (toss + 0.08, 0.5), (home, 0)])
        s.jump(at: leap, height: 62, air: air, windup: 0.24)
        // Proud of it.
        s.trot(leap + air + 0.12, toss - 0.1, beat: 2.7, strength: 0.6)
        s.shake(.nod, by: 5, beat: 2.7, leap + air + 0.12, toss - 0.06)
        s.shake(.tail, by: 18, beat: 3.6, leap + air, toss)
        s.move(.crouch, [(toss - 0.2, 0), (toss - 0.04, 11), (toss + 0.1, -5), (toss + 0.3, 0)])
        s.move(.nod, [(toss - 0.2, 0), (toss - 0.04, 11), (toss + 0.09, -14), (toss + 0.34, -9), (home + 0.05, 2), (home + 0.3, 0)])
        // And it is his.
        s.move(.flame, [(home - 0.02, 0), (home + 0.13, 0.55), (home + 0.34, 0.12), (home + 0.52, 0.22), (home + 0.9, 0)])
        s.move(.glow, [(home - 0.03, 0), (home + 0.08, 1), (home + 0.72, 0)])
        s.move(.squash, [(home - 0.02, 0), (home + 0.08, 0.1), (home + 0.24, -0.05), (home + 0.42, 0)])
        s.beam(home, home + 0.64)
        let fall = Track([(0.3, 400), (catches, 0)], flying: true)
        let side = Track([(0.3, 230), (0.7, 96), (catches, 0)], flying: true)
        let turn = Track([(0.3, -50), (0.7, 20), (catches, 72), (toss, 72), (home, 372)])
        let up = Track([(toss, 0), (toss + 0.27, 100), (home, 0)], flying: true), back = Track([(toss, 0), (home, 1)])
        s.props = { t, pose, reach in
            var all: [Prop] = []
            if t > 0.3, t < home + 0.05 {
                let mouth = pose.onHead(CGPoint(x: 151, y: 160), reach: reach), crown = pose.onHead(CGPoint(x: 134, y: 56), reach: reach)
                let k = back.value(at: t)
                all.append(Prop(
                    kind: .bolt, at: CGPoint(x: mouth.x + (crown.x - mouth.x) * k + side.value(at: t) + 190 * k * (1 - k), y: mouth.y + (crown.y - mouth.y) * k - fall.value(at: t) - up.value(at: t)),
                    size: 1.35, turn: turn.value(at: t) + pose[.nod] * (t > catches && t < toss ? 1 : 0), opacity: 1 - ramp(t, home - 0.03, home + 0.05)))
            }
            all += burst(.spark, 7, at: catches, from: CGPoint(x: 152, y: 96), now: t, speed: 190, lasts: 0.5, size: 0.8)
            all += burst(.spark, 16, at: home, from: CGPoint(x: 134, y: 46), now: t, speed: 330, up: 0.9, lasts: 0.85, isBehind: true, salt: 5)
            return all
        }
        return s
    }

    /// Every break of the day: a lap with a burning trail, a somersault, and fireworks.
    static func perfect() -> Script {
        var s = Script(length: 3.7, still: 2.72)
        let gone = 0.72, back = 1.0, leap = 1.5, air = 0.62, lands = leap + air
        s.move(.edge, [(0, -1), (gone, 1), (gone, -1), (back, -1), (leap, -0.2), (lands, 0)], flying: true)
        s.gallop(0, gone, beat: 4)
        s.gallop(back, leap - 0.02, beat: 4)
        s.move(.flame, [(0, 0.35), (leap, 0.35), (lands, 0.1), (lands + 0.4, 0)])
        s.jump(at: leap, height: 108, air: air, windup: 0.12, tuck: 1.3)
        // Once over, and the feet are down again in time.
        s.move(.spin, [(leap + 0.04, 0), (leap + air * 0.5, 185), (lands - 0.05, 360), (lands - 0.05, 0)])
        s.move(.glow, [(lands, 0), (lands + 0.12, 0.9), (lands + 1.1, 0)])
        s.beam(lands + 0.02, 3.6)
        s.jump(at: 2.74, height: 30, air: 0.34)
        // Where he was, the ground burns for a while.
        let path = Track([(0, -1), (gone, 1)], flying: true)
        s.props = { t, _, reach in
            var all: [Prop] = (0..<46).compactMap { i in
                let at = Double(i) / 45 * gone, age = t - at - 0.05, life = 0.7 + 0.35 * chance(i, 3)
                guard age > 0, age < life else { return nil }
                return Prop(
                    kind: .ember, at: CGPoint(x: 60 + path.value(at: at) * reach + 10 * (chance(i, 4) - 0.5), y: floor - 6),
                    size: (0.8 + 1.7 * pow(chance(i, 5), 2)) * ramp(age, 0, 0.12) * (1 - ramp(age, life * 0.45, life)), turn: 8 * sin(t * 12 + Double(i)), isBehind: i % 3 != 0)
            }
            all += burst(.spark, 20, at: lands + 0.02, from: CGPoint(x: 118, y: 120), now: t, speed: 460, up: 1.1, lasts: 1.2, size: 1.25, spread: 1.1, isBehind: true, salt: 2)
            all += burst(.ember, 10, at: lands + 0.02, from: CGPoint(x: 118, y: 120), now: t, speed: 430, up: 1.15, lasts: 1.1, size: 0.9, isBehind: true, salt: 7)
            all += burst(.spark, 9, at: 2.98, from: CGPoint(x: 10, y: 130), now: t, speed: 260, up: 1.3, lasts: 0.8, size: 0.9, isBehind: true, salt: 12)
            all += burst(.spark, 9, at: 3.08, from: CGPoint(x: 236, y: 120), now: t, speed: 260, up: 1.3, lasts: 0.8, size: 0.9, isBehind: true, salt: 15)
            for side in [-1.0, 1] { all += puffs(4, at: lands, over: 0.05, now: t, side: side) { _ in CGPoint(x: 104 + 60 * side, y: floor) } }
            return all
        }
        return s
    }

    /// A freeze is earned: a snowflake sits down on his nose, and that tickles.
    static func snow() -> Script {
        var s = Script(length: 3.9, still: 1.5)
        let sits = 1.2, breath = 1.62, choo = 2.14
        s.move(.lookY, [(0.05, 0), (0.25, -7), (sits - 0.1, -4), (sits + 0.1, 3), (breath, 3), (breath + 0.2, 0)])
        s.shake(.lookX, by: 7, beat: 1.25, 0.15, sits)
        s.move(.nod, [(0.05, 0), (0.28, -12), (sits - 0.1, -4), (sits + 0.12, 5), (breath, 4), (choo - 0.12, -17), (choo - 0.03, -18), (choo + 0.07, 17), (choo + 0.34, 6), (choo + 0.62, 0)])
        // It tickles.
        s.shake(.headX, by: 1.6, beat: 8, sits + 0.12, breath + 0.06)
        s.move(.eyes, [(breath, 0), (choo - 0.2, -0.55), (choo - 0.05, -1), (choo + 0.24, -1), (choo + 0.36, 0)])
        s.move(.mood, [(breath, 0), (choo - 0.1, -0.7), (choo + 0.24, -0.7), (choo + 0.4, 0)])
        s.move(.mouth, [(breath, 0), (choo - 0.14, 0.7), (choo - 0.02, 0.5), (choo + 0.05, 1), (choo + 0.3, 0)])
        s.move(.headX, [(breath, 0), (choo - 0.05, -10), (choo + 0.07, 13), (choo + 0.4, 0)])
        s.move(.squash, [(breath, 0), (choo - 0.05, -0.09), (choo + 0.08, 0.13), (choo + 0.26, -0.04), (choo + 0.42, 0)])
        s.move(.crouch, [(breath, 0), (choo - 0.05, -4), (choo + 0.08, 13), (choo + 0.3, 0)])
        s.move(.wind, [(choo - 0.03, 0), (choo + 0.07, -30), (choo + 0.34, 9), (choo + 0.6, 0)])
        s.move(.x, [(choo, 0), (choo + 0.12, -12), (choo + 0.5, 0)])
        s.move(.y, [(choo, 0), (choo + 0.08, 11), (choo + 0.18, 0)])
        s.beam(2.86, 3.8)
        s.move(.lookY, [(2.6, 0), (2.8, -4), (3.5, -4), (3.8, 0)])
        s.props = { t, pose, reach in
            var all: [Prop] = []
            if t < choo + 0.05 {
                let nose = pose.onHead(CGPoint(x: 151 + pose[.lookX], y: 119 + pose[.lookY]), reach: reach), k = ramp(t, sits - 0.5, sits), u = min(1, t / sits)
                let air = CGPoint(x: 151 + 100 * (1 - u) + 44 * sin(t * 2 * .pi * 1.25 + 0.4), y: -140 + 255 * u)
                all.append(Prop(kind: .flake, at: CGPoint(x: air.x + (nose.x - air.x) * k, y: air.y + (nose.y - air.y) * k), size: 1.05, turn: 130 * (u - 1), opacity: 1 - ramp(t, choo - 0.01, choo + 0.05)))
            }
            // Out they fly, and down they come, slowly.
            all += (0..<17).compactMap { i in
                let a = t - choo, late = 0.04 * chance(i, 1), life = 1.35 + 0.35 * chance(i, 2), u = a - late
                guard u > 0, u < life else { return nil }
                let angle = (-75 + 150 * (Double(i) + 0.5) / 17) * .pi / 180, far = (120 + 130 * chance(i, 3)) * (1 - exp(-4.5 * u))
                return Prop(
                    kind: .flake, at: CGPoint(x: 160 + far * sin(angle) * 1.15 + 9 * sin(u * 5 + Double(i)), y: 132 - far * cos(angle) + 62 * u * u),
                    size: (0.4 + 0.45 * chance(i, 4)) * ramp(u, 0, 0.1), turn: 160 * (chance(i, 5) - 0.5) * u, opacity: 1 - ramp(u, life * 0.6, life), isBehind: i % 2 == 0)
            }
            return all
        }
        return s
    }

    /// A round number of days: he goes off like a rocket.
    static func rocket() -> Script {
        var s = Script(length: 3.9, still: 2.74)
        let off = 1.06, away = 1.5, back = 1.9, lands = 2.22
        // It builds up.
        s.move(.crouch, [(0.15, 0), (0.5, 8), (off - 0.05, 19), (off + 0.08, -4), (away, 0)])
        s.move(.squash, [(0.15, 0), (0.5, 0.04), (off - 0.05, 0.14), (off + 0.1, -0.19), (away, -0.16), (lands - 0.03, -0.16), (lands + 0.08, 0.3), (lands + 0.24, -0.08), (lands + 0.4, 0.025), (lands + 0.54, 0)])
        s.move(.flame, [(0.15, 0), (0.6, 0.4), (off, 0.85), (away, 0.8), (lands, 0.5), (lands + 0.5, 0)])
        s.move(.glow, [(0.3, 0), (off, 0.8), (away, 0.5), (lands, 0.4), (lands + 0.12, 1), (lands + 1, 0)])
        s.shake(.sway, by: 2.2, beat: 14, 0.3, off + 0.1)
        s.shake(.headX, by: 2.4, beat: 14, 0.45, off + 0.1, phase: 0.3)
        s.shake(.tail, by: 10, beat: 9, 0.3, off + 0.1)
        s.move(.nod, [(0.15, 0), (0.5, 4), (off - 0.04, 9), (off + 0.1, -13), (away, -12), (back, -4), (lands, -4), (lands + 0.1, 13), (lands + 0.32, -3), (lands + 0.5, 0)])
        s.move(.eyes, [(0.62, 0), (0.74, -1), (off - 0.02, -1), (off + 0.08, 0)])
        s.move(.mood, [(0.6, 0), (0.7, -0.75), (off - 0.02, -0.75), (off + 0.08, 0)])
        s.move(.mouth, [(off, 0), (off + 0.1, 0.9), (lands, 0.9), (lands + 0.1, 0.1), (lands + 0.2, 0)])
        s.move(.y, [(off, 0), (off + 0.08, 16), (off + 0.18, 78), (off + 0.3, 235), (away, 620), (away, 620), (back, 620), (back + 0.16, 330), (lands, 0)])
        for (i, x, y) in [(0, -6.0, 4.0), (1, 4, 8), (2, -8, 4), (3, 6, 8)] {
            s.move(.footX(i), [(off, 0), (off + 0.2, x), (lands - 0.06, x), (lands + 0.1, 0)])
            s.move(.footY(i), [(off, 0), (off + 0.2, y), (lands - 0.06, y), (lands, 0)])
        }
        s.move(.crouch, [(lands - 0.02, 0), (lands + 0.09, 18), (lands + 0.3, -3), (lands + 0.46, 0)])
        s.jump(at: 2.94, height: 30, air: 0.34)
        s.beam(lands + 0.3, 3.8)
        let height = Track([(off, 0), (off + 0.08, 16), (off + 0.18, 78), (off + 0.3, 235), (away, 620)])
        s.props = { t, _, _ in
            var all: [Prop] = []
            for side in [-1.0, 1] {
                all += puffs(12, at: 0.45, over: 0.72, now: t, side: 1.7 * side, size: 1.1) { _ in CGPoint(x: 104 + 52 * side, y: floor) }
                all += puffs(6, at: lands, over: 0.07, now: t, side: 2.6 * side, size: 1.35) { _ in CGPoint(x: 104 + 58 * side, y: floor) }
            }
            // The jet under him, which stays in the air behind him.
            all += (0..<44).compactMap { i in
                let born = off + 0.02 + 0.4 * Double(i) / 43, age = t - born, life = 0.45 + 0.3 * chance(i, 2)
                guard age > 0, age < life else { return nil }
                return Prop(
                    kind: .ember, at: CGPoint(x: 104 + 58 * (chance(i, 3) - 0.5), y: min(floor - 4, floor - height.value(at: born) + 10 + 150 * age)),
                    size: (0.8 + 1.5 * chance(i, 4)) * ramp(age, -0.03, 0.05) * (1 - ramp(age, life * 0.3, life)), turn: 180 + 30 * (chance(i, 5) - 0.5), isBehind: true)
            }
            // What is left of it rains down while he is away.
            for i in 0..<3 {
                all += burst(
                    .spark, 7, at: away - 0.06 + 0.13 * Double(i), from: CGPoint(x: 118, y: -160), now: t, speed: 60, up: 0, fall: 560, lasts: 1, size: 1.1,
                    area: CGSize(width: 150, height: 40), isBehind: true, salt: 3 + 9 * i)
            }
            all += burst(.spark, 18, at: lands + 0.01, from: CGPoint(x: 112, y: 190), now: t, speed: 460, up: 1.15, lasts: 1.05, size: 1.2, spread: 1.2, isBehind: true, salt: 8)
            all += burst(.ember, 8, at: lands + 0.01, from: CGPoint(x: 112, y: 190), now: t, speed: 420, up: 1.2, lasts: 0.95, size: 0.9, spread: 1.2, isBehind: true, salt: 13)
            return all
        }
        return s
    }

    /// The bar is high, and he is over it.
    static func bar() -> Script {
        var s = Script(length: 3.8, still: 2.98)
        let leap = 0.72, air = 0.74, lands = leap + air, from = -96.0, far = 178.0, pans = 1.8, over = 2.5
        s.move(.edge, [(0, -0.92), (leap * 0.6, -0.26), (leap, 0)], flying: true)
        s.move(.x, [(0, from + 40), (leap, from), (lands, far), (lands + 0.2, far + 10), (pans, far + 8), (over, 0)])
        s.gallop(0, leap - 0.02, beat: 3.9)
        s.jump(at: leap, height: 138, air: air, windup: 0.13, tuck: 1.9)
        s.move(.lean, [(leap, 0), (leap + 0.12, -16), (leap + air * 0.5, 0), (lands - 0.08, 13), (lands + 0.2, 0)])
        // Did it stay up? It did.
        s.move(.lookX, [(lands + 0.2, 0), (lands + 0.36, -8), (over - 0.1, -8), (over + 0.12, 0)])
        s.move(.nod, [(lands + 0.3, 0), (lands + 0.44, -5), (over - 0.1, -4), (over + 0.1, 0)])
        s.trot(pans, over, beat: 3, strength: 0.7)
        s.jump(at: 2.72, height: 48, air: 0.42)
        s.beam(2.6, 3.7)
        s.move(.glow, [(2.7, 0), (2.9, 0.7), (3.6, 0)])
        // The stage goes along with him.
        let pan = Track([(pans, 0), (over, -(far + 8))])
        let shakes = lands - air * 0.3
        s.props = { t, _, _ in
            let x = 146 + pan.value(at: t), a = max(0, t - shakes), wobble = a > 0 ? 6 * exp(-3.2 * a) * sin(a * 26) : 0
            var all = [
                Prop(kind: .post, at: CGPoint(x: x - 27, y: floor - 4), isBehind: true),
                Prop(kind: .post, at: CGPoint(x: x + 27, y: floor - 1), isBehind: true),
                Prop(kind: .bar, at: CGPoint(x: x, y: floor - 92 - abs(wobble) * 0.5), size: 1, turn: wobble, width: 0.95, isBehind: true),
            ]
            for side in [-1.0, 1] { all += puffs(4, at: lands, over: 0.05, now: t, side: side) { _ in CGPoint(x: 104 + far + 60 * side, y: floor) } }
            all += puffs(3, at: leap, over: 0.05, now: t, side: -1.4, size: 0.9) { _ in CGPoint(x: 40 + from, y: floor) }
            all += burst(.spark, 16, at: 2.86, from: CGPoint(x: 118, y: 70), now: t, speed: 380, up: 1, lasts: 0.95, size: 1.1, isBehind: true, salt: 4)
            return all
        }
        return s
    }

    /// A medal: he falls from the sky like a star, lands as heroes do, and his mane is the cape.
    static func meteor() -> Script {
        var s = Script(length: 4.6, still: 2.5)
        let sets = 0.3, hit = Story.meteor.blow!.time, looks = 1.42, lit = Story.meteor.medalLands, says = lit + 1.72
        // Front hooves first, and nearer all the time.
        s.move(.edge, [(0, -1), (sets, -1), (hit, 0)])
        s.move(.y, [(0, 560), (sets, 560), (hit, 0)], flying: false)
        s.move(.spin, [(0, 34), (hit - 0.1, 34), (hit, 6), (hit + 0.06, 0)])
        for (i, x, y) in [(0, -34.0, 14.0), (1, 34, 26), (2, -38, 10), (3, 36, 20)] {
            s.move(.footX(i), [(0, x), (hit - 0.05, x), (hit + 0.03, i % 2 == 1 ? 16 : -16), (looks, i % 2 == 1 ? 14 : -13), (lit - 0.1, i % 2 == 1 ? 12 : -11), (lit + 0.12, i % 2 == 1 ? 9 : -10), (says + 0.3, i % 2 == 1 ? 9 : -10), (says + 0.55, 0)])
            s.move(.footY(i), [(0, y), (hit - 0.08, y), (hit, 0)])
        }
        s.shake(.sway, by: 2.2, beat: 13, sets, hit)
        s.move(.glow, [(0, 1), (hit, 1), (hit + 0.5, 0.35), (lit - 0.06, 0.25), (lit + 0.1, 1), (says, 0.55), (says + 0.8, 0)])
        s.move(.wind, [(0, -46), (hit - 0.05, -52), (hit + 0.16, 10), (hit + 0.4, 0), (lit, 0), (lit + 0.2, -44), (lit + 0.7, -34), (lit + 1.2, -42), (says, -32), (says + 0.6, 0)])
        s.move(.flame, [(0, 0.55), (hit - 0.04, 0.6), (hit + 0.1, -0.42), (looks, -0.3), (lit - 0.05, -0.42), (lit + 0.14, 0.95), (lit + 0.5, 0.6), (lit + 1.1, 0.75), (says, 0.55), (says + 0.7, 0)])
        s.shake(.wind, by: 7, beat: 3.1, lit + 0.2, says + 0.2)
        // Down on the ground, the head low. Then he looks up.
        s.move(.squash, [(hit - 0.05, -0.08), (hit + 0.06, 0.3), (hit + 0.22, 0.1), (looks, 0.1), (lit - 0.05, 0.13), (lit + 0.12, -0.1), (lit + 0.32, 0.02), (lit + 0.5, 0)])
        s.move(.crouch, [(hit - 0.02, 0), (hit + 0.07, 18), (looks, 15), (lit - 0.05, 18), (lit + 0.14, -7), (lit + 0.4, -3), (says, -3), (says + 0.3, 0)])
        s.move(.nod, [(0, -16), (hit - 0.05, -14), (hit + 0.08, 20), (looks, 18), (lit - 0.12, 3), (lit + 0.12, -15), (lit + 0.5, -10), (says - 0.1, -9), (says, -2), (says + 0.12, -14), (says + 0.24, -4), (says + 0.4, -15), (says + 0.7, 0)])
        s.move(.lean, [(hit, 0), (hit + 0.08, 6), (looks, 5), (lit + 0.12, -8), (lit + 0.6, -6), (says + 0.3, -5), (says + 0.6, 0)])
        s.move(.headY, [(hit, 0), (hit + 0.08, 8), (looks, 7), (lit, 0)])
        s.move(.eyes, [(hit - 0.02, 0), (hit + 0.08, -1), (looks, -1), (looks + 0.09, 0)])
        s.move(.mood, [(hit - 0.02, -0.7), (looks, -0.7), (looks + 0.1, 0)])
        s.move(.lookY, [(looks, 0), (looks + 0.14, -8), (lit + 0.2, -8), (lit + 0.7, 0)])
        // "Oink, oink."
        s.move(.mouth, [(0, 0.6), (hit - 0.04, 0.6), (hit + 0.05, 0), (says, 0), (says + 0.08, 0.8), (says + 0.2, 0.15), (says + 0.32, 0.9), (says + 0.62, 0.7), (says + 0.8, 0)])
        s.move(.eyes, [(says + 0.24, 0), (says + 0.34, -1), (4.36, -1), (4.5, 0)])
        s.shake(.tail, by: 16, beat: 4, lit + 0.3, 4.4)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            // The fire he rides in, and what it loses on the way.
            if t < hit + 0.02 {
                let at = CGPoint(x: 112 + pose[.edge] * reach, y: 140 - pose[.y])
                let way = atan2(560.0, reach) * 180 / .pi
                all.append(Prop(kind: .comet, at: at, size: 1 + 0.05 * sin(t * 70), turn: way, opacity: 0.02 + 0.98 * ramp(t, 0.05, sets + 0.1), isBehind: true))
            }
            let path = Track([(0, 1), (sets, 1), (hit, 0)])
            all += (0..<46).compactMap { i in
                let born = sets + (hit - sets) * Double(i) / 45, age = t - born, life = 0.35 + 0.4 * chance(i, 2)
                guard age > 0, age < life else { return nil }
                let u = path.value(at: born)
                return Prop(
                    kind: i % 3 == 0 ? .spark : .ember, at: CGPoint(x: 112 - u * reach + 90 * (chance(i, 3) - 0.5) - 30 * age, y: 140 - u * 560 + 90 * (chance(i, 4) - 0.5) - 40 * age),
                    size: (0.6 + 1.3 * chance(i, 5)) * (1 - ramp(age, life * 0.2, life)), turn: 125, isBehind: true)
            }
            // Where he fell.
            all.append(Prop(kind: .crater, at: CGPoint(x: 104, y: floor + 2), size: ramp(t, hit - 0.01, hit + 0.1), turn: 1 - ramp(t, hit + 0.2, 2.6), opacity: 1 - ramp(t, says, 4.5), isBehind: true))
            if t > hit, t < hit + 0.7 {
                let u = (t - hit) / 0.7
                all.append(Prop(kind: .shock, at: CGPoint(x: 104, y: floor), size: 0.3 + 5.2 * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            for side in [-1.0, 1] {
                all += puffs(9, at: hit, over: 0.16, now: t, side: 3.4 * side, size: 1.9) { _ in CGPoint(x: 104 + 62 * side, y: floor) }
                all += puffs(5, at: lit, over: 0.08, now: t, side: 2.6 * side, size: 1.1) { _ in CGPoint(x: 104 + 60 * side, y: floor) }
            }
            all += burst(.dirt, 22, at: hit, from: CGPoint(x: 104, y: floor - 4), now: t, speed: 620, up: 1.2, fall: 1150, lasts: 1, size: 1.5, spread: 0.95, salt: 4)
            all += burst(.stone, 9, at: hit, from: CGPoint(x: 104, y: floor - 4), now: t, speed: 520, up: 1.15, fall: 1150, lasts: 0.95, size: 0.9, spread: 1.05, salt: 14)
            all += burst(.ember, 16, at: hit, from: CGPoint(x: 104, y: floor - 10), now: t, speed: 540, up: 1, fall: 800, lasts: 0.9, size: 1.1, spread: 1.15, isBehind: true, salt: 24)
            // Everything lights up with the medal.
            return all + cheer(at: lit, now: t)
        }
        return s
    }

    /// A medal for reps: it is in a rock. Once is not enough, twice is.
    static func rock() -> Script {
        var s = Script(length: 4.9, still: 2.85)
        let blow = Story.rock.blow!, knock = blow.first!, hit = blow.time, lit = Story.rock.medalLands
        let back = 0.78, set = 1.12, goes = 1.4, stone = 285.0
        // At full speed, and it stands.
        s.move(.edge, [(0, -1), (knock, 0)])
        s.gallop(0, knock + 0.04, beat: 4.4, strength: 1.2)
        s.move(.x, [(0, -10), (knock, -10), (knock + 0.16, -46), (back, -46), (set, -170), (goes, -182), (hit, -10), (hit + 0.22, 20)])
        s.move(.y, [(knock, 0), (knock + 0.1, 26), (knock + 0.22, 0)])
        s.move(.squash, [(knock - 0.03, 0), (knock + 0.04, -0.22), (knock + 0.2, 0.16), (knock + 0.36, 0)])
        s.move(.nod, [(0, 0), (knock - 0.1, 12), (knock, 14), (knock + 0.12, -20), (back - 0.04, -4), (back + 0.1, 0)])
        s.move(.lean, [(knock - 0.05, 0), (knock + 0.1, -12), (back - 0.05, 0)])
        s.move(.eyes, [(knock - 0.02, 0), (knock + 0.05, -1), (back - 0.08, -1), (back + 0.02, 0)])
        s.move(.mood, [(knock - 0.02, 0), (knock + 0.02, -0.7), (back, -0.7), (back + 0.08, 0)])
        s.shake(.headX, by: 6, beat: 5, knock + 0.12, back)
        // Now for real: some steps back, a hoof scrapes the ground, and the fire grows.
        s.trot(back, set + 0.05, beat: 3.8, strength: 0.9)
        s.move(.crouch, [(set - 0.06, 0), (goes - 0.05, 12), (goes + 0.06, 3), (hit, 3), (hit + 0.3, 0)])
        s.move(.nod, [(set - 0.1, 0), (goes - 0.05, 13), (hit, 16), (hit + 0.14, -6), (hit + 0.34, 0)])
        s.move(.lean, [(set, 0), (goes - 0.04, -6), (goes + 0.08, 9), (hit, 9), (hit + 0.3, 0)])
        s.move(.lookY, [(back, 0), (set, 4), (hit, 3), (hit + 0.2, -8), (lit + 0.2, -8), (lit + 0.7, 0)])
        for beat in [set + 0.02, set + 0.15] {
            s.move(.footX(3), [(beat, 0), (beat + 0.05, 16), (beat + 0.11, -14), (beat + 0.13, 0)])
            s.move(.footY(3), [(beat, 0), (beat + 0.04, 13), (beat + 0.08, 0)])
        }
        s.move(.flame, [(back, 0), (goes, 0.6), (hit, 0.7), (hit + 0.3, 0)])
        s.move(.glow, [(back + 0.1, 0), (goes, 0.9), (hit, 1), (hit + 0.45, 0.2), (lit - 0.05, 0.2), (lit + 0.05, 0)])
        s.move(.wind, [(goes, 0), (hit - 0.03, -30), (hit + 0.2, 0)])
        s.gallop(goes - 0.02, hit + 0.12, beat: 5, strength: 1.2)
        // Through it.
        s.move(.squash, [(goes, 0), (goes + 0.06, 0.12), (hit - 0.02, 0.08), (hit + 0.05, -0.16), (hit + 0.2, 0.09), (hit + 0.36, 0)])
        s.move(.eyes, [(hit - 0.04, 0), (hit + 0.04, -1), (hit + 0.2, -1), (hit + 0.3, 0)])
        hero(&s, lit: lit)
        let shiver = Track([(knock, 0), (knock + 0.03, 13), (knock + 0.08, -9), (knock + 0.13, 6), (knock + 0.19, -3), (knock + 0.25, 0)])
        // A little light from the start. It also gets the drawing of it over with before anything moves.
        let cracks = Track([(0, 0.05), (knock - 0.01, 0.05), (knock + 0.07, 0.42), (back, 0.46), (goes, 0.72), (hit, 1)])
        s.props = { t, pose, reach in
            var all: [Prop] = []
            if t < hit {
                all.append(Prop(kind: .rock, at: CGPoint(x: stone + shiver.value(at: t) + (t > set ? 2.5 * sin(t * 95) * ramp(t, set, goes) : 0), y: floor + 3), turn: cracks.value(at: t), isBehind: true))
            }
            // Dizzy, for a moment.
            if t > knock + 0.06, t < back + 0.06 {
                let head = pose.onHead(CGPoint(x: 141, y: 22), reach: reach)
                all += (0..<4).map { i in
                    let a = 2 * .pi * (Double(i) / 4 + 1.9 * (t - knock))
                    return Prop(kind: .spark, at: CGPoint(x: head.x + 74 * cos(a), y: head.y + 17 * sin(a)), size: 1.25 * ramp(t, knock + 0.06, knock + 0.16) * (1 - ramp(t, back - 0.06, back + 0.06)), isBehind: sin(a) < 0)
                }
            }
            all += burst(.chunk, 7, at: knock, from: CGPoint(x: stone - 86, y: 120), now: t, speed: 300, up: 0.7, fall: 1100, lasts: 0.6, size: 0.55, area: CGSize(width: 10, height: 50), side: -0.7, salt: 3)
            all += burst(.spark, 8, at: knock, from: CGPoint(x: stone - 86, y: 120), now: t, speed: 330, up: 0.8, lasts: 0.5, size: 0.9, side: -0.5, salt: 9)
            // The hoof.
            all += puffs(6, at: set + 0.06, over: 0.24, now: t, side: -2.2, size: 0.95) { _ in CGPoint(x: -40, y: floor) }
            all += burst(.dirt, 7, at: set + 0.09, from: CGPoint(x: -40, y: floor - 4), now: t, speed: 300, up: 0.8, fall: 1000, lasts: 0.5, size: 0.9, side: -1.1, salt: 17)
            all += burst(.ember, 10, at: set + 0.05, from: CGPoint(x: -52, y: 60), now: t, speed: 230, up: 1.3, fall: 300, lasts: 0.6, size: 0.9, area: CGSize(width: 40, height: 26), isBehind: true, salt: 19)
            // Like a comet, along the ground.
            if t > goes, t < hit + 0.16 {
                all.append(Prop(kind: .comet, at: CGPoint(x: 112 + pose[.x], y: 142), size: 0.95 + 0.05 * sin(t * 70), turn: 0, opacity: ramp(t, goes, goes + 0.08) * (1 - ramp(t, hit, hit + 0.16)), isBehind: true))
            }
            if t > hit, t < hit + 0.6 {
                let u = (t - hit) / 0.6
                all.append(Prop(kind: .shock, at: CGPoint(x: stone, y: floor), size: 0.4 + 5 * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            // Large pieces fly, fall, and stay until he is done.
            let pieces: [(x: Double, y: Double, vx: Double, up: Double, size: Double, turn: Double)] = [
                (-50, 60, -470, 560, 2.3, -300), (40, 40, 60, 760, 2.6, 260), (-20, 150, -150, 800, 2.1, -200), (60, 140, 160, 600, 2.4, 340),
                (-70, 190, -330, 420, 1.7, -420), (20, 200, 20, 520, 1.9, 150), (80, 210, 90, 330, 2.2, 90),
            ]
            if t > hit {
                for (i, p) in pieces.enumerated() {
                    let rest = floor - 9 * p.size, lands = (p.up + (p.up * p.up + 2 * 1500 * (rest - p.y)).squareRoot()) / 1500, now = min(t - hit, lands)
                    all.append(Prop(
                        kind: .chunk, at: CGPoint(x: stone + p.x + p.vx * now, y: p.y - p.up * now + 750 * now * now), size: p.size, turn: p.turn * now,
                        opacity: 1 - ramp(t, lit + 1.5 + 0.08 * Double(i), lit + 2.1 + 0.08 * Double(i)), isBehind: i % 3 != 0))
                    all += puffs(2, at: hit + lands, over: 0.03, now: t, side: i % 2 == 0 ? 1 : -1, size: 0.7) { _ in CGPoint(x: stone + p.x + p.vx * lands, y: floor) }
                }
            }
            all += burst(.chunk, 24, at: hit, from: CGPoint(x: stone, y: 130), now: t, speed: 640, up: 0.95, fall: 1250, lasts: 0.95, size: 0.85, area: CGSize(width: 70, height: 80), spread: 1.1, salt: 4)
            all += burst(.ember, 16, at: hit, from: CGPoint(x: stone, y: 130), now: t, speed: 560, fall: 700, lasts: 0.9, size: 1.1, area: CGSize(width: 40, height: 60), spread: 1.2, isBehind: true, salt: 24)
            all += burst(.spark, 18, at: hit, from: CGPoint(x: stone, y: 110), now: t, speed: 620, fall: 500, lasts: 0.9, size: 1.3, area: CGSize(width: 40, height: 60), spread: 1.2, isBehind: true, salt: 34)
            for side in [-1.0, 1] { all += puffs(9, at: hit, over: 0.16, now: t, side: 3.2 * side, size: 1.9) { _ in CGPoint(x: stone + 55 * side, y: floor) } }
            return all + cheer(at: lit, now: t)
        }
        return s
    }

    /// A medal for height: up through the clouds, and on top he lights a fire that is seen from the other mountains.
    static func peak() -> Script {
        var s = Script(length: 5.35, still: 3.3)
        let blow = Story.peak.blow!, lands = blow.first!, hit = blow.time, lit = Story.peak.medalLands
        let steep = 28.0, tilt = tan(steep * .pi / 180), leaps = 1.24, wood = 262.0, edge = -10.0
        s.move(.edge, [(0, -1), (0.34, 0)], flying: false)
        s.gallop(0, leaps + 0.02, beat: 4.6, strength: 1.15)
        // Feet on the slope, wherever he is on it.
        s.move(.x, [(0, -60), (leaps, -60), (lands, -20)])
        s.move(.y, [(0, 43), (leaps, 43), (leaps + 0.13, 124), (lands, 0)])
        s.move(.spin, [(0, -steep), (leaps, -steep), (lands - 0.04, 0)])
        s.move(.nod, [(0, 8), (leaps, 8), (lands, 0)])
        s.move(.wind, [(0, -16), (leaps, -16), (lands, 0)])
        s.move(.squash, [(leaps - 0.08, 0), (leaps + 0.06, -0.1), (lands - 0.03, -0.05), (lands + 0.07, 0.2), (lands + 0.22, 0)])
        s.move(.crouch, [(lands - 0.02, 0), (lands + 0.07, 13), (lands + 0.24, 0)])
        for (i, x, y) in [(0, -16.0, 10.0), (1, 16, 16), (2, -18, 12), (3, 18, 18)] {
            s.move(.footX(i), [(leaps, 0), (leaps + 0.14, x), (lands - 0.02, x * 0.3), (lands + 0.1, 0)])
            s.move(.footY(i), [(leaps, 0), (leaps + 0.14, y), (lands - 0.03, 0)])
        }
        // His mane is what lights it.
        s.move(.lookX, [(lands + 0.02, 0), (lands + 0.14, 7), (hit, 7), (hit + 0.3, 0)])
        s.move(.nod, [(lands + 0.06, 0), (hit - 0.2, -20), (hit - 0.1, 22), (hit + 0.12, 0)])
        s.move(.lean, [(lands + 0.06, 0), (hit - 0.2, -9), (hit - 0.1, 9), (hit + 0.12, -7), (hit + 0.4, 0)])
        s.move(.wind, [(hit - 0.24, 0), (hit - 0.18, -34), (hit - 0.08, 46), (hit + 0.1, -30), (hit + 0.4, 0)])
        s.move(.flame, [(lands, 0), (hit - 0.18, 0.55), (hit - 0.02, 0.2), (hit + 0.3, 0)])
        // Oh, how large.
        s.move(.eyes, [(hit, 0), (hit + 0.06, -1), (hit + 0.2, -1), (hit + 0.3, 0)])
        s.move(.lookY, [(hit + 0.16, 0), (hit + 0.32, -8), (lit + 0.2, -8), (lit + 0.7, 0)])
        s.move(.mouth, [(hit + 0.2, 0), (hit + 0.3, 0.6), (lit - 0.1, 0.4), (lit, 0)])
        hero(&s, lit: lit)
        // How far it still is.
        let way = Track([(0, 1500), (leaps, 74), (lands, 0)], flying: true)
        let fire = Track([(hit - 0.01, 0), (hit + 0.1, 1.5), (hit + 0.28, 0.95), (hit + 0.5, 1.12), (lit, 1)])
        @Sendable func snowy(_ count: Int, at start: Double, over: Double, now: Double, side: Double, size: Double, place: (Double) -> CGPoint) -> [Prop] {
            puffs(count, at: start, over: over, now: now, side: side, size: size, place: place).map { var one = $0; one.kind = .mist; return one }
        }
        s.props = { t, pose, reach in
            let far = way.value(at: t), sink = pose[.edge] * reach * tilt
            let over = CGPoint(x: far * cos(steep * .pi / 180), y: -far * sin(steep * .pi / 180) + sink)
            var all: [Prop] = []
            let ridge = CGPoint(x: 120 + over.x * 0.1, y: floor + 20 - over.y * 0.12)
            all.append(Prop(kind: .range, at: ridge, opacity: 1 - 0.98 * ramp(far, 120, 620), isBehind: true))
            // They answer, one after the other.
            for (i, p) in [(-150.0, -96.0), (282, -118), (-262, -52)].enumerated() {
                let from = hit + 0.34 + 0.2 * Double(i)
                guard t > from else { continue }
                all.append(Prop(kind: .blaze, at: CGPoint(x: ridge.x + p.0, y: ridge.y + p.1 + 3), size: (0.24 - 0.03 * Double(i)) * (1 + 0.8 * (1 - ramp(t, from, from + 0.35))) * ramp(t, from, from + 0.08), turn: (t + Double(i)) * 360, isBehind: true))
            }
            // Through the clouds.
            func cloud(_ x: Double, _ at: Double, _ size: Double, _ pace: Double, behind: Bool) -> Prop? {
                let y = 60 + (t - at) * pace
                guard abs(y - 40) < 420, t < leaps + 0.5 else { return nil }
                return Prop(kind: .mist, at: CGPoint(x: x - (t - at) * pace * 0.8, y: y), size: size * 6, opacity: (behind ? 0.3 : 0.72) * (1 - ramp(y, 150, 270)) * ramp(y, -330, -180), isBehind: behind)
            }
            all += [cloud(330, 0.42, 1.5, 620, behind: true), cloud(60, 0.66, 1.2, 560, behind: true), cloud(280, 0.95, 1.3, 600, behind: true)].compactMap { $0 }
            all.append(Prop(kind: .peak, at: CGPoint(x: over.x + 0.5 * (edge + 345), y: floor + over.y), turn: floor + 46, isBehind: true))
            let pile = CGPoint(x: wood + over.x, y: floor + 3 + over.y)
            let burns = max(0.03, fire.value(at: t))
            all.append(Prop(kind: .blaze, at: CGPoint(x: pile.x, y: pile.y - 26), size: burns, turn: t * 360, opacity: t < hit ? 0.02 : 1, isBehind: true))
            all.append(Prop(kind: .beacon, at: pile, isBehind: true))
            all += [cloud(190, 0.5, 1.7, 900, behind: false), cloud(330, 0.86, 1.4, 960, behind: false)].compactMap { $0 }
            // Snow from under him.
            if t < leaps + 0.4 {
                all += snowy(16, at: 0.16, over: leaps - 0.16, now: t, side: -4.5, size: 0.95) { b in CGPoint(x: 30 + pose[.edge] * reach, y: 214 + 26 * chance(Int(b * 40), 5)) }
                all += (0..<20).compactMap { i in
                    let born = 0.2 + (leaps - 0.2) * Double(i) / 19, age = t - born, life = 0.34
                    guard age > 0, age < life else { return nil }
                    return Prop(kind: .flake, at: CGPoint(x: 40 - 420 * age, y: 190 + 40 * chance(i, 7) + (120 * chance(i, 8) - 130) * age + 500 * age * age), size: 0.5 * (0.5 + chance(i, 9)), turn: 500 * age, opacity: 1 - ramp(age, life * 0.4, life))
                }
            }
            for side in [-1.0, 1] { all += snowy(6, at: lands, over: 0.08, now: t, side: 2.6 * side, size: 1.2) { _ in CGPoint(x: 86 + 56 * side, y: floor) } }
            all += burst(.flake, 12, at: lands, from: CGPoint(x: 86, y: floor - 4), now: t, speed: 330, up: 0.9, fall: 900, lasts: 0.7, size: 0.55, area: CGSize(width: 40, height: 2), salt: 6)
            // One spark of his mane, in a bow.
            let off = hit - 0.13
            if t > off, t < hit {
                let u = (t - off) / (hit - off)
                all.append(Prop(kind: .wisp, at: CGPoint(x: 150 + (wood - 150) * u, y: 40 + 130 * u - 90 * u * (1 - u) * 2), size: 1.7, turn: 90 * u))
            }
            all += burst(.ember, 22, at: hit, from: CGPoint(x: wood, y: 170), now: t, speed: 640, up: 1.25, fall: 640, lasts: 1.1, size: 1.2, area: CGSize(width: 26, height: 20), spread: 0.75, isBehind: true, salt: 14)
            all += burst(.spark, 20, at: hit, from: CGPoint(x: wood, y: 150), now: t, speed: 620, up: 1.1, fall: 520, lasts: 1, size: 1.25, area: CGSize(width: 30, height: 30), spread: 0.9, isBehind: true, salt: 27)
            // It burns on.
            if t > hit + 0.4 {
                all += (0..<9).map { i in
                    let life = 1.1 + 0.5 * chance(i, 3), age = (t + 3 * chance(i, 4)).truncatingRemainder(dividingBy: life), u = age / life
                    return Prop(kind: .ember, at: CGPoint(x: wood + 50 * (chance(i, 5) - 0.5) + 16 * sin(age * 5 + Double(i)), y: 120 - 190 * u), size: 0.6 * (1 - u) * ramp(t, hit + 0.4, hit + 0.8), opacity: ramp(u, 0, 0.15), isBehind: true)
                }
            }
            return all + cheer(at: lit, now: t)
        }
        return s
    }

    /// A medal for distance: a road at night, and he is faster than his own fire. He stops, and it does not.
    static func road() -> Script {
        var s = Script(length: 5.35, still: 3.3)
        let blow = Story.road.blow!, stops = blow.first!, hit = blow.time, lit = Story.road.medalLands
        let brakes = 1.05, fast = 1500.0, skid = fast * (stops - brakes) / 2, goal = 232.0
        // How far he has come. Then slower, evenly, until he stands.
        @Sendable func way(_ t: Double) -> Double {
            guard t > brakes else { return fast * t }
            let u = min(1, (t - brakes) / (stops - brakes))
            return fast * brakes + skid * (2 * u - u * u)
        }
        s.move(.edge, [(0, -1), (0.36, 0)], flying: false)
        s.gallop(0, brakes + 0.08, beat: 5, strength: 1.2)
        s.move(.x, [(0, -64), (brakes, -64), (stops, 0), (stops + 0.05, 5), (stops + 0.26, -20)])
        s.move(.nod, [(0, 7), (brakes - 0.04, 7), (brakes + 0.12, -13), (stops - 0.06, -13), (stops + 0.06, 12), (stops + 0.26, 0)])
        s.move(.wind, [(0, -20), (brakes, -20), (brakes + 0.14, 16), (stops - 0.05, 12), (stops + 0.1, 34), (stops + 0.32, 0)])
        s.move(.glow, [(0, 0.8), (brakes, 0.8), (stops, 0)])
        // All four hooves in front of him, and his seat nearly on the road.
        s.move(.spin, [(brakes, 0), (brakes + 0.13, -17), (stops - 0.08, -13), (stops + 0.07, 11), (stops + 0.24, 0)])
        s.move(.y, [(stops - 0.06, 0), (stops + 0.07, 13), (stops + 0.21, 0)])
        s.move(.crouch, [(brakes, 0), (brakes + 0.13, 12), (stops - 0.05, 9), (stops + 0.05, 0), (stops + 0.2, 0), (stops + 0.25, 8), (stops + 0.36, 0)])
        s.move(.squash, [(brakes, 0), (brakes + 0.12, 0.09), (stops - 0.04, 0.06), (stops + 0.06, -0.08), (stops + 0.2, 0), (stops + 0.26, 0.12), (stops + 0.36, 0)])
        for (i, x, y) in [(0, 17.0, 0.0), (1, 25, 9), (2, 14, 0), (3, 28, 5)] {
            s.move(.footX(i), [(brakes, 0), (brakes + 0.12, x), (stops - 0.03, x), (stops + 0.16, 0)])
            s.move(.footY(i), [(brakes, 0), (brakes + 0.12, y * 0.4), (stops - 0.03, 0), (stops + 0.07, i % 2 == 0 ? 9 : 0), (stops + 0.21, 0)])
        }
        s.shake(.sway, by: 2.4, beat: 14, brakes + 0.06, stops)
        s.shake(.lean, by: 1.6, beat: 11, brakes + 0.06, stops)
        s.move(.mouth, [(brakes, 0), (brakes + 0.08, 0.9), (stops - 0.05, 0.8), (stops + 0.08, 0)])
        s.move(.mood, [(0, -0.5), (brakes, -0.5), (brakes + 0.08, 0)])
        s.move(.eyes, [(stops - 0.04, 0), (stops + 0.03, -1), (stops + 0.15, -1), (stops + 0.21, 0)])
        // Something is coming from behind.
        s.move(.lookX, [(stops + 0.18, 0), (stops + 0.25, -8), (hit, -8), (hit + 0.1, 7), (hit + 0.4, 0)])
        s.move(.earLeft, [(stops + 0.18, 0), (stops + 0.26, -16), (hit, 0)])
        // It runs through under him, and pulls his mane along.
        s.move(.wind, [(hit - 0.14, 0), (hit - 0.02, 52), (hit + 0.14, -24), (hit + 0.4, 0)])
        s.move(.flame, [(hit - 0.16, 0), (hit, 0.6), (hit + 0.3, 0)])
        s.move(.y, [(hit - 0.12, 0), (hit + 0.02, 24), (hit + 0.18, 0)])
        s.move(.squash, [(hit - 0.12, 0), (hit, -0.12), (hit + 0.16, 0), (hit + 0.24, 0.12), (hit + 0.36, 0)])
        s.move(.lean, [(hit - 0.06, 0), (hit + 0.08, -8), (hit + 0.36, 0)])
        s.move(.lookY, [(hit + 0.16, 0), (hit + 0.32, -8), (lit + 0.2, -8), (lit + 0.7, 0)])
        s.move(.mouth, [(hit + 0.14, 0), (hit + 0.26, 0.6), (lit - 0.1, 0.4), (lit, 0)])
        hero(&s, lit: lit)
        s.props = { t, pose, reach in
            let gone = way(t), pace = t < brakes ? 1 : 1 - ramp(t, brakes, stops), him = 120 + pose[.x] + pose[.edge] * reach
            var all: [Prop] = [
                Prop(kind: .moon, at: CGPoint(x: -122, y: -46), isBehind: true),
                Prop(kind: .hills, at: CGPoint(x: 120, y: floor - 14), turn: gone * 0.07, isBehind: true),
                Prop(kind: .road, at: CGPoint(x: 120, y: floor), turn: gone, isBehind: true),
            ]
            // Stones by the road, and one of them is gold.
            let end = way(stops)
            for i in 0..<5 {
                let x = goal + end - 330 - 470 * Double(i) - gone
                if x > -640, x < 880 { all.append(Prop(kind: .milestone, at: CGPoint(x: x, y: floor - 9), size: 0.9, isBehind: true)) }
            }
            let bumped = t > stops ? 7 * exp(-9 * (t - stops)) * sin((t - stops) * 34) : 0
            let lifted = t > hit ? 12 * exp(-7 * (t - hit)) * sin((t - hit) * 30) : 0
            let stone = goal + end - gone
            // It has to be drawn once before it counts.
            all.append(Prop(kind: .goal, at: CGPoint(x: stone > 880 ? goal : stone, y: floor + 2), size: 1 + 0.012 * lifted, turn: bumped + 0.5 * lifted, opacity: stone > 880 ? 0.02 : 1, isBehind: true))
            // The air.
            all += (0..<11).map { i in
                let long = 900.0, x = 560 - (t * (2300 + 900 * chance(i, 3)) + long * 5 * chance(i, 4)).truncatingRemainder(dividingBy: long)
                return Prop(kind: .streak, at: CGPoint(x: x, y: -70 + 270 * chance(i, 5)), size: 0.6 + 0.7 * chance(i, 6), opacity: max(t < 1 ? 0.02 : 0, 0.5 * ramp(t, 0.02, 0.2) * pace * pace), isBehind: true)
            }
            // The fire he pulls behind him. It cannot brake as he can.
            let lost = ramp(t, brakes, brakes + 0.3)
            if lost < 1 {
                all.append(Prop(kind: .comet, at: CGPoint(x: him - 26 - 190 * lost, y: 150 - pose[.y] * 0.6), size: 0.78 + 0.04 * sin(t * 70), opacity: 0.02 + 0.98 * ramp(t, 0.02, 0.2) * (1 - lost), isBehind: true))
                all += (0..<26).compactMap { i in
                    let life = 0.26 + 0.16 * chance(i, 2), age = (t + chance(i, 7)).truncatingRemainder(dividingBy: life), born = t - age
                    guard born > 0.12, born < brakes else { return nil }
                    return Prop(kind: i % 4 == 0 ? .spark : .ember, at: CGPoint(x: him - 30 - 1250 * age, y: 80 + 130 * chance(i, 3) - 90 * age), size: (0.7 + 0.9 * chance(i, 5)) * (1 - ramp(age, life * 0.3, life)), turn: -80, isBehind: true)
                }
            }
            // Four hooves, two lines.
            let long = max(1, gone - way(brakes)), cold = 1 - ramp(t, lit + 0.5, 4.7)
            let from = him + 44
            for (i, y) in [floor - 3, floor + 9].enumerated() {
                all.append(Prop(kind: .skid, at: CGPoint(x: (t < stops ? from : 120 + 44) + 14 * Double(i), y: y), width: long / 100, opacity: t < brakes ? 0.02 : 0.9 * cold, isBehind: true))
            }
            // The road burns where he braked.
            all += (0..<22).compactMap { i in
                let at = skid * (Double(i) + 0.5) / 22, born = brakes + (stops - brakes) * (1 - (1 - at / skid).squareRoot())
                guard t > born else { return nil }
                let x = 120 + 44 - skid + at + (end - gone) + 6 * chance(i, 8)
                let dies = lit + 0.3 + 1.5 * chance(i, 9), grown = ramp(t, born, born + 0.1) * (1 - ramp(t, dies, dies + 0.4))
                guard x > -640, grown > 0.01 else { return nil }
                return Prop(kind: .ember, at: CGPoint(x: x, y: (i % 2 == 0 ? floor - 8 : floor + 4)), size: grown * (0.8 + 0.6 * chance(i, 10)) * (1 + 0.16 * sin(t * 21 + Double(i) * 2)), turn: 7 * sin(t * 13 + Double(i)) - 26 * pace, isBehind: i % 2 == 0)
            }
            if t > brakes, t < stops + 0.5 {
                all += puffs(20, at: brakes + 0.03, over: stops - brakes - 0.05, now: t, side: -4.6, size: 1.5) { _ in CGPoint(x: 128, y: floor) }
                all += (0..<34).compactMap { i in
                    let born = brakes + 0.04 + (stops - brakes - 0.08) * Double(i) / 33, age = t - born, life = 0.3 + 0.2 * chance(i, 12)
                    guard age > 0, age < life else { return nil }
                    let v = 260 + 420 * chance(i, 13), high = 160 + 330 * chance(i, 14)
                    return Prop(kind: .spark, at: CGPoint(x: 172 + (i % 2 == 0 ? 0 : -84) - v * age, y: floor - 3 - high * age + 620 * age * age), size: (0.5 + 0.8 * chance(i, 15)) * (1 - ramp(age, life * 0.4, life)), turn: 400 * age)
                }
            }
            // Here it comes.
            let runs = hit - 0.32
            let head = -520 + (goal + 520) * ramp(t, runs, hit)
            if t < hit + 0.24 {
                let seen = t < runs ? 0.02 : 1 - ramp(t, hit, hit + 0.24)
                all.append(Prop(kind: .comet, at: CGPoint(x: head - 20, y: floor - 30), size: 0.62, opacity: seen, isBehind: true))
                for i in 0..<4 {
                    all.append(Prop(kind: .blaze, at: CGPoint(x: head - 74 * Double(i), y: floor + 4), size: 0.52 - 0.07 * Double(i), turn: (t + Double(i)) * 540, opacity: seen, isBehind: true))
                }
            }
            // Out of the gold stone.
            let fire = Track([(hit - 0.01, 0), (hit + 0.08, 1.15), (hit + 0.34, 0.5), (lit + 0.2, 0.34), (lit + 1.4, 0)])
            let burns = fire.value(at: t)
            if t < 1 || burns > 0.01 { all.append(Prop(kind: .blaze, at: CGPoint(x: stone > 880 ? goal : stone, y: floor - 4), size: max(0.03, burns), turn: t * 360, opacity: t < hit - 0.02 ? 0.02 : 1, isBehind: true)) }
            if t > hit, t < hit + 0.6 {
                let u = (t - hit) / 0.6
                all.append(Prop(kind: .shock, at: CGPoint(x: goal, y: floor), size: 0.3 + 4.2 * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            all += burst(.ember, 22, at: hit, from: CGPoint(x: goal, y: 170), now: t, speed: 620, up: 1.25, fall: 640, lasts: 1.1, size: 1.2, area: CGSize(width: 24, height: 20), spread: 0.8, isBehind: true, salt: 14)
            all += burst(.spark, 22, at: hit, from: CGPoint(x: goal, y: 150), now: t, speed: 620, up: 1.1, fall: 520, lasts: 1, size: 1.25, area: CGSize(width: 30, height: 30), spread: 0.95, isBehind: true, salt: 27)
            return all + cheer(at: lit, now: t)
        }
        return s
    }

    /// A record: the old ones hang over him like the bar of a high jump, one above the other. Now he flies.
    static func record() -> Script {
        var s = Script(length: 4.85, still: 2.9)
        let blow = Story.record.blow!, leaves = 0.52, hit = blow.time, top = hit + 0.14, lands = 1.88, lit = Story.record.medalLands
        // Head first, and 185 units is where his head is then.
        let head = 185.0, bars = [(blow.first!, 290.0), (0.8, 630), (0.94, 1010), (hit, 1490)], high = 1395.0
        let rise = Track([(leaves, 0)] + bars.map { ($0.0, $0.1 - head) } + [(top, high)])
        // How far the picture goes up with him, and how high he is in it.
        @Sendable func follow(_ y: Double) -> Double { y < 90 ? 0 : y - 90 - 57 * (1 - exp(-(y - 90) / 57)) }
        let far = follow(high), near = high - far
        @Sendable func lift(_ t: Double) -> Double {
            if t <= top { return follow(rise.value(at: t)) }
            return far * (1 - pow(min(1, (t - top) / (lands - top)), 1.7))
        }
        func height(_ t: Double) -> Double {
            if t <= top { return rise.value(at: t) - follow(rise.value(at: t)) }
            return near * (1 - pow(min(1, max(0, 1 - (lands - t) / 0.26)), 2))
        }
        s.move(.edge, [(0, -1), (0.3, 0)], flying: false)
        s.gallop(0, 0.32, beat: 5, strength: 1.1)
        s.move(.y, (0...90).map { i in
            let t = leaves + (lands - leaves) * Double(i) / 90
            return (t, height(t))
        }, flying: false)
        // Up there, that is where he wants to go.
        s.move(.crouch, [(0.26, 0), (leaves - 0.05, 19), (leaves + 0.04, 0)])
        s.move(.squash, [(0.26, 0), (leaves - 0.05, 0.17), (leaves + 0.07, -0.16), (hit, -0.1), (top, 0)])
        s.move(.nod, [(0.24, 0), (0.4, -20), (leaves, -20), (leaves + 0.1, 0)])
        s.move(.lookY, [(0.24, 0), (0.34, -8), (leaves, -8), (leaves + 0.1, 0)])
        s.move(.mood, [(0.3, 0), (0.4, -0.7), (hit, -0.7), (hit + 0.08, 0)])
        s.move(.flame, [(0.26, 0), (leaves - 0.04, -0.3), (leaves + 0.08, 0.6), (hit, 0.6), (top + 0.1, 0.1), (lands, 0)])
        s.move(.wind, [(leaves, 0), (leaves + 0.1, -48), (hit, -48), (top + 0.1, 0), (top + 0.3, 30), (lands - 0.03, 34), (lands + 0.16, 0)])
        s.move(.glow, [(0.3, 0), (leaves, 0.8), (hit, 1), (lands, 0)])
        // Then over himself, and down on his feet.
        s.move(.spin, [(leaves - 0.02, 0), (leaves + 0.1, -74), (hit, -76), (top + 0.04, -132), (lands - 0.14, -360), (lands - 0.14, 0)])
        for (i, x, y) in [(0, -30.0, 0.0), (1, 34, 26), (2, -34, 4), (3, 40, 34)] {
            s.move(.footX(i), [(leaves, 0), (leaves + 0.1, x), (hit, x), (top + 0.1, -x * 0.3), (lands - 0.14, x * 0.4), (lands, 0)])
            s.move(.footY(i), [(leaves, 0), (leaves + 0.1, y), (hit, y), (top + 0.1, 20), (lands - 0.14, 6), (lands - 0.02, 0)])
        }
        s.move(.eyes, [(top, 0), (top + 0.08, -1), (lands - 0.2, -1), (lands - 0.12, 0)])
        s.move(.mouth, [(top, 0), (top + 0.1, 0.9), (lands - 0.05, 0.7), (lands + 0.03, 0)])
        s.move(.squash, [(lands - 0.05, 0), (lands + 0.05, 0.26), (lands + 0.2, 0)])
        s.move(.crouch, [(lands - 0.02, 0), (lands + 0.06, 17), (lands + 0.22, 3), (lit + 0.1, 0)])
        s.move(.lookY, [(lands + 0.1, 0), (lands + 0.2, -8), (lit + 0.2, -8), (lit + 0.7, 0)])
        hero(&s, lit: lit)
        s.props = { t, pose, reach in
            let up = lift(t), him = 140 - pose[.y], pace = ramp(t, leaves, leaves + 0.12) * (1 - ramp(t, hit, top))
            var all = [Prop(kind: .rails, at: CGPoint(x: 120, y: floor + up), isBehind: true)]
            // Air and clouds go by.
            all += (0..<10).map { i in
                let long = 760.0, y = -420 + (up * 1.25 + long * 5 * chance(i, 4)).truncatingRemainder(dividingBy: long)
                return Prop(kind: .streak, at: CGPoint(x: -150 + 540 * chance(i, 5), y: y), size: 0.7 + 0.6 * chance(i, 6), turn: -90, opacity: max(0.02, 0.5 * pace), isBehind: true)
            }
            all += [(20.0, 800.0, 7.0), (250, 1080, 8), (60, 1400, 6)].compactMap { x, at, size in
                let y = floor - at + up * 1.15
                guard y > -460, y < 420 else { return nil }
                return Prop(kind: .mist, at: CGPoint(x: x, y: y), size: size, opacity: 0.3, isBehind: true)
            }
            // The fire he rides on.
            if t < hit + 0.12 {
                let seen = t < leaves ? 0.02 : ramp(t, leaves, leaves + 0.08) * (1 - ramp(t, hit, hit + 0.12))
                all.append(Prop(kind: .comet, at: CGPoint(x: 108, y: him + 22), size: 0.8 + 0.04 * sin(t * 70), turn: -90, opacity: max(0.012, seen), isBehind: true))
                all += (0..<24).compactMap { i in
                    let life = 0.24 + 0.16 * chance(i, 2), age = (t + chance(i, 7)).truncatingRemainder(dividingBy: life), born = t - age
                    guard born > leaves + 0.04, born < hit else { return nil }
                    return Prop(kind: i % 4 == 0 ? .spark : .ember, at: CGPoint(x: 116 + 100 * (chance(i, 3) - 0.5), y: him + 60 + 1300 * age), size: (0.7 + 0.9 * chance(i, 5)) * (1 - ramp(age, life * 0.3, life)), isBehind: true)
                }
            }
            // The old records.
            for (k, (time, at)) in bars.enumerated() {
                let isLast = k == bars.count - 1, y = floor - at + up, age = t - time
                if age < 0 {
                    // The gold one is drawn once, before it comes into sight.
                    let hidden = isLast && y < -520
                    for side in [-1.0, 1] {
                        all.append(Prop(kind: isLast ? .goldBeam : .beam, at: CGPoint(x: 120 + 66 * side, y: hidden ? 0 : y), width: -side, opacity: hidden ? 0.012 : 1, isBehind: true))
                    }
                    continue
                }
                if !isLast, age < 0.7 {
                    for side in [-1.0, 1] {
                        all.append(Prop(kind: .beam, at: CGPoint(x: 120 + side * (66 + 420 * age), y: y - 620 * age + 900 * age * age), turn: side * 620 * age, width: -side, opacity: 1 - ramp(age, 0.4, 0.7)))
                    }
                }
                if age < 0.45 {
                    let u = age / 0.45
                    all.append(Prop(kind: .shock, at: CGPoint(x: 120, y: y), size: 0.4 + (isLast ? 5 : 2.8) * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
                }
                // Up there, where the ground is far, and then into the picture.
                all += burst(.spark, isLast ? 26 : 10, at: time, from: CGPoint(x: 120, y: floor - at), now: t, speed: isLast ? 640 : 460, up: 0.9, fall: 620, lasts: isLast ? 1.1 : 0.5, size: 1.25, area: CGSize(width: 60, height: 8), spread: 1.1, isBehind: k % 2 == 0, salt: 7 + 10 * k).map { var one = $0; one.at.y += up; return one }
            }
            // What is left of the last one comes down after him, left and right.
            for (side, rests) in [(-1.0, lands + 0.12), (1, lands + 0.23)] where t >= hit {
                let u = min(1, (t - hit) / (rests - hit)), after = t - rests
                let hop = after > 0 && after < 0.24 ? 26 * sin(.pi * after / 0.24) : 0, shakes = after > 0 ? 5 * exp(-8 * after) * sin(after * 40) : 0
                let y = -110 - 190 * 4 * u * (1 - u) * (1 - u) + (floor + 103) * u * u
                all.append(Prop(kind: .goldBeam, at: CGPoint(x: 120 + side * (66 + 100 * u), y: y - hop), turn: side * (720 * u * (2 - u) - 720 + 5 * (1 - u)) + shakes, width: -side, isBehind: side < 0 || u < 1))
                all += burst(.spark, 7, at: rests, from: CGPoint(x: 120 + side * 166, y: floor - 4), now: t, speed: 260, up: 0.9, lasts: 0.5, size: 0.9, area: CGSize(width: 40, height: 2), isBehind: true, salt: 61)
            }
            all += burst(.ember, 20, at: hit, from: CGPoint(x: 120, y: -110), now: t, speed: 560, up: 0.8, fall: 640, lasts: 1, size: 1.2, area: CGSize(width: 60, height: 10), spread: 1.1, isBehind: true, salt: 54)
            // Off, and down again.
            for side in [-1.0, 1] {
                all += puffs(7, at: leaves, over: 0.1, now: t, side: 3.2 * side, size: 1.6) { _ in CGPoint(x: 116 + 40 * side, y: floor) }.map { var one = $0; one.at.y += up; return one }
                all += puffs(8, at: lands, over: 0.1, now: t, side: 3.2 * side, size: 1.7) { _ in CGPoint(x: 108 + 56 * side, y: floor) }
            }
            // It goes on below, but not with a straight edge.
            all.append(Prop(kind: .fade, at: CGPoint(x: 120, y: floor + 14)))
            if t > lands, t < lands + 0.5 {
                let u = (t - lands) / 0.5
                all.append(Prop(kind: .shock, at: CGPoint(x: 110, y: floor), size: 0.3 + 3.4 * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.8, isBehind: true))
            }
            return all + cheer(at: lit, now: t)
        }
        return s
    }

    /// A medal for weeks and months: on a roof over a town that sleeps. He stamps, and it answers.
    static func town() -> Script {
        var s = Script(length: 4.86, still: 3.1)
        let blow = Story.town.blow!, stamps = [0.5, 0.88], thump = blow.first!, hit = blow.time, lit = Story.town.medalLands
        s.move(.edge, [(0, -1), (0.28, 0)], flying: false)
        s.gallop(0, 0.3, beat: 5, strength: 1)
        for at in stamps {
            s.move(.spin, [(at - 0.2, 0), (at - 0.08, -19), (at, 0)])
            s.move(.y, [(at - 0.2, 0), (at - 0.08, 9), (at, 0)])
            for foot in [1, 3] { s.move(.footY(foot), [(at - 0.2, 0), (at - 0.08, foot == 1 ? 30 : 22), (at, 0)]) }
            s.move(.squash, [(at - 0.03, 0), (at + 0.04, 0.13), (at + 0.15, 0)])
            s.move(.nod, [(at - 0.2, 0), (at - 0.08, -9), (at + 0.03, 11), (at + 0.16, 0)])
            s.move(.wind, [(at - 0.1, 0), (at + 0.04, 26), (at + 0.18, 0)])
        }
        // And once more with all four.
        s.jump(at: thump - 0.3, height: 56, air: 0.3, windup: 0.1)
        s.move(.flame, [(0.3, 0), (stamps[0], 0.2), (stamps[1], 0.35), (thump, 0.6), (thump + 0.3, 0)])
        s.move(.glow, [(thump - 0.2, 0), (thump, 0.8), (hit, 0.3), (lit - 0.06, 0)])
        s.move(.mood, [(0.3, 0), (0.4, -0.6), (thump, -0.6), (thump + 0.12, 0)])
        // There it goes.
        s.move(.lookY, [(thump + 0.08, 0), (thump + 0.2, -8), (lit + 0.2, -8), (lit + 0.7, 0)])
        s.move(.nod, [(thump + 0.1, 0), (thump + 0.24, -13), (hit, -13), (hit + 0.1, -4), (lit - 0.12, 0)])
        s.move(.mouth, [(thump + 0.16, 0), (thump + 0.26, 0.45), (hit, 0.5), (hit + 0.08, 0.95), (lit - 0.1, 0.5), (lit, 0)])
        s.move(.eyes, [(hit, 0), (hit + 0.05, -1), (hit + 0.18, -1), (hit + 0.26, 0)])
        s.move(.wind, [(hit, 0), (hit + 0.08, -34), (hit + 0.4, 0)])
        hero(&s, lit: lit)
        // From which roof, when, to where and when, how large, and its colour.
        let rockets: [(x: Double, from: Double, tx: Double, ty: Double, at: Double, size: Double, color: Double)] = [
            (-90, 0.5, -96, -96, 1.0, 0.8, 0), (330, 0.88, 336, -140, 1.38, 0.9, 1),
            (120, thump, 120, -190, hit, 2.1, 2), (-20, thump + 0.02, -120, -230, hit + 0.12, 0.85, 3), (260, thump + 0.05, 372, -250, hit + 0.2, 0.85, 0),
            (-150, 2.0, -128, -50, 2.5, 0.75, 1), (380, 2.4, 372, -70, 2.86, 0.8, 3), (-40, 2.75, -110, -270, 3.25, 0.75, 0), (300, 3.05, 360, -260, 3.55, 0.75, 1),
            (-170, 3.4, -140, -110, 3.85, 0.65, 3),
        ]
        s.props = { t, _, _ in
            // Each blow goes through all the houses.
            let hop = (stamps + [thump]).enumerated().reduce(0.0) { sum, one in
                let age = t - one.element
                return age < 0 ? sum : sum + (one.offset == 2 ? 26.0 : 12) * exp(-11 * age) * sin(min(.pi * 3, age * 26))
            }
            let lights = ramp(t, stamps[0], stamps[0] + 0.4) + ramp(t, stamps[1], stamps[1] + 0.4) + ramp(t, thump, thump + 0.42)
            var all = [Prop(kind: .town, at: CGPoint(x: 120, y: floor + 6 - abs(hop)), turn: lights, isBehind: true), Prop(kind: .roof, at: CGPoint(x: 120, y: floor), isBehind: true)]
            // Drawn once before it counts.
            if t < 0.4 {
                all.append(Prop(kind: .bloom, at: CGPoint(x: 120, y: -60), turn: 2.3, opacity: 0.012, isBehind: true))
                all.append(Prop(kind: .comet, at: CGPoint(x: 120, y: 60), size: 0.14, turn: -90, opacity: 0.012, isBehind: true))
            }
            for one in rockets {
                if t > one.from, t < one.at {
                    // Fast at first, and nearly standing where it opens.
                    let u = (t - one.from) / (one.at - one.from), k = 1 - pow(1 - u, 1.8), wobble = 5 * sin(t * 38 + one.x) * (1 - u)
                    all.append(Prop(kind: .comet, at: CGPoint(x: one.x + (one.tx - one.x) * k + wobble, y: 120 + (one.ty - 120) * k), size: 0.11 + 0.05 * min(1.5, one.size), turn: -90, opacity: ramp(u, 0, 0.1), isBehind: true))
                }
                let age = (t - one.at) / (one.size > 2 ? 1.25 : 0.95)
                if age > 0, age < 1 { all.append(Prop(kind: .bloom, at: CGPoint(x: one.tx, y: one.ty), size: one.size, turn: one.color + min(0.99, age), isBehind: true)) }
            }
            all += burst(.spark, 26, at: hit, from: CGPoint(x: 120, y: -190), now: t, speed: 560, up: 0.5, fall: 420, lasts: 1.3, size: 1.2, area: CGSize(width: 40, height: 40), spread: 1.2, isBehind: true, salt: 27)
            for at in stamps {
                all += puffs(5, at: at, over: 0.05, now: t, side: 2, size: 1) { _ in CGPoint(x: 176, y: floor) }
                all += puffs(4, at: at, over: 0.05, now: t, side: -1.6, size: 0.8) { _ in CGPoint(x: 120, y: floor) }
            }
            for side in [-1.0, 1] { all += puffs(8, at: thump, over: 0.08, now: t, side: 3.2 * side, size: 1.6) { _ in CGPoint(x: 112 + 58 * side, y: floor) } }
            for (at, large) in [(stamps[0], 2.0), (stamps[1], 2), (thump, 4.6)] where t > at && t < at + 0.45 {
                let u = (t - at) / 0.45
                all.append(Prop(kind: .shock, at: CGPoint(x: large > 3 ? 114 : 160, y: floor), size: 0.3 + large * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.85, isBehind: true))
            }
            return all + cheer(at: lit, now: t)
        }
        return s
    }

    /// The medal is over him: he stands like a hero, his mane is the cape, and at the end he says something.
    /// All of it on top of standing still, for every scene that ends so.
    private static func hero(_ s: inout Script, lit: Double) {
        let says = lit + 1.72
        s.move(.flame, [(lit - 0.05, 0), (lit + 0.14, 0.95), (lit + 0.5, 0.6), (lit + 1.1, 0.75), (says, 0.55), (says + 0.7, 0)])
        s.move(.wind, [(lit, 0), (lit + 0.2, -44), (lit + 0.7, -34), (lit + 1.2, -42), (says, -32), (says + 0.6, 0)])
        s.shake(.wind, by: 7, beat: 3.1, lit + 0.2, says + 0.2)
        s.move(.glow, [(lit - 0.05, 0), (lit + 0.1, 1), (says, 0.55), (says + 0.8, 0)])
        s.move(.squash, [(lit - 0.22, 0), (lit - 0.05, 0.12), (lit + 0.12, -0.1), (lit + 0.32, 0.02), (lit + 0.5, 0)])
        s.move(.crouch, [(lit - 0.22, 0), (lit - 0.05, 9), (lit + 0.14, -7), (lit + 0.4, -3), (says, -3), (says + 0.3, 0)])
        s.move(.nod, [(lit - 0.1, 0), (lit + 0.12, -15), (lit + 0.5, -10), (says - 0.1, -9), (says, -2), (says + 0.12, -14), (says + 0.24, -4), (says + 0.4, -15), (says + 0.7, 0)])
        s.move(.lean, [(lit - 0.05, 0), (lit + 0.12, -8), (lit + 0.6, -6), (says + 0.3, -5), (says + 0.6, 0)])
        for (i, x) in [(0, -10.0), (1, 9), (2, -10), (3, 9)] {
            s.move(.footX(i), [(lit - 0.05, 0), (lit + 0.12, x), (says + 0.3, x), (says + 0.55, 0)])
            s.move(.footY(i), [(lit - 0.05, 0), (lit + 0.04, 5), (lit + 0.12, 0)])
        }
        s.move(.mouth, [(says, 0), (says + 0.08, 0.8), (says + 0.2, 0.15), (says + 0.32, 0.9), (says + 0.62, 0.7), (says + 0.8, 0)])
        s.move(.eyes, [(says + 0.24, 0), (says + 0.34, -1), (says + 0.74, -1), (says + 0.88, 0)])
        s.shake(.tail, by: 16, beat: 4, lit + 0.3, says + 0.78)
    }

    /// Sparks around the medal and out of his mane.
    private static func cheer(at lit: Double, now t: Double) -> [Prop] {
        burst(.ember, 12, at: lit + 0.02, from: CGPoint(x: 116, y: 60), now: t, speed: 420, up: 1.1, lasts: 1, size: 1, area: CGSize(width: 40, height: 34), isBehind: true, salt: 31)
            + burst(.spark, 22, at: lit, from: CGPoint(x: 118, y: -190), now: t, speed: 420, up: 0.5, fall: 330, lasts: 1.5, size: 1.35, area: CGSize(width: 70, height: 60), spread: 1.25, isBehind: true, salt: 41)
            + burst(.spark, 12, at: lit + 0.72, from: CGPoint(x: 118, y: -190), now: t, speed: 330, up: 0.7, fall: 300, lasts: 1.4, size: 1.1, area: CGSize(width: 90, height: 80), spread: 1.3, isBehind: true, salt: 51)
    }
}
