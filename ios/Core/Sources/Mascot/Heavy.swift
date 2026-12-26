import CoreGraphics
import Foundation

/// A medal for push-ups: one push-up with somebody very heavy on his back.
extension Story {
    static func heavy(_ load: Moment.Load) -> Script {
        var s = Script(length: 5.2, still: 3.7)
        let drop = 0.56, tries = 0.98, sinks = 1.36, heaves = 1.48, blow = 2.0, lands = 2.66, lit = 2.56
        s.move(.edge, [(0, -1), (0.3, 0)], flying: false)
        s.gallop(0, 0.32, beat: 5, strength: 1)
        // What is that up there?
        s.move(.lookY, [(0.24, 0), (0.34, -8), (drop - 0.04, -8), (drop + 0.06, 0)])
        s.move(.nod, [(0.24, 0), (0.36, -14), (drop - 0.03, -15), (drop + 0.05, 9), (tries - 0.1, 7), (sinks - 0.1, -7), (sinks + 0.04, 9), (heaves, 9), (blow - 0.06, -15), (blow + 0.12, -9), (lit - 0.2, 0)])
        s.move(.mouth, [(0.34, 0), (0.44, 0.7), (drop, 0.7), (drop + 0.06, 0)])
        // Flat as a rug. Half way up, down again, and then with all he has.
        s.move(.squash, [
            (drop - 0.01, 0), (drop + 0.06, 0.4), (drop + 0.18, 0.31), (tries, 0.31), (sinks - 0.14, 0.13), (sinks + 0.02, 0.32), (heaves, 0.33), (blow - 0.08, 0.02), (blow + 0.05, -0.15),
            (blow + 0.2, 0),
        ])
        s.move(.crouch, [
            (drop - 0.01, 0), (drop + 0.06, 18), (tries, 17), (sinks - 0.14, 6), (sinks + 0.02, 18), (heaves, 18), (blow - 0.08, -3), (blow + 0.05, -10), (blow + 0.22, 0),
        ])
        for (i, x) in [(0, -24.0), (1, 22), (2, -28), (3, 26)] {
            s.move(.footX(i), [(drop - 0.01, 0), (drop + 0.07, x), (heaves, x), (blow - 0.02, x * 0.6), (blow + 0.16, 0)])
        }
        for (from, to, much) in [(tries - 0.06, sinks, 1.8), (heaves, blow - 0.02, 3.0)] {
            s.shake(.sway, by: much, beat: 13, from, to)
            s.shake(.headX, by: much * 0.8, beat: 13, from, to, phase: 0.3)
            s.shake(.lean, by: much * 0.4, beat: 13, from, to, phase: 0.6)
        }
        // Shut at the blow, one look at whoever watches, and shut again while he presses.
        s.move(.eyes, [
            (drop - 0.02, 0), (drop + 0.04, -1), (drop + 0.16, -1), (drop + 0.22, 0), (drop + 0.26, 0), (drop + 0.32, -1), (drop + 0.38, 0), (tries, 0), (tries + 0.09, -1), (sinks - 0.04, -1),
            (sinks + 0.04, 0), (heaves, 0), (heaves + 0.08, -1), (blow - 0.02, -1), (blow + 0.06, 0),
        ])
        s.move(.mood, [(tries - 0.04, 0), (tries + 0.02, -0.8), (blow, -0.8), (blow + 0.1, 0)])
        s.move(.blush, [(tries, 0), (sinks, 0.6), (blow, 1), (lit + 0.6, 0)])
        // The blow puts out his fire, nearly. Then it comes back.
        s.move(.flame, [(drop, 0), (drop + 0.07, -0.55), (tries, -0.5), (sinks - 0.1, -0.2), (sinks + 0.04, -0.4), (heaves, -0.1), (blow - 0.1, 1.15), (blow + 0.1, 0.9), (lit - 0.05, 0)])
        s.move(.glow, [(heaves, 0), (blow - 0.08, 1), (blow + 0.1, 0.6), (lit - 0.06, 0)])
        s.move(.y, [(blow - 0.03, 0), (blow + 0.1, 34), (blow + 0.25, 0), (lands, 0), (lands + 0.07, 10), (lands + 0.17, 0)])
        // There it goes, and there it comes down.
        s.move(.lookY, [(blow, 0), (blow + 0.1, -8), (lands - 0.2, -8), (lands, 0)])
        s.move(.lookX, [(blow + 0.1, 0), (lands - 0.1, 7), (lands + 0.25, 7), (lands + 0.5, 0)])
        s.move(.wind, [(blow, 0), (blow + 0.1, -34), (blow + 0.4, 0)])
        hero(&s, lit: lit)

        let kind: Prop.Kind = switch load {
        case .car: .car
        case .elephant: .elephant
        case .longneck: .longneck
        case .whale: .whale
        }
        // Where they stop, how much smaller, and how long after the medal they say something.
        let (stops, small) = switch load {
        case .car: (338.0, 0.74)
        case .elephant: (338, 0.72)
        case .longneck: (340, 0.66)
        case .whale: (336, 0.62)
        }
        let says = lit + 0.86
        let bend: Track, flap: Track
        switch load {
        case .car:
            bend = Track([(drop, 0), (drop + 0.03, 1), (drop + 0.16, 0), (drop + 0.24, 1), (drop + 0.36, 0), (says, 0), (says + 0.05, 1), (says + 0.18, 1), (says + 0.23, 0), (says + 0.31, 0), (says + 0.36, 1), (5, 1)])
            flap = Track([(0.2, 0), (drop, 0.5), (heaves, 0.6), (blow, 1), (lands, 5), (lands + 0.6, 5.6)])
        case .elephant:
            bend = Track([(drop, 0.5), (drop + 0.1, 0.05), (sinks, 0.12), (heaves, 0.12), (blow, 0.75), (blow + 0.3, 0.55), (lands, 0.1), (says - 0.12, 0), (says + 0.12, 1), (says + 0.75, 1), (says + 1.1, 0.1)])
            flap = Track([
                (0.2, 0), (drop, 1), (drop + 0.12, 0), (drop + 0.24, 0.8), (drop + 0.36, 0), (tries, 0), (sinks, 0.7), (sinks + 0.12, 0.1), (blow, 0.2), (blow + 0.14, 1), (blow + 0.28, 0.2), (blow + 0.42, 1), (blow + 0.56, 0.2),
                (lands, 1), (lands + 0.16, 0), (says, 0), (says + 0.12, 1), (says + 0.3, 0.3), (says + 0.46, 1), (says + 0.7, 0.2), (says + 1, 0),
            ])
        case .longneck:
            bend = Track([
                (0.2, -0.3), (drop, -0.7), (drop + 0.14, 0.9), (drop + 0.36, 0.5), (tries, 0.6), (sinks - 0.1, -0.1), (sinks + 0.1, 0.7), (heaves, 0.6), (blow, -0.5), (blow + 0.3, 0.3), (lands, -0.4), (lands + 0.16, 0.7), (lands + 0.42, 0),
                (says, 0), (says + 0.2, 0.75), (says + 0.42, 0.1), (says + 0.64, 0.75), (says + 0.95, 0),
            ])
            flap = Track([(0.2, 1), (lands + 0.2, 1), (lands + 0.4, 0)])
        case .whale:
            bend = Track([(0.2, 0.8), (drop, 1), (drop + 0.12, 0), (tries, 0.35), (sinks, 0.6), (sinks + 0.1, 0.1), (blow, 0.9), (blow + 0.3, 0.2), (lands, 1), (lands + 0.14, 0), (lands + 0.5, 0.45), (says, 0.2), (says + 0.3, 0.9), (says + 0.6, 0.3), (says + 0.95, 0.9), (says + 1.4, 0.45)])
            flap = Track([(drop, 0), (drop + 0.1, 0.55), (drop + 0.34, 0), (blow - 0.1, 0), (blow + 0.04, 1), (blow + 0.4, 0.1), (lands, 0), (says, 0), (says + 0.16, 1), (says + 0.8, 0.85), (says + 1.15, 0)])
        }
        // On his back, a little into the fur.
        let seat = CGPoint(x: 100, y: load == .whale ? 100 : 92)
        @Sendable func onBack(_ pose: BoarPose, _ reach: Double) -> CGPoint { seat.applying(pose.trunk.concatenating(pose.root(reach: reach))) }
        let from = onBack(s.pose(at: blow, reach: 400), 400)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            if t > drop {
                // The ground gives way under them.
                all.append(Prop(kind: .crater, at: CGPoint(x: 106, y: floor + 2), size: 1.2 * ramp(t, drop, drop + 0.08), opacity: 1 - ramp(t, lands + 0.4, lands + 1), isBehind: true))
            }
            var one = Prop(kind: kind, at: .zero, isBehind: true)
            one.bend = bend.value(at: t)
            one.flap = flap.value(at: t)
            if t < 0.24 {
                // Drawn once before anything counts.
                (one.at, one.opacity, one.size) = (CGPoint(x: 120, y: 120), 0.012, 0.2)
            } else if t < drop {
                let u = (t - 0.24) / (drop - 0.24), end = onBack(pose, reach)
                one.at = CGPoint(x: end.x, y: end.y - 900 * (1 - u * u))
                one.turn = -7 * (1 - u)
            } else if t < blow {
                one.at = onBack(pose, reach)
                // They are soft, too: flat with the blow, and then not quite steady.
                let hit = exp(-9 * (t - drop)) * cos(26 * (t - drop))
                one.size = 1 - 0.13 * hit
                one.width = (1 + 0.13 * hit) / one.size
                one.turn = 5 * exp(-3.2 * (t - drop)) * sin(15 * (t - drop)) + 1.6 * sin(t * 34) * (ramp(t, heaves, heaves + 0.1) + ramp(t, tries, tries + 0.1) * (1 - ramp(t, sinks - 0.1, sinks)))
            } else {
                // Up, once over themselves, and down beside him, looking at him.
                let u = min(1, (t - blow) / (lands - blow)), after = max(0, t - lands)
                let hit = after > 0 ? exp(-8 * after) * cos(24 * after) : 0
                one.at = CGPoint(x: from.x + (stops - from.x) * u, y: from.y + (floor - 4 - from.y) * u - 4 * 330 * u * (1 - u))
                let scale = 1 + (small - 1) * ramp(u, 0.2, 1)
                one.turn = 360 * ramp(u, 0, 1)
                one.size = scale * (1 - 0.14 * hit)
                one.width = cos(.pi * ramp(u, 0.25, 0.75)) * (1 + 0.14 * hit) / (1 - 0.14 * hit)
            }
            all.append(one)

            for (time, x, large) in [(drop, 106.0, 5.0), (lands, stops, 3.4)] where t > time && t < time + 0.5 {
                let u = (t - time) / 0.5
                all.append(Prop(kind: .shock, at: CGPoint(x: x, y: floor), size: 0.3 + large * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            for side in [-1.0, 1] {
                all += puffs(9, at: drop, over: 0.09, now: t, side: 3.8 * side, size: 1.9) { _ in CGPoint(x: 106 + 66 * side, y: floor) }
                all += puffs(6, at: lands, over: 0.08, now: t, side: 2.6 * side, size: 1.4) { _ in CGPoint(x: stops + 60 * side, y: floor) }
            }
            all += burst(.dirt, 16, at: drop, from: CGPoint(x: 106, y: floor - 4), now: t, speed: 460, up: 1.1, lasts: 0.8, size: 1.2, area: CGSize(width: 80, height: 2), spread: 1.2, salt: 9)
            // It is hard.
            for (i, at) in [1.04, 1.18, 1.54, 1.64, 1.74, 1.84].enumerated() {
                all += burst(.drop, 2, at: at, from: pose.onHead(CGPoint(x: i % 2 == 0 ? 88 : 196, y: 92), reach: reach), now: t, speed: 150, up: 1.3, lasts: 0.5, size: 1.1, side: i % 2 == 0 ? -1 : 1, salt: i)
            }
            // Fire out of his mane, more and more, and then all at once.
            all += (0..<22).compactMap { i in
                let born = heaves + 0.06 + (blow - heaves - 0.08) * Double(i) / 21, age = t - born, life = 0.3 + 0.16 * chance(i, 3)
                guard age > 0, age < life else { return nil }
                let place = pose.onHead(CGPoint(x: 60 + 110 * chance(i, 4), y: 66), reach: reach)
                return Prop(kind: i % 3 == 0 ? .spark : .ember, at: CGPoint(x: place.x + 150 * (chance(i, 5) - 0.5) * age, y: place.y - 380 * age), size: (0.7 + 0.8 * chance(i, 6)) * (1 - ramp(age, life * 0.4, life)))
            }
            all += burst(.ember, 24, at: blow, from: CGPoint(x: 112, y: 70), now: t, speed: 620, up: 1.2, fall: 640, lasts: 1.1, size: 1.2, area: CGSize(width: 60, height: 20), spread: 1, isBehind: true, salt: 14)
            all += burst(.spark, 24, at: blow, from: CGPoint(x: 112, y: 30), now: t, speed: 640, up: 1, fall: 520, lasts: 1, size: 1.25, area: CGSize(width: 60, height: 30), spread: 1.1, isBehind: true, salt: 27)
            if t > blow, t < blow + 0.4 {
                let u = (t - blow) / 0.4
                all.append(Prop(kind: .shock, at: CGPoint(x: 112, y: 60), size: 0.4 + 4.4 * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            // And they are glad with him.
            switch load {
            case .elephant:
                all += burst(.spark, 14, at: says + 0.1, from: CGPoint(x: stops - 118, y: 26), now: t, speed: 330, up: 1.1, fall: 420, lasts: 1, size: 1, area: CGSize(width: 8, height: 6), spread: 0.7, side: 0.1, salt: 71)
            case .whale:
                all += [says + 0.12, says + 0.4, says + 0.68].enumerated().flatMap { i, at in
                    burst(.drop, 7, at: at, from: CGPoint(x: stops - 46, y: 44), now: t, speed: 260, up: 1, fall: 620, lasts: 0.9, size: 1.2, area: CGSize(width: 30, height: 6), spread: 0.9, salt: 80 + i)
                }
            case .car, .longneck: break
            }
            return all + cheer(at: lit, now: t)
        }
        return s
    }
}
