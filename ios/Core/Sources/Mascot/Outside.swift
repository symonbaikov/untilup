import CoreGraphics
import Foundation

/// Out there, and at the desk.
extension Story {
    /// Two ears in a bush. Left, right, nobody there: out!
    static func bush() -> Script {
        var s = Script(length: 3.7, still: 2.3)
        let leaps = 1.86, lands = 2.36
        let low = 40.0
        // He is behind it, so his feet may be anywhere.
        s.move(.crouch, [(0, 9), (leaps - 0.05, 9), (leaps + 0.05, 0)])
        s.move(.headY, [(0, low), (0.25, low), (0.42, 6), (0.86, 6), (1.0, low - 14), (1.1, low - 14), (1.26, 4), (1.62, 4), (leaps - 0.06, 40), (leaps + 0.06, 0)])
        s.move(.lookX, [(0.36, 0), (0.46, -8), (0.84, -8), (1.0, 0), (1.24, 8), (1.58, 8), (1.7, 0)])
        s.move(.nod, [(0.36, 0), (0.5, -7), (0.84, -7), (1.0, 0), (1.26, 7), (1.6, 7), (1.74, 0)])
        s.shake(.earLeft, by: 14, beat: 5, 0.02, 0.34)
        s.shake(.earRight, by: 14, beat: 5, 0.12, 0.4)
        s.jump(at: leaps, height: 170, air: lands - leaps, windup: 0.14, tuck: 1.7)
        s.move(.near, [(leaps, 0), (lands, 0.12), (3.0, 0)])
        s.move(.mouth, [(leaps, 0), (leaps + 0.1, 0.9), (lands, 0.6), (lands + 0.2, 0)])
        s.beam(2.74, 3.66)
        s.shake(.tail, by: 22, beat: 3.5, 2.7, 3.6)
        s.props = { t, _, _ in
            let rustles = t < leaps + 0.4 ? 1.6 * sin(t * 24) * (arc(t, 0, 0.45) + arc(t, 0.9, 1.3) + arc(t, 1.6, leaps + 0.4)) : 0
            var all = [Prop(kind: .bush, at: CGPoint(x: 116, y: floor + 6), size: 1.08, turn: rustles, opacity: 1 - ramp(t, 3.0, 3.5), isBehind: t > leaps + 0.2)]
            for (i, at) in [0.34, 1.16, leaps].enumerated() {
                all += burst(.lock, i == 2 ? 12 : 4, at: at, from: CGPoint(x: 116, y: 130), now: t, speed: i == 2 ? 330 : 170, fall: 420, lasts: 0.9, area: CGSize(width: 50, height: 10), salt: i * 5)
            }
            return all + puffs(landing: lands, now: t)
        }
        return s
    }

    /// The larger the puddle, the better.
    static func puddle() -> Script {
        var s = Script(length: 4.1, still: 1.12)
        let leaps = 0.52, air = 0.5, splash = leaps + air, again = [1.42, 1.84]
        s.move(.edge, [(0, -1), (leaps, -0.3), (splash, 0)], flying: true)
        s.gallop(0, leaps - 0.02, beat: 4)
        s.jump(at: leaps, height: 120, air: air, windup: 0.1, tuck: 1.7)
        for at in again { s.jump(at: at, height: 34, air: 0.26, windup: 0.12, tuck: 0.6) }
        s.move(.eyes, [(splash - 0.1, 0), (splash, -1), (2.3, -1), (2.4, 0)])
        s.move(.mouth, [(leaps, 0), (splash, 0.9), (2.2, 0.7), (2.36, 0)])
        // Wet, the flame is small.
        s.move(.flame, [(splash, 0), (splash + 0.12, -0.4), (2.6, -0.4), (3.12, -0.3), (3.3, 0.35), (3.6, 0)])
        s.shiver(2.5, 3.14)
        s.beam(3.24, 4.06)
        s.props = { t, _, _ in
            var all = [Prop(
                kind: .puddle, at: CGPoint(x: 108, y: floor + 1), size: 1.35 - 0.3 * ramp(t, splash, 2.2), width: 1 + 0.03 * sin(t * 20) * (1 - ramp(t, 2.2, 2.6)), opacity: 1 - ramp(t, 3.2, 3.8), isBehind: true)]
            all += burst(.drop, 26, at: splash, from: CGPoint(x: 108, y: floor - 8), now: t, speed: 430, up: 1.15, lasts: 0.8, size: 1.9, area: CGSize(width: 70, height: 4), spread: 1.1)
            for (i, at) in again.enumerated() {
                all += burst(.drop, 14, at: at + 0.26, from: CGPoint(x: 108, y: floor - 8), now: t, speed: 300, up: 1.05, lasts: 0.65, size: 1.5, area: CGSize(width: 70, height: 4), spread: 1.2, salt: 20 + i)
            }
            for i in 0..<4 { all += burst(.drop, 8, at: 2.58 + 0.13 * Double(i), from: CGPoint(x: 116, y: 90), now: t, speed: 340, up: 0.9, lasts: 0.6, area: CGSize(width: 60, height: 20), spread: 1.3, salt: 40 + i) }
            return all
        }
        return s
    }

