import CoreGraphics
import Foundation

/// The rarest medal, for seven days that got easier and quicker: seven push-ups with the Earth on his back, each quicker
/// than the one before, until he throws it up and the sun rises behind it.
extension Story {
    static func globe() -> Script {
        var s = Script(length: 5.7, still: 4.2)
        let blow = Story.globe.blow!, dawn = blow.time, lit = Story.globe.medalLands
        let drop = blow.first!, start = 0.86, throwsIt = 2.46, lands = 3.62
        // One for each day.
        var ends = [start]
        for long in [0.44, 0.31, 0.22, 0.17, 0.14, 0.12, 0.1] { ends.append(ends.last! + long) }
        // Larger than he is.
        let large = 1.4
        let days = Array(zip(ends, ends.dropFirst())), last = ends.last!
        func top(_ i: Int) -> Double { days[i].0 + 0.56 * (days[i].1 - days[i].0) }

        /// Up and down again for each day, between what comes before and after.
        func each(_ before: [(Double, Double)], up: (Double) -> Double, down: (Double) -> Double, _ after: [(Double, Double)]) -> [(Double, Double)] {
            var all = before
            for i in days.indices { all += [(top(i), up(Double(i))), (days[i].1, down(Double(i)))] }
            return all + after
        }

        s.move(.edge, [(0, -1), (0.3, 0)], flying: false)
        s.gallop(0, 0.32, beat: 5, strength: 1)
        // What is that up there?
        s.move(.lookY, [(0.22, 0), (0.32, -8), (drop - 0.04, -8), (drop + 0.06, 0)])
        s.move(.nod, each(
            [(0.22, 0), (0.34, -14), (drop - 0.03, -15), (drop + 0.05, 9), (start, 8)], up: { -4 - 1.5 * $0 }, down: { 7 - 0.6 * $0 },
            [(throwsIt - 0.05, 9), (throwsIt + 0.08, -17), (dawn + 0.1, -12), (lit - 0.2, 0)]))
        s.move(.mouth, [(0.32, 0), (0.42, 0.7), (drop, 0.7), (drop + 0.06, 0), (days[4].0, 0), (days[4].1, 0.6), (throwsIt, 0.8), (dawn + 0.2, 0.8), (lit - 0.1, 0)])
        // The first one hardly gets off the ground. The last ones do, and he with them.
        s.move(.squash, each(
            [(drop - 0.01, 0), (drop + 0.06, 0.4), (drop + 0.18, 0.31), (start, 0.32)], up: { 0.12 - 0.035 * $0 }, down: { 0.3 - 0.015 * $0 },
            [(throwsIt - 0.05, 0.36), (throwsIt + 0.06, -0.17), (throwsIt + 0.24, 0)]))
        s.move(.crouch, each(
            [(drop - 0.01, 0), (drop + 0.06, 18), (start, 18)], up: { 6 - 2 * $0 }, down: { _ in 17 }, [(throwsIt - 0.05, 18), (throwsIt + 0.06, -10), (throwsIt + 0.24, 0)]))
        var hops: [(Double, Double)] = []
        for i in 3..<7 { hops += [(days[i].0 + 0.02, 0), (top(i), 1.7 * Double(i - 2)), (days[i].1 - 0.01, 0)] }
        s.move(.y, hops + [(throwsIt - 0.02, 0), (throwsIt + 0.1, 40), (throwsIt + 0.26, 0), (lands, 0), (lands + 0.07, 8), (lands + 0.17, 0)])
        for (i, x) in [(0, -24.0), (1, 22), (2, -28), (3, 26)] { s.move(.footX(i), [(drop - 0.01, 0), (drop + 0.07, x), (last, x), (throwsIt - 0.02, x * 0.6), (throwsIt + 0.14, 0)]) }
        // It trembles as long as it is heavy.
        for (i, much) in [3.0, 1.8, 0.9].enumerated() {
            s.shake(.sway, by: much, beat: 13, days[i].0, days[i].1)
            s.shake(.headX, by: much * 0.8, beat: 13, days[i].0, days[i].1, phase: 0.3)
        }
        // Shut at first. Then he notices that it goes.
        s.move(.eyes, [(drop - 0.02, 0), (drop + 0.04, -1), (drop + 0.18, -1), (drop + 0.25, 0), (start, 0), (start + 0.09, -1), (days[1].1 - 0.06, -1), (days[1].1 + 0.02, 0)])
        s.move(.mood, [(start - 0.04, 0), (start + 0.02, -0.8), (days[1].1, -0.8), (days[2].1, 0)])
        s.move(.blush, [(start, 0), (days[0].1, 0.9), (last, 0.7), (lit, 0)])
        s.move(.flame, [(drop, 0), (drop + 0.07, -0.55), (start, -0.5), (days[1].1, -0.1), (last, 1.1), (throwsIt + 0.1, 1.2), (lit - 0.05, 0)])
        s.move(.glow, [(days[1].1, 0), (last, 0.9), (throwsIt + 0.1, 1), (lit - 0.06, 0)])
        // Up it goes, and there it comes.
        s.move(.lookY, [(throwsIt, 0), (throwsIt + 0.1, -8), (lands - 0.2, -8), (lands, 0)])
        s.move(.lookX, [(lit + 0.1, 0), (lands - 0.06, 7), (lands + 0.3, 7), (lands + 0.55, 0)])
        s.move(.wind, [(throwsIt, 0), (throwsIt + 0.1, -34), (throwsIt + 0.4, 0)])
        hero(&s, lit: lit)

        // How far it has turned. A little more with each push-up, and like a ball at the end.
        var turns: [(Double, Double)] = [(0.2, 0)]
        for i in days.indices { turns.append((days[i].1, 0.05 * pow(Double(i + 1), 1.75))) }
        let spin = Track(turns + [(throwsIt, 1.8), (dawn, 3), (lit, 3.7), (lands, 4.6), (lands + 2, 5.4)])
        @Sendable func onBack(_ pose: BoarPose, _ reach: Double) -> CGPoint { CGPoint(x: 100, y: 0).applying(pose.trunk.concatenating(pose.root(reach: reach))) }
        let from = onBack(s.pose(at: throwsIt, reach: 400), 400), sky = CGPoint(x: 120 + blow.x * 240, y: floor - blow.y * 240), stops = CGPoint(x: 316, y: floor - 40)
        let tops = days.indices.map(top)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            if t > drop { all.append(Prop(kind: .crater, at: CGPoint(x: 106, y: floor + 2), size: 1.2 * ramp(t, drop, drop + 0.08), opacity: 1 - ramp(t, throwsIt + 0.5, throwsIt + 1), isBehind: true)) }
            var earth = Prop(kind: .earth, at: .zero, isBehind: true)
            earth.bend = spin.value(at: t)
            if t < 0.22 {
                // Drawn once before anything counts.
                (earth.at, earth.opacity, earth.size) = (CGPoint(x: 120, y: 120), 0.012, 0.2)
            } else if t < drop {
                let u = (t - 0.22) / (drop - 0.22), end = onBack(pose, reach)
                earth.size = large
                earth.at = CGPoint(x: end.x, y: end.y - 900 * (1 - u * u))
            } else if t < throwsIt {
                earth.at = onBack(pose, reach)
                let hit = exp(-9 * (t - drop)) * cos(26 * (t - drop))
                earth.size = large * (1 - 0.1 * hit)
                earth.width = (1 + 0.1 * hit) / (1 - 0.1 * hit)
                earth.turn = 4 * exp(-3.2 * (t - drop)) * sin(15 * (t - drop))
            } else if t < dawn + 0.06 {
                // Up, slower and slower, until it hangs there.
                let u = min(1, (t - throwsIt) / (dawn - throwsIt)), v = 1 - (1 - u) * (1 - u)
                earth.at = CGPoint(x: from.x + (sky.x - from.x) * v, y: from.y + (sky.y - from.y) * v)
                earth.size = large - (large - 0.96) * v
                earth.flap = ramp(t, dawn - 0.2, dawn)
            } else {
                // And down beside him, no larger than a ball.
                let u = min(1, (t - dawn - 0.06) / (lands - dawn - 0.06)), after = max(0, t - lands)
                let hop = 34 * abs(sin(after * 9)) * exp(-4.5 * after)
                earth.at = CGPoint(x: sky.x + (stops.x - sky.x) * u, y: sky.y + (stops.y - sky.y) * u - 240 * u * (1 - u) - hop)
                earth.size = 0.96 + (0.5 - 0.96) * ramp(u, 0, 0.8)
                earth.flap = 1 - ramp(t, dawn + 0.1, dawn + 0.5)
            }
            all.append(earth)
            // A star for each of the seven days. They go around it, and into the medal.
            for i in 0..<7 where t > tops[i] && t < dawn + 0.1 {
                let born = ramp(t, tops[i], tops[i] + 0.12), pop = 1.2 * sin(.pi * min(1, (t - tops[i]) / 0.24))
                let angle = 2 * .pi * (Double(i) / 7 - 0.25) + 2.4 * max(0, t - last), far = 88 * earth.size * (1 - 0.5 * ramp(t, dawn - 0.12, dawn + 0.1))
                let at = CGPoint(x: earth.at.x + far * cos(angle), y: earth.at.y + far * sin(angle))
                all.append(Prop(kind: .spark, at: at, size: 1.5 * born + pop, turn: 90 * t, opacity: born, isBehind: true))
            }

            for (time, x, y, large) in [(drop, 106.0, floor, 5.0), (throwsIt, 112, 60, 4.4), (lands, stops.x, floor, 1.8)] where t > time && t < time + 0.5 {
                let u = (t - time) / 0.5
                all.append(Prop(kind: .shock, at: CGPoint(x: x, y: y), size: 0.3 + large * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            for side in [-1.0, 1] {
                all += puffs(9, at: drop, over: 0.09, now: t, side: 3.8 * side, size: 1.9) { _ in CGPoint(x: 106 + 66 * side, y: floor) }
                // From the fifth on the ground feels it.
                for i in 4..<7 { all += puffs(3, at: days[i].1, over: 0.05, now: t, side: 2.4 * side, size: 0.8 + 0.1 * Double(i)) { _ in CGPoint(x: 106 + 60 * side, y: floor) } }
                all += puffs(4, at: lands, over: 0.06, now: t, side: 1.8 * side, size: 1) { _ in CGPoint(x: stops.x + 26 * side, y: floor) }
            }
            all += burst(.dirt, 16, at: drop, from: CGPoint(x: 106, y: floor - 4), now: t, speed: 460, up: 1.1, lasts: 0.8, size: 1.2, area: CGSize(width: 80, height: 2), spread: 1.2, salt: 9)
            for (i, at) in [start + 0.1, start + 0.24, start + 0.36, days[1].0 + 0.12].enumerated() {
                all += burst(.drop, 2, at: at, from: pose.onHead(CGPoint(x: i % 2 == 0 ? 88 : 196, y: 92), reach: reach), now: t, speed: 150, up: 1.3, lasts: 0.5, size: 1.1, side: i % 2 == 0 ? -1 : 1, salt: i)
            }
            // Fire out of his mane, more with each.
            all += (0..<22).compactMap { i in
                let born = days[2].0 + (throwsIt - days[2].0) * Double(i) / 21, age = t - born, life = 0.3 + 0.16 * chance(i, 3)
                guard age > 0, age < life else { return nil }
                let place = pose.onHead(CGPoint(x: 60 + 110 * chance(i, 4), y: 66), reach: reach)
                return Prop(kind: i % 3 == 0 ? .spark : .ember, at: CGPoint(x: place.x + 150 * (chance(i, 5) - 0.5) * age, y: place.y - 380 * age), size: (0.7 + 0.8 * chance(i, 6)) * (1 - ramp(age, life * 0.4, life)))
            }
            all += burst(.ember, 24, at: throwsIt, from: CGPoint(x: 112, y: 70), now: t, speed: 620, up: 1.2, fall: 640, lasts: 1.1, size: 1.2, area: CGSize(width: 60, height: 20), spread: 1, isBehind: true, salt: 14)
            all += burst(.spark, 30, at: dawn, from: sky, now: t, speed: 640, up: 0.3, fall: 300, lasts: 1.2, size: 1.3, area: CGSize(width: 60, height: 60), spread: 2.4, isBehind: true, salt: 27)
            return all + cheer(at: lit, now: t)
        }
        return s
    }
}