    /// Under all that paper somebody is still alive.
    static func papers() -> Script {
        var s = Script(length: 4.0, still: 1.5)
        let out = 0.98, lands = 1.5
        s.move(.crouch, [(0, 17), (out - 0.05, 17), (out + 0.05, 0)])
        s.move(.headY, [(0, 30), (out - 0.05, 30), (out + 0.06, 0)])
        s.jump(at: out, height: 110, air: lands - out, windup: 0.14, tuck: 1.7)
        s.move(.mouth, [(out, 0), (out + 0.1, 0.9), (lands, 0.4), (lands + 0.16, 0)])
        // One of them stays on his face.
        s.move(.nod, [(1.96, 0), (2.1, -5), (2.4, -5), (2.5, 0)])
        s.shiver(2.5, 3.0)
        s.beam(3.14, 3.96)
        s.jump(at: 3.2, height: 24, air: 0.3)
        s.props = { t, pose, reach in
            let shakes = 2.2 * sin(t * 40) * (arc(t, 0.25, 0.5) + arc(t, 0.6, out + 0.1))
            var all: [Prop] = []
            if t < out + 0.03 { all.append(Prop(kind: .heap, at: CGPoint(x: 112 + shakes, y: floor + 4), size: 1.35 + 0.04 * arc(t, 0.6, out + 0.2), turn: shakes)) }
            all += (0..<22).compactMap { i in
                let a = t - out, life = 1.5 + 0.7 * chance(i, 2)
                guard a > 0, a < life else { return nil }
                let angle = (Double(i) + 0.5) / 22 * 2 - 1, far = (1 - exp(-3.6 * a)) * (150 + 130 * chance(i, 3))
                // Up at once, and down as paper does.
                let y = 150 - far * (1.25 - 0.8 * abs(angle)) + 95 * a * a
                return Prop(
                    kind: .paper, at: CGPoint(x: 112 + angle * far * 1.25 + 16 * sin(a * 5 + Double(i)), y: min(floor - 4, y)), size: 1.25, turn: 260 * (chance(i, 4) - 0.5) * a + 60 * angle,
                    width: 0.35 + 0.65 * abs(cos(a * 4 + Double(i))), opacity: 1 - ramp(a, life * 0.7, life), isBehind: i % 3 != 0)
            }
            if t > 1.7, t < 3.1 {
                let face = pose.nose(reach), k = ramp(t, 1.7, 1.98), off = ramp(t, 2.62, 3.05)
                let x: Double = Double(face.x) + 60 * (1 - k) * sin(t * 9) + 170 * off
                let y: Double = Double(face.y) - 4 - 240 * (1 - k) - 70 * arc(t, 2.62, 3.1) + 60 * off
                let seen = ramp(t, 1.7, 1.8) * (1 - ramp(t, 2.9, 3.08))
                all.append(Prop(kind: .paper, at: CGPoint(x: x, y: y), size: 2.1, turn: -8 + 20 * sin(t * 5) * (1 - k) + 160 * off, opacity: seen))
            }
            return all + puffs(landing: lands, now: t)
        }
        return s
    }

    /// A star falls. He shuts his eyes and wishes.
    static func star() -> Script {
        var s = Script(length: 4.1, still: 3.2)
        let wish = 1.05, comes = 1.9, lands = 2.5
        s.move(.lookX, [(0.1, -5), (0.3, -8), (0.8, 8), (wish, 5), (wish + 0.2, 0)])
        s.move(.lookY, [(0.1, -6), (0.8, -7), (wish, -4), (wish + 0.2, 0), (lands, 0), (lands + 0.2, -7), (3.3, -7), (3.6, 0)])
        s.move(.nod, [(0, 0), (0.25, -13), (0.8, 4), (wish, 0), (wish + 0.3, 9), (comes + 0.3, 9), (lands - 0.05, 0)])
        s.sit(0.95, 2.3)
        s.move(.eyes, [(wish, 0), (wish + 0.14, -1), (lands - 0.06, -1), (lands + 0.06, 0)])
        s.move(.crouch, [(lands - 0.02, 0), (lands + 0.08, 9), (lands + 0.24, -3), (lands + 0.38, 0)])
        s.move(.squash, [(lands - 0.02, 0), (lands + 0.08, 0.08), (lands + 0.24, -0.04), (lands + 0.38, 0)])
        s.move(.glow, [(lands - 0.04, 0), (lands + 0.14, 1), (4.0, 0)])
        s.move(.mouth, [(lands, 0), (lands + 0.14, 0.8), (3.1, 0.6), (3.24, 0)])
        s.beam(3.3, 4.06)
        s.props = { t, pose, reach in
            let top = pose.crown(reach)
            let night = 0.7 * ramp(t, 0, 0.3) * (1 - ramp(t, 3.4, 4.0))
            var all: [Prop] = (0..<9).map { i in
                let place = CGPoint(x: -120 + 58 * Double(i) + 20 * chance(i, 2), y: -190 + 170 * chance(i, 3))
                let twinkle = 0.8 + 0.2 * sin(t * 5 + Double(i) * 2)
                return Prop(kind: .spark, at: place, size: (0.45 + 0.4 * chance(i, 4)) * twinkle, opacity: night, isBehind: true)
            }
            // Over the sky from left to right.
            let u = (t - 0.2) / 0.7
            for k in 0..<9 {
                let v: Double = u - Double(k) * 0.035
                guard v > 0, v < 1 else { continue }
                let place = CGPoint(x: -240 + 720 * v, y: -120 + 120 * v * v), size: Double = k == 0 ? 0.95 : 0.8 - 0.07 * Double(k)
                all.append(Prop(kind: k == 0 ? .star : .spark, at: place, size: size, turn: 300 * v, isBehind: true))
            }
            if t > comes {
                let v: Double = min(1, (t - comes) / (lands - comes))
                let air = CGPoint(x: Double(top.x) + 200 * (1 - v), y: Double(top.y) - 22 - 330 * (1 - v * v))
                all.append(Prop(kind: .star, at: air, size: 1.35, turn: 360 * (1 - v) + pose[.nod], opacity: ramp(t, comes, comes + 0.1)))
            }
            return all + burst(.spark, 14, at: lands, from: CGPoint(x: 140, y: 40), now: t, speed: 300, lasts: 0.8, isBehind: true)
        }
        return s
    }

    /// After a walk: straight through the leaves.
    static func leaves() -> Script {
        var s = Script(length: 3.9, still: 1.42)
        let into = 1.2, stop = 2.6
        s.move(.edge, [(0, -1), (0.5, -0.2), (0.8, 0)], flying: true)
        s.trot(0, stop + 0.1, beat: 2.8, strength: 1.3)
        s.jump(at: into, height: 46, air: 0.36, windup: 0.12)
        s.move(.eyes, [(into, 0), (into + 0.1, -1), (1.9, -1), (2.0, 0)])
        s.move(.mouth, [(into, 0), (into + 0.12, 0.8), (1.9, 0.6), (2.1, 0)])
        s.move(.lean, [(stop - 0.05, 0), (stop + 0.12, -5), (stop + 0.3, 2), (stop + 0.46, 0)])
        // One more, late, on the nose.
        s.move(.lookY, [(2.5, 0), (2.7, -6), (3.0, 4), (3.3, 4), (3.44, 0)])
        s.move(.nod, [(2.5, 0), (2.7, -8), (3.02, 3), (3.24, 3), (3.32, -10), (3.5, 0)])
        s.beam(3.36, 3.86)
        let way = Track([(0, 0), (2.35, 2.35 * 225), (2.8, 2.35 * 225 + 48)], flying: true), pile = 160 + way.value(at: into + 0.24)
        s.props = { t, pose, reach in
            let went = way.value(at: t)
            var all: [Prop] = [
                Prop(kind: .pile, at: CGPoint(x: pile - went, y: floor + 6), size: 1.25, width: 1 + 0.35 * ramp(t, into + 0.2, into + 0.5), opacity: (1 - 0.35 * ramp(t, into + 0.2, into + 0.4)) * (1 - ramp(t, 3.0, 3.6))),
            ].filter { abs($0.at.x - 112) < 600 }
            // Out of it they fly, and stay behind.
            all += burst(.leaf, 26, at: into + 0.2, from: CGPoint(x: 120, y: 190), now: t, speed: 420, up: 0.9, fall: 520, lasts: 1.2, area: CGSize(width: 90, height: 12), spread: 0.9, side: -0.35)
            // And from above, all the time.
            all += (0..<12).compactMap { i in
                let a = t - 0.24 * Double(i) + 0.8, y = -230 + 190 * a
                guard a > 0, y < floor - 4 else { return nil }
                let x: Double = -170 + 520 * chance(i, 2) - 40 * a + 22 * sin(a * 3 + Double(i))
                return Prop(kind: .leaf, at: CGPoint(x: x, y: y), size: 0.9 + Double(i % 3) / 97, turn: 70 * sin(a * 2.6 + Double(i)), opacity: 1 - ramp(t, 3.2, 3.7), isBehind: i % 2 == 0)
            }
            if t > 2.45, t < 3.9 {
                let nose = pose.nose(reach), k = ramp(t, 2.45, 3.0), blown = ramp(t, 3.3, 3.8), swing = sin(t * 8) * (1 - k)
                let x: Double = Double(nose.x) + 46 * swing + 60 * blown, y: Double = Double(nose.y) - 8 - 260 * (1 - k) - 170 * blown
                let seen = ramp(t, 2.45, 2.6) * (1 - ramp(t, 3.6, 3.84))
                all.append(Prop(kind: .leaf, at: CGPoint(x: x, y: y), size: 1.2, turn: 80 + 50 * swing + 300 * blown, opacity: seen))
            }
            return all
        }
        return s
    }

    /// After a walk: over the water, from stone to stone.
    static func stones() -> Script {
        var s = Script(length: 3.9, still: 1.22)
        let hops = [0.3, 0.98, 1.66, 2.34], air = 0.46
        s.move(.y, [(0, 12), (2.34, 12), (2.8, 0)])
        for (i, hop) in hops.enumerated() { s.jump(at: hop, height: i == 3 ? 96 : 66, air: air, windup: 0.15, tuck: 1.4) }
        // The third one is loose.
        s.shake(.lean, by: 9, beat: 3, 1.44 + 0.7, 2.24)
        s.shake(.sway, by: 7, beat: 3, 2.12, 2.24)
        s.hold(.lookX, 7, 0.1, 2.3)
        s.hold(.lookY, 4, 0.1, 2.3)
        s.beam(2.96, 3.86)
        s.jump(at: 3.12, height: 22, air: 0.28, windup: 0.1)
        let gap = 215.0
        var keys: [(Double, Double)] = [(0, 0)]
        for (i, hop) in hops.enumerated() { keys += [(hop, Double(i) * gap), (hop + air, Double(i + 1) * gap)] }
        let way = Track(keys)
        s.props = { t, _, _ in
            let went = way.value(at: t), gone = 1 - ramp(t, 3.2, 3.75)
            var all: [Prop] = [Prop(kind: .water, at: CGPoint(x: 112 + 4 * gap - went - 520, y: floor + 6), size: 1, turn: 0, opacity: gone, isBehind: true)]
            for i in -1..<4 {
                let x = 104 + Double(i) * gap - went, came = i < 1 ? -9 : hops[i - 1] + air
                let sinks = 6 * arc(t, came, came + 0.3)
                if abs(x - 112) < 480 { all.append(Prop(kind: .pad, at: CGPoint(x: x, y: floor - 12 + sinks), size: 1.2, opacity: gone, isBehind: true)) }
            }
            for (i, hop) in hops.dropLast().enumerated() {
                all += burst(.drop, 8, at: hop + air, from: CGPoint(x: 104, y: floor), now: t, speed: 210, up: 0.9, lasts: 0.5, size: 1.1, area: CGSize(width: 66, height: 2), spread: 1.1, salt: i * 7)
            }
            return all + puffs(landing: 2.8, now: t)
        }
        return s
    }

    /// After a walk: and three hurdles on the way.
    static func hurdles() -> Script {
        var s = Script(length: 4.0, still: 1.24)
        let leaps = [0.62, 1.3, 1.98], air = 0.4, stop = 2.8
        s.move(.edge, [(0, -1), (0.36, -0.16), (0.56, 0)], flying: true)
        s.gallop(0, leaps[0] - 0.02, beat: 4)
        for (i, leap) in leaps.enumerated() {
            s.jump(at: leap, height: 88, air: air, windup: 0.1, tuck: 1.8)
            s.gallop(leap + air + 0.02, i < 2 ? leaps[i + 1] - 0.04 : stop, beat: 4)
        }
        s.move(.lean, [(stop - 0.1, 0), (stop + 0.06, -10), (stop + 0.3, 3), (stop + 0.5, 0)])
        s.move(.squash, [(stop - 0.1, 0), (stop + 0.08, 0.07), (stop + 0.4, 0)])
        s.content(3.2, 3.96)
        let way = Track([(0, 0), (2.5, 2.5 * 400), (3.0, 2.5 * 400 + 80)], flying: true)
        s.props = { t, _, _ in
            let went = way.value(at: t), gone = 1 - ramp(t, 3.2, 3.7)
            var all: [Prop] = []
            for (i, leap) in leaps.enumerated() {
                let x = 112 + way.value(at: leap + air / 2) - went
                // The last one falls, but only when he is over it.
                let tips = i == 2 ? 84 * ramp(t, leap + air * 0.7, leap + air + 0.16) : 0
                if abs(x - 112) < 520 { all.append(item(.hurdle, x, floor + 4, 1.25, turn: -tips, seen: gone)) }
            }
            for i in 0..<9 {
                let x = -200 + 170 * Double(i) - went
                if abs(x - 112) < 520 { all.append(item(.tuft, x, floor - 3, 0.7 + 0.1 * Double(i % 4), seen: gone, far: true)) }
            }
            for leap in leaps { all += puffs(3, at: leap + air, over: 0.05, now: t, side: -2.4, size: 0.8) { _ in at(80, floor) } }
            return all
        }
        return s
    }

    /// After a walk: high up on a rope, and do not look down.
    static func tightrope() -> Script {
        var s = Script(length: 4.2, still: 1.6)
        let high = 92.0, off = 2.8, lands = 3.2
        s.move(.x, [(0, -230), (1.2, -80), (1.5, -90), (2.5, 0)])
        s.move(.y, [(0, high), (off, high), (off + 0.14, high + 26), (lands, 0)])
        s.trot(0, 1.24, beat: 2.4, strength: 0.7)
        s.trot(1.6, 2.5, beat: 2.4, strength: 0.7)
        s.shake(.lean, by: 7, beat: 0.9, 0, 2.6)
        // There he looks down.
        s.move(.lookY, [(1.1, 0), (1.24, 7), (1.5, 7), (1.62, -4), (2.6, -4), (2.8, 0)])
        s.shake(.sway, by: 12, beat: 2.4, 1.2, 1.66)
        s.shake(.tail, by: 30, beat: 2.4, 1.2, 1.7)
        s.shake(.nod, by: 12, beat: 2.4, 1.2, 1.66, phase: 0.5)
        s.hold(.mouth, 0.6, 1.24, 1.5, in: 0.1)
        s.thud(at: lands)
        s.cheer(3.5, 4.16)
        s.props = { t, pose, _ in
            let gone = 1 - ramp(t, 3.3, 3.8), sag = t < off ? 5 : 0.0, twang = t > off ? 9 * exp(-5 * (t - off)) * sin((t - off) * 40) : 0
            var all = [item(.wire, 112, floor - high + sag + twang, 1, seen: gone, far: false)]
            for i in 0..<3 { all.append(item(.cloud, -60 + 190 * Double(i) - 12 * t, floor - 10 - 22 * Double(i % 2), 0.5, seen: 0.5 * (1 - ramp(t, 2.6, 3)), far: true)) }
            return all + puffs(landing: lands, now: t, size: 1.1)
        }
        return s
    }

    /// After a walk: one, two, one, two. Every child knows how.
    static func hopscotch() -> Script {
        var s = Script(length: 3.9, still: 1.1)
        let hops = [0.24, 0.68, 1.12, 1.56, 2.0], air = 0.3, gap = 128.0
        for (i, hop) in hops.enumerated() {
            s.jump(at: hop, height: 46, air: air, windup: 0.09, tuck: 0.7)
            // On one side, on the other, on all four.
            if i % 2 == 0, i < 4 {
                for j in (i == 0 ? [1, 3] : [0, 2]) { s.move(.footY(j), [(hop + 0.1, 0), (hop + air, 24), (hop + 0.36, 24), (hop + 0.44, 0)]) }
            }
        }
        s.hold(.lookX, 6, 0.1, 2.2)
        s.hold(.mouth, 0.4, 0.4, 2.2)
        s.turnRound(2.36, 2.72)
        s.upright(3.02, 3.3)
        s.beam(2.96, 3.86)
        var keys: [(Double, Double)] = [(0, 0)]
        for (i, hop) in hops.enumerated() { keys += [(hop, Double(i) * gap), (hop + air, Double(i + 1) * gap)] }
        let way = Track(keys)
        s.props = { t, _, _ in
            let went = way.value(at: t), gone = 1 - ramp(t, 3.2, 3.7)
            var all: [Prop] = []
            for i in 0..<6 {
                let x = 108 + gap * Double(i) - went, lit = i > 0 ? arc(t, hops[i - 1] + air, hops[i - 1] + air + 0.4) : 0
                guard abs(x - 112) < 480 else { continue }
                if i % 2 == 0 { all.append(item(.tile, x, floor + 1, 1.15 + 0.1 * lit, seen: gone, far: true)) } else {
                    for side in [-1.0, 1] { all.append(item(.tile, x + 10 * side, floor + 1 + 8 * side, 1.05 + 0.1 * lit, seen: gone, far: true)) }
                }
            }
            for (i, hop) in hops.enumerated() { all += burst(.spark, 4, at: hop + air, from: at(108, floor - 6), now: t, speed: 150, lasts: 0.35, size: 0.6, area: CGSize(width: 40, height: 2), salt: i) }
            return all
        }
        return s
    }

    /// After a walk: he takes the stairs. Of course he does.
    static func stairs() -> Script {
        var s = Script(length: 4.0, still: 2.9)
        let hops = [0.3, 0.76, 1.22, 1.68, 2.14], air = 0.3, wide = 112.0, high = 46.0
        for hop in hops { s.jump(at: hop, height: 56, air: air, windup: 0.1, tuck: 0.9) }
        s.hold(.lookY, -5, 0.1, 2.2)
        s.hold(.lookX, 5, 0.1, 2.2)
        s.hold(.blush, 0.6, 1.2, 2.8, in: 0.6)
        // At the top: what a view.
        s.sit(2.6, 3.2)
        s.hold(.glow, 0.7, 2.6, 3.2, in: 0.3, out: 0.5)
        s.beam(2.6, 3.9)
        var keys: [(Double, Double)] = [(0, 0)]
        for (i, hop) in hops.enumerated() { keys += [(hop, Double(i)), (hop + air, Double(i + 1))] }
        let way = Track(keys)
        s.props = { t, _, _ in
            let went = way.value(at: t), gone = 1 - ramp(t, 3.2, 3.7)
            var all: [Prop] = []
            for i in -3..<10 {
                let level = Double(min(i, 5)), x = 104 + wide * (Double(i) - went), y = floor + 1 - high * (level - went)
                if abs(x - 112) < 420 { all.append(item(.step, x, y, 1.08, seen: gone, far: true)) }
            }
            for hop in hops { all += puffs(2, at: hop + air, over: 0.05, now: t, side: -1.6, size: 0.6) { _ in at(66, floor) } }
            return all + burst(.spark, 12, at: 2.66, from: at(116, 50), now: t, speed: 300, lasts: 0.8, isBehind: true)
        }
        return s
    }
}
