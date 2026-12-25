import CoreGraphics
import Foundation

/// Weather, plants and small visitors.
extension Story {
    /// The wind has his kite, and the kite has him.
    static func kite() -> Script {
        var s = Script(length: 4.0, still: 1.5)
        s.move(.nod, [(0, -8), (0.6, -12), (2.9, -10), (3.2, 0)])
        s.move(.lookX, [(0, 4), (2.9, 7), (3.2, 0)])
        s.move(.lookY, [(0, -6), (3.0, -6), (3.2, 0)])
        // It pulls: he slides, digs in, and is pulled up in front.
        s.move(.x, [(0, -40), (0.7, -40), (1.05, 30), (1.9, 38), (2.3, 70), (2.9, 10), (3.2, 0)])
        s.move(.lean, [(0.6, 0), (0.8, -12), (1.1, -9), (1.8, -6), (2.0, -32), (2.36, -28), (2.6, -4), (2.9, 0)])
        s.move(.crouch, [(0.6, 0), (0.8, 9), (1.7, 10), (2.0, -4), (2.4, 0)])
        for (i, y) in [(1, 26.0), (3, 30)] { s.move(.footY(i), [(1.8, 0), (2.02, y), (2.36, y), (2.6, 0)]) }
        s.shake(.sway, by: 2, beat: 11, 0.8, 1.8)
        s.trot(2.6, 3.0, beat: 3.6, strength: 0.6)
        s.hold(.wind, -18, 0.1, 2.9, in: 0.4, out: 0.5)
        s.cheer(3.36, 3.96)
        s.props = { t, pose, reach in
            let mouth = pose.bite(reach), gust = ramp(t, 0.6, 0.9) * (1 - ramp(t, 2.5, 3))
            let sky = at(210 + 26 * sin(t * 2.4) + 60 * gust, -96 + 20 * sin(t * 3.1) - 30 * gust)
            var all: [Prop] = []
            // The string, as a row of small pieces.
            for i in 0...16 {
                let u = Double(i) / 16, p = mix(mouth, at(Double(sky.x), Double(sky.y) + 40), u)
                all.append(item(.scrap, Double(p.x), Double(p.y) + 24 * 4 * u * (1 - u) * (1 - gust), 0.28, seen: 0.8, far: true))
            }
            all.append(item(.kite, Double(sky.x), Double(sky.y), 1.35, turn: 16 + 13 * sin(t * 4.2)))
            for i in 0..<5 {
                let a: Double = (t * 1.3 + 0.21 * Double(i)).truncatingRemainder(dividingBy: 1)
                all.append(item(.leaf, -200 + 620 * a, 40 + 34 * Double(i) + 14 * sin(a * 9), 0.7 + Double(i % 3) / 97, turn: 400 * a, seen: gust * arc(a, 0, 1), far: true))
            }
            return all + puffs(7, at: 0.78, over: 0.4, now: t, side: -1.3, size: 0.8) { b in at(160 + 60 * (b - 0.78), floor) }
        }
        return s
    }

    /// A board over a stone, him on one end. Something heavy falls on the other.
    static func seesaw() -> Script {
        var s = Script(length: 3.8, still: 2.9)
        let thump = 0.78, lands = 2.02
        s.move(.x, [(0, -50), (thump, -50), (lands, 0)])
        s.move(.y, [(0, 14), (thump, 14), (thump + 0.12, 90), (thump + 0.34, 330), (1.4, 420), (1.7, 330), (lands - 0.05, 40), (lands, 0)])
        s.move(.lookY, [(0.1, 0), (0.3, -7), (thump - 0.1, -6), (thump, 0)])
        s.move(.lookX, [(0.1, 0), (0.3, 8), (thump - 0.1, 8), (thump, 0)])
        s.move(.squash, [(thump, 0), (thump + 0.1, 0.14), (thump + 0.24, -0.16), (1.6, -0.08), (lands - 0.05, -0.08), (lands - 0.02, 0)])
        s.move(.mouth, [(thump, 0), (thump + 0.12, 1), (lands, 0.8), (lands + 0.16, 0)])
        for (i, phase) in [0.0, 0.5, 0.25, 0.75].enumerated() { s.shake(.footX(i), by: 14, beat: 3, thump + 0.2, lands - 0.08, phase: phase) }
        s.thud(at: lands, 1.25)
        s.dizzy(lands + 0.36, 2.8)
        s.cheer(3.0, 3.74)
        s.props = { t, pose, reach in
            let tilt = -7 + 14 * ramp(t, thump, thump + 0.1), seen = 1 - ramp(t, 1.3, 1.8), falls: Double = max(0, 1 - pow(max(0, t - 0.2) / (thump - 0.2), 2))
            var all = [
                item(.stone, 112, floor - 2, 1.7, seen: seen, far: true), item(.plank, 112, floor - 22, 1.12, turn: tilt, seen: seen, far: true),
                item(.kettlebell, 214, floor - 26 - 420 * falls + 22 * ramp(t, thump, thump + 0.1), 1.3, seen: seen, far: false),
            ]
            all += burst(.spark, 9, at: thump, from: at(210, 190), now: t, speed: 240, lasts: 0.5)
            return all + stars(lands + 0.3, 2.85, pose, reach, now: t) + puffs(landing: lands, now: t, size: 1.2)
        }
        return s
    }

    /// The ball of snow grows on the way, and will not wait for him.
    static func snowball() -> Script {
        var s = Script(length: 4.0, still: 1.58)
        let stops = 1.55
        s.move(.edge, [(0, -0.9), (stops, 0)], flying: true)
        s.trot(0, stops + 0.05, beat: 3.4, strength: 1)
        s.move(.lean, [(0, 9), (stops, 11), (stops + 0.3, 0)])
        s.move(.headX, [(0, 7), (stops, 9), (stops + 0.3, 0)])
        s.move(.crouch, [(0, 5), (stops, 7), (stops + 0.3, 0)])
        s.move(.lookX, [(stops, 0), (stops + 0.3, 8), (2.7, 8), (2.9, 0)])
        // It comes back from the edge of the picture as a snowflake or two.
        s.move(.earLeft, [(2.3, 0), (2.4, 22), (2.7, 0)])
        s.move(.squash, [(2.3, 0), (2.4, 0.1), (2.56, -0.04), (2.7, 0)])
        s.move(.y, [(2.32, 0), (2.42, 14), (2.54, 0)])
        s.content(2.96, 3.96)
        s.props = { t, pose, reach in
            let nose = pose.nose(reach), size = 0.9 + 2.0 * ramp(t, 0, stops), rolls = 560 * pow(max(0, t - stops), 1.6)
            var all: [Prop] = []
            let x: Double = min(Double(nose.x), 151) + 6 + 20 * size + rolls
            if rolls < 420 { all.append(item(.snowball, x, floor - 20 * size, size, turn: x * 2.2)) }
            all += burst(.flake, 16, at: 2.32, from: at(330, 150), now: t, speed: 330, up: 0.9, fall: 260, lasts: 1.2, size: 0.8, side: -0.8, salt: 3)
            for i in 0..<9 {
                let a = (t * 0.5 + chance(i, 1)).truncatingRemainder(dividingBy: 1)
                all.append(item(.flake, -160 + 560 * chance(i, 2) + 12 * sin(t * 3 + Double(i)), -240 + 460 * a, 0.35, turn: 90 * a, seen: 0.8 * arc(a, 0, 1) * (1 - ramp(t, 3.2, 3.8)), far: true))
            }
            return all
        }
        return s
    }

    /// Sitting on a sled, in a cloud of snow.
    static func sled() -> Script {
        var s = Script(length: 3.7, still: 2.0)
        let stops = 1.25
        s.move(.edge, [(0, 1), (0.8, 0.2), (stops, 0)], flying: true)
        s.move(.turn, [(0, 1), (2.36, 1), (2.52, 0)])
        s.move(.y, [(0, 26), (0.4, 40), (0.6, 26), (stops, 26), (2.0, 26), (2.14, 50), (2.42, 0)])
        s.move(.lean, [(0, -16), (0.9, -14), (stops, 12), (stops + 0.3, 0)])
        s.move(.crouch, [(0, 10), (stops, 12), (1.9, 8), (2.0, 0)])
        s.move(.mouth, [(0, 0.9), (stops, 0.8), (stops + 0.3, 0)])
        s.move(.wind, [(0, 0), (0.1, 0)])
        s.shake(.sway, by: 3, beat: 6, 0, stops)
        s.thud(at: 2.42, 0.7)
        s.shiver(2.62, 3.0)
        s.cheer(3.06, 3.64)
        let way = Track([(0, 1), (0.8, 0.2), (stops, 0)], flying: true)
        s.props = { t, _, reach in
            let x = 112 + way.value(at: t) * reach, hop = t < 0.6 ? 14 * arc(t, 0.2, 0.6) : 0
            var all = [item(.sled, x, floor + 3 - hop, 1.15, width: -1, seen: 1 - ramp(t, 2.6, 3.1))]
            for i in 0..<5 {
                all += burst(.flake, 5, at: stops - 0.3 + 0.08 * Double(i), from: at(60, floor - 6), now: t, speed: 260, up: 0.9, lasts: 0.7, size: 0.7, spread: 0.6, side: -0.9, salt: 4 * i)
                all += burst(.flake, 3, at: 2.66 + 0.09 * Double(i), from: at(116, 90), now: t, speed: 260, up: 0.9, lasts: 0.6, size: 0.6, spread: 1.3, salt: 4 * i + 30)
            }
            all += puffs(12, at: 0.05, over: 1.0, now: t, side: 2, size: 0.9) { b in at(150 + way.value(at: b) * reach, floor) }
            return all
        }
        return s
    }

    /// Rain, but he has a leaf. A large one.
    static func rain() -> Script {
        var s = Script(length: 4.0, still: 1.6)
        let ends = 2.4
        s.move(.lookY, [(0.05, 0), (0.2, -7), (0.5, -7), (0.7, 0)])
        s.move(.x, [(0.6, 0), (1.1, 26), (1.7, -26), (ends, 0)])
        s.trot(0.7, ends, beat: 2.6, strength: 0.9)
        s.shake(.nod, by: 4, beat: 1.3, 0.7, ends)
        s.hold(.eyes, -1, 1.1, 2.1, in: 0.1, out: 0.1)
        s.move(.nod, [(ends, 0), (ends + 0.16, -11), (3.0, -9), (3.2, 0)])
        s.move(.lookY, [(ends, 0), (ends + 0.16, -7), (3.0, -6), (3.2, 0)])
        s.move(.glow, [(2.7, 0), (3.0, 0.8), (3.9, 0)])
        s.cheer(3.2, 3.94)
        s.props = { t, pose, reach in
            let mouth = pose.bite(reach), wet = 1 - ramp(t, ends - 0.2, ends + 0.2), has = ramp(t, 0.4, 0.62), away = ramp(t, 2.9, 3.3)
            var all: [Prop] = []
            for i in 0..<30 {
                let u: Double = (t * 1.5 + chance(i, 1)).truncatingRemainder(dividingBy: 1), x: Double = -190 + 610 * chance(i, 2)
                let y: Double = -240 + 460 * u, isDry = has > 0.5 && abs(x - Double(mouth.x) + 8) < 116 && y > Double(mouth.y) - 130
                if !isDry { all.append(item(.rain, x - 10 * u, y, 1.1, seen: 0.85 * wet, far: i % 3 != 0)) }
            }
            if t > 0.4, away < 1 { all.append(item(.bigLeaf, Double(mouth.x) + 90 * away, Double(mouth.y) - 8 - 190 * away + 150 * (1 - has) * -1, 1.12, turn: 5 * sin(t * 6) + 200 * away, seen: has * (1 - away))) }
            all += puffs(4, at: 0.8, over: 1.4, now: t, side: 1, size: 0.01) { _ in at(100, floor) }
            for i in 0..<5 { all += burst(.drop, 4, at: 0.8 + 0.32 * Double(i), from: at(80 + 20 * Double(i), floor - 2), now: t, speed: 150, lasts: 0.4, size: 0.8, salt: i) }
            return all
        }
        return s
    }

    /// Where he runs, a rainbow stays.
    static func rainbow() -> Script {
        var s = Script(length: 3.8, still: 2.2)
        let from = 0.1, lands = 1.3
        s.move(.x, [(0, -190), (from, -190), (lands, 190), (1.55, 200), (2.3, 0)], flying: false)
        s.move(.y, (0...16).map { i in
            let u = Double(i) / 16
            return (from + u * (lands - from), 190 * sin(.pi * u))
        }, flying: true)
        s.move(.lean, [(from, 0), (from + 0.2, -26), (0.7, 0), (lands - 0.2, 24), (lands, 0)])
        s.gallop(from, lands - 0.05, beat: 4)
        s.thud(at: lands, 0.8)
        s.move(.turn, [(1.55, 0), (1.7, 1), (2.2, 1), (2.36, 0)])
        s.trot(1.6, 2.35, beat: 3.4, strength: 0.8)
        s.move(.nod, [(2.4, 0), (2.6, -12), (3.0, -10), (3.2, 0)])
        s.move(.lookY, [(2.4, 0), (2.6, -7), (3.0, -6), (3.2, 0)])
        s.content(3.0, 3.76)
        s.props = { t, _, _ in
            let u = min(1, max(0, (t - from) / (lands - from))), drawn: Double = u
            return [item(.rainbow, 112, floor + 2, 1.05, turn: drawn, seen: 0.95 * (1 - ramp(t, 3.0, 3.6)), far: true)]
                + burst(.spark, 10, at: lands, from: at(300, 190), now: t, speed: 260, lasts: 0.6) + puffs(landing: lands, at: 294, now: t)
        }
        return s
    }

    /// A cloud brings him. When it has rained itself out, he is there.
    static func cloud() -> Script {
        var s = Script(length: 4.0, still: 1.3)
        let stops = 1.0, falls = 2.4, lands = 2.72
        s.move(.edge, [(0, -1), (0.6, -0.2), (stops, 0)], flying: true)
        s.move(.y, [(0, 118), (0.5, 128), (stops, 118), (1.6, 126), (2.1, 114), (falls, 108), (lands, 0)])
        s.sit(-0.3, 2.2)
        s.move(.eyes, [(0.4, 0), (0.5, -1), (1.3, -1), (1.42, 0)])
        s.move(.lookY, [(1.3, 0), (1.5, 6), (2.3, 6), (falls, 0)])
        s.move(.mouth, [(falls - 0.1, 0), (falls + 0.06, 0.9), (lands, 0.6), (lands + 0.2, 0)])
        s.shake(.tail, by: 12, beat: 2, 0.4, 2)
        s.thud(at: lands, 1.1)
        s.cheer(3.24, 3.96)
        s.props = { t, pose, reach in
            let thin = 1 - 0.85 * ramp(t, 1.4, falls), x = 108 + Double(pose[.edge]) * reach, y = floor - 96 + (t < falls ? 118 - Double(pose[.y]) : 10)
            var all: [Prop] = []
            if t < falls + 0.25 { all.append(item(.cloud, x, y, 1.45 * (0.55 + 0.45 * thin), width: 1.05, seen: 1 - ramp(t, falls - 0.1, falls + 0.25))) }
            for i in 0..<16 {
                let u: Double = (t * 1.7 + chance(i, 1)).truncatingRemainder(dividingBy: 1)
                all.append(item(.rain, x - 80 + 160 * chance(i, 2), y + 40 + 56 * u, 1, seen: 0.9 * ramp(t, 1.3, 1.6) * (1 - ramp(t, 2.2, falls)), far: true))
            }
            return all + puffs(landing: lands, now: t, size: 1.1)
        }
        return s
    }

    /// A deep breath, and off they fly.
    static func dandelion() -> Script {
        var s = Script(length: 4.0, still: 1.95)
        let blows = 1.3
        s.move(.x, [(0, -30), (blows + 0.8, -30), (2.8, 0)])
        s.move(.lookX, [(0.1, 0), (0.3, 7), (blows, 6), (2.0, 6), (3.0, 5), (3.3, 0)])
        s.move(.lookY, [(0.1, 0), (0.3, 2), (blows, 0), (1.9, -7), (3.0, -7), (3.3, 0)])
        s.move(.squash, [(0.6, 0), (blows - 0.06, -0.12), (blows + 0.12, 0.09), (blows + 0.5, 0.05), (blows + 0.7, 0)])
        s.move(.nod, [(0.6, 0), (blows - 0.06, -14), (blows + 0.12, 9), (blows + 0.5, 7), (1.95, -10), (3.0, -10), (3.3, 0)])
        s.move(.headX, [(0.6, 0), (blows - 0.06, -8), (blows + 0.12, 10), (blows + 0.5, 8), (blows + 0.7, 0)])
        s.move(.blush, [(0.7, 0), (blows, 0.9), (2.0, 0)])
        s.move(.mouth, [(blows - 0.02, 0), (blows + 0.06, 0.35), (blows + 0.5, 0.3), (blows + 0.62, 0)])
        s.move(.mouth, [(2.0, 0), (2.2, 0.5), (2.9, 0.4), (3.1, 0)])
        s.content(3.2, 3.96)
        s.props = { t, _, _ in
            let gone = 1 - ramp(t, 3.0, 3.5), bends = 14 * arc(t, blows, blows + 0.8)
            var all = [item(.dandelion, 214, floor, 1.15, turn: bends, seen: gone)]
            for i in 0..<18 {
                let angle = Double(i) / 18 * 2 * .pi, late = blows + 0.05 + 0.3 * chance(i, 1), a: Double = max(0, t - late)
                let head = at(214 + 17 * cos(angle), floor - 110 + 17 * sin(angle))
                let x: Double = Double(head.x) + (70 + 90 * chance(i, 2)) * a - 190 * pow(a, 1.4) * chance(i, 5), y: Double = Double(head.y) - (60 + 70 * chance(i, 3)) * a + 10 * sin(a * 5 + Double(i)) * min(1, a)
                all.append(item(.seed, x, y, 1, turn: angle * 57.3 + 90 + (30 * sin(a * 4) - angle * 57.3 - 90) * min(1, a * 2), seen: a > 0 ? 1 - ramp(a, 1.2, 2) : gone, far: i % 3 == 0))
            }
            return all
        }
        return s
    }

    /// That one is soft. Once more.
    static func mushroom() -> Script {
        var s = Script(length: 3.8, still: 1.9)
        let first = 0.5, second = 1.1, down = 2.1, top = 78.0
        s.move(.edge, [(0, -0.9), (first, 0)], flying: true)
        s.move(.y, [(0, 0), (0.12, 60), (0.32, 130), (first, top)], flying: true)
        s.move(.y, (0...10).map { i in
            let u = Double(i) / 10
            return (first + u * (second - first), 4 * 60 * u * (1 - u))
        }, flying: true)
        s.move(.y, [(second, 0), (second + 0.2, 110), (1.5, 170), (1.72, 130), (down, -top)], flying: true)
        for hit in [first, second] { s.move(.squash, [(hit - 0.04, 0), (hit + 0.07, 0.17), (hit + 0.2, -0.12), (hit + 0.4, 0)]) }
        s.move(.spin, [(second + 0.1, 0), (down - 0.08, 360), (down - 0.08, 0)])
        s.tuck(second + 0.1, down - 0.14)
        s.thud(at: down)
        s.move(.mouth, [(first, 0), (first + 0.1, 0.8), (down, 0.7), (down + 0.2, 0)])
        s.cheer(2.7, 3.74)
        s.nods(3.2)
        s.props = { t, _, _ in
            let press = arc(t, first - 0.02, first + 0.2) + arc(t, second - 0.02, second + 0.2)
            return [item(.mushroom, 112, floor + 3, 1.28 - 0.22 * press, width: 1 + 0.3 * press, seen: 1 - ramp(t, 1.8, 2.2), far: true)]
                + burst(.dirt, 8, at: second, from: at(112, 130), now: t, speed: 160, lasts: 0.5, size: 0.5, area: CGSize(width: 60, height: 4)) + puffs(landing: down, now: t)
        }
        return s
    }

    /// Something is growing there. He helps with a little warmth.
    static func flower() -> Script {
        var s = Script(length: 4.1, still: 3.2)
        s.move(.x, [(0, -44), (3.0, -44), (3.4, -20)])
        s.move(.lookX, [(0.1, 0), (0.3, 7), (3.0, 7), (3.3, 0)])
        s.move(.lookY, [(0.1, 0), (0.3, 6), (1.2, 6), (2.3, -7), (2.8, -6), (3.1, 0)])
        s.move(.nod, [(0.1, 0), (0.4, 8), (1.2, 6), (2.3, -10), (2.8, -8), (3.1, 0)])
        s.sit(0.3, 2.7)
        s.move(.flame, [(0.5, 0), (0.9, 0.35), (2.0, 0.3), (2.6, 0)])
        s.move(.glow, [(0.5, 0), (0.9, 0.7), (2.0, 0.6), (2.6, 0)])
        s.move(.mouth, [(1.9, 0), (2.2, 0.6), (2.7, 0.4), (2.9, 0)])
        // It smells good.
        s.move(.headX, [(2.9, 0), (3.12, 13), (3.4, 13), (3.6, 0)])
        s.move(.eyes, [(3.0, 0), (3.12, -1), (3.96, -1), (4.08, 0)])
        s.move(.mouth, [(3.5, 0), (3.6, 0.6), (3.96, 0.5), (4.08, 0)])
        s.shake(.tail, by: 18, beat: 3, 2.8, 4)
        s.props = { t, _, _ in
            let grows = ramp(t, 0.3, 2.5)
            return [item(.stalk, 206, floor + 2, 1.05, turn: grows + 0.03 * sin(t * 3)), item(.mound, 206, floor + 4, 0.42)]
                + burst(.spark, 9, at: 2.2, from: at(206, 66), now: t, speed: 190, lasts: 0.6, size: 0.8) + burst(.flower, 5, at: 2.3, from: at(206, 66), now: t, speed: 210, fall: 300, lasts: 1.1, size: 0.5, salt: 4)
        }
        return s
    }

    /// A bee is interested in him. Not for long, he hopes.
    static func bee() -> Script {
        var s = Script(length: 4.1, still: 1.0)
        let runs = 1.2, back = 2.5
        s.shake(.lookX, by: 8, beat: 1.4, 0.1, runs)
        s.shake(.lookY, by: 5, beat: 1.4, 0.1, runs, phase: 0.25)
        s.move(.crouch, [(0.7, 0), (runs - 0.05, 11), (runs + 0.06, 0)])
        // Away, and in again on the other side.
        s.move(.edge, [(runs, 0), (runs + 0.5, 1), (runs + 0.5, -1), (back - 0.55, -1), (back, 0)])
        s.gallop(runs, runs + 0.5, beat: 5)
        s.gallop(back - 0.55, back, beat: 5)
        s.move(.lean, [(back - 0.1, 0), (back + 0.04, -9), (back + 0.3, 0)])
        s.move(.earLeft, [(runs, 0), (runs + 0.1, 24), (back, 0)])
        // It only wanted the flower behind his ear.
        s.move(.lookY, [(back + 0.2, 0), (back + 0.4, -7), (3.2, -7), (3.36, 0)])
        s.shake(.lookX, by: 4, beat: 1.2, back + 0.2, 3.2)
        s.beam(3.36, 4.06)
        s.nods(3.44)
        s.props = { t, pose, reach in
            let top = pose.crown(reach), buzz = 5 * sin(t * 26), a = t * 2 * .pi * 1.4
            var place = at(150 + 84 * sin(a), 96 - 44 * cos(a))
            if t > runs { place = at(Double(top.x) - 130 + 20 * sin(t * 9), Double(top.y) + 20 + 14 * sin(t * 13)) }
            if t > back - 0.3 { place = mix(place, at(Double(top.x) + 44, Double(top.y) + 2), ramp(t, back - 0.1, back + 0.5)) }
            let isSitting = t > back + 0.5
            return [
                item(.flower, Double(top.x) + 44, Double(top.y) + 14, 1.6, turn: Double(pose[.nod])),
                item(.bee, Double(place.x), Double(place.y) - (isSitting ? 6 : 0) + (isSitting ? 0 : buzz), 1.2, turn: isSitting ? 0 : 10 * sin(t * 11), width: t > runs || cos(a) > 0 ? 1 : -1),
            ] + puffs(5, at: runs, over: 0.25, now: t, side: -1.6) { _ in at(60, floor) }
        }
        return s
    }

    /// Somebody has the right of way.
    static func snail() -> Script {
        var s = Script(length: 4.1, still: 2.0)
        s.move(.edge, [(0, -1), (0.5, -0.24), (0.8, 0)], flying: true)
        s.move(.x, [(0, -46), (3.0, -46), (3.5, 0)])
        s.trot(0, 0.86, beat: 3, strength: 1.1)
        s.move(.lean, [(0.72, 0), (0.86, -9), (1.1, 0)])
        s.move(.lookX, [(0.8, 0), (1.0, 7), (2.6, 8), (3.1, 0)])
        s.move(.lookY, [(0.8, 0), (1.0, 6), (2.9, 6), (3.1, 0)])
        s.move(.headY, [(1.0, 0), (1.4, 18), (2.0, 18), (2.3, 0)])
        s.move(.crouch, [(1.0, 0), (1.4, 10), (2.0, 10), (2.3, 0)])
        s.move(.nod, [(1.0, 0), (1.4, 7), (2.0, 7), (2.3, 0)])
        // After you.
        s.nods(2.4, 1)
        s.shake(.tail, by: 14, beat: 2.4, 1.2, 3)
        s.trot(3.0, 3.5, beat: 3, strength: 0.7)
        s.beam(3.3, 4.06)
        s.props = { t, _, _ in
            [item(.snail, 176 + 34 * t + 3 * sin(t * 6), floor + 4, 1.25, width: 1 + 0.06 * sin(t * 6), seen: 1 - ramp(t, 3.6, 4.0))]
        }
        return s
    }

    /// First the frog over him, then he over the frog.
    static func frog() -> Script {
        var s = Script(length: 4.0, still: 2.3)
        let over = 0.5, lands = 1.05, his = 1.9
        s.move(.crouch, [(0.2, 0), (over, 14), (lands, 14), (lands + 0.2, 0)])
        s.move(.lookY, [(0.3, 0), (over + 0.1, -7), (lands - 0.1, -3), (lands + 0.1, 4), (his, 4), (his + 0.2, 0)])
        s.move(.lookX, [(0.0, -7), (over, -5), (lands, 8), (his, 8), (his + 0.2, 0)])
        s.move(.x, [(0, 0), (his, 0), (2.4, 176), (2.9, 176), (3.4, 0)])
        s.jump(at: his, height: 104, air: 0.5, windup: 0.24, tuck: 1.8)
        s.move(.turn, [(2.6, 0), (2.76, 1), (3.3, 1), (3.46, 0)])
        s.trot(2.86, 3.4, beat: 3.4, strength: 0.6)
        s.cheer(3.42, 3.96)
        s.props = { t, _, _ in
            let u = min(1, max(0, (t - over) / (lands - over))), x: Double = -56 + 266 * u - 176 * ramp(t, 2.9, 3.4) * 0.3, high = 210 * 4 * u * (1 - u)
            let sits = 1 + 0.12 * arc(t, 0.2, over) + 0.14 * arc(t, lands, lands + 0.25)
            return [item(.frog, x, floor + 4 - high, 1.35 / sits, turn: (u > 0 && u < 1) ? 24 - 48 * u : 0, width: sits, seen: 1 - ramp(t, 3.5, 3.9))] + puffs(landing: lands, at: 210, 2, now: t, size: 0.6)
                + puffs(landing: his + 0.5, at: 280, now: t)
        }
        return s
    }

    /// A bird sings on his head, so he keeps time.
    static func bird() -> Script {
        var s = Script(length: 4.1, still: 2.0)
        let sits = 0.8, leaves = 3.1
        s.move(.lookY, [(0.05, 0), (0.3, -7), (sits + 0.2, -7), (1.4, -3), (leaves, -4), (leaves + 0.2, -7), (3.6, 0)])
        s.move(.squash, [(sits - 0.04, 0), (sits + 0.07, 0.07), (sits + 0.24, 0)])
        for i in 0..<5 {
            let time = 1.2 + 0.36 * Double(i), k = i % 2 == 0 ? 1.0 : -1
            s.move(.nod, [(time, 0), (time + 0.16, 8 * k), (time + 0.34, 0)])
            s.move(.crouch, [(time, 0), (time + 0.16, 6), (time + 0.34, 0)])
        }
        s.shake(.tail, by: 16, beat: 2.8, 1.2, 3)
        s.move(.eyes, [(1.4, 0), (1.52, -1), (2.9, -1), (3.0, 0)])
        s.beam(3.5, 4.06)
        s.move(.lookX, [(leaves, 0), (leaves + 0.3, 7), (3.5, 6), (3.7, 0)])
        s.props = { t, pose, reach in
            let top = pose.crown(reach), k = ramp(t, 0.1, sits), off = ramp(t, leaves, leaves + 0.8)
            let hop = t > sits && t < leaves ? 7 * abs(sin(t * 8.7)) : 0, flaps = t < sits || t > leaves ? 0.75 + 0.25 * sin(t * 40) : 1
            var all = [item(.bird, Double(top.x) + 6 - 250 * (1 - k) + 300 * off, Double(top.y) + 6 - 170 * (1 - k) - 230 * off - hop, 1.3 * flaps, turn: Double(pose[.nod]) - 14 * arc(off, 0, 1), width: 1 / flaps, seen: 1 - ramp(t, 3.7, 3.95))]
            for i in 0..<5 {
                let a: Double = t - 1.2 - 0.36 * Double(i)
                guard a > 0, a < 1 else { continue }
                all.append(item(.note, Double(top.x) + 36 + 36 * a, Double(top.y) - 30 - 90 * a, 0.95 * ramp(a, 0, 0.12), turn: 12 * sin(a * 7), seen: 1 - ramp(a, 0.6, 1)))
            }
            return all
        }
        return s
    }

    /// Where is he? Under there. The hill comes nearer.
    static func dig() -> Script {
        var s = Script(length: 3.8, still: 2.4)
        let out = 1.36, lands = 1.86
        s.move(.near, [(0, -0.999), (out, -0.999), (out + 0.14, 0)])
        s.move(.y, [(0, 0), (out, 0), (out + 0.24, 130), (lands, 0)])
        s.move(.squash, [(out, 0), (out + 0.1, -0.16), (lands - 0.05, -0.05), (lands - 0.02, 0)])
        s.move(.eyes, [(0, -1), (out, -1), (out + 0.16, 0)])
        s.tuck(out + 0.06, lands - 0.14)
        s.thud(at: lands)
        s.shiver(2.24, 2.74)
        s.cheer(3.0, 3.74)
        let way = Track([(0, -1), (0.5, -0.4), (0.66, -0.42), (1.2, 0)], flying: true)
        s.props = { t, _, reach in
            let x = 112 + way.value(at: t) * reach
            var all: [Prop] = [item(.mound, x, floor + 4, 1.35 + 0.05 * sin(t * 40) + 0.4 * ramp(t, 1.2, out) - 0.7 * ramp(t, out, out + 0.2), turn: 2 * sin(t * 33), seen: 1 - ramp(t, 2.6, 3.1), far: t > out + 0.2)]
            // Behind it the ground is still loose.
            for i in 0..<9 {
                let born = 0.12 * Double(i), old = 112 + way.value(at: born) * reach
                if t > born + 0.08 { all.append(item(.mound, old - 24, floor + 4, 0.34, seen: 1 - ramp(t, born + 0.6, born + 1.3), far: true)) }
            }
            for i in 0..<7 { all += burst(.dirt, 3, at: 0.1 + 0.16 * Double(i), from: at(112 + way.value(at: 0.1 + 0.16 * Double(i)) * reach, floor - 30), now: t, speed: 170, lasts: 0.45, salt: i) }
            all += burst(.dirt, 18, at: out, from: at(112, floor - 20), now: t, speed: 400, lasts: 0.9, size: 1.3, area: CGSize(width: 40, height: 4), salt: 12)
            for i in 0..<3 { all += burst(.dirt, 5, at: 2.3 + 0.12 * Double(i), from: at(116, 90), now: t, speed: 280, lasts: 0.55, size: 0.8, spread: 1.3, salt: 30 + i) }
            return all
        }
        return s
    }

    /// It does not want to come out. It comes out.
    static func turnip() -> Script {
        var s = Script(length: 4.1, still: 1.5)
        let grips = 0.5, out = 2.0, sits = 2.3
        s.move(.x, [(0, -20), (grips, 0), (out, 0), (sits, -52), (3.2, -52), (3.6, 0)])
        s.move(.lookX, [(0, 7), (grips, 4), (out, 0)])
        s.move(.lookY, [(0, 5), (grips, 0)])
        // Three pulls.
        s.move(.lean, [(0.2, 0), (grips, 9), (0.8, -8), (0.96, 3), (1.24, -11), (1.4, 0), (out - 0.04, -17), (out + 0.1, -26), (sits, -20), (2.9, 0)])
        s.move(.crouch, [(0.2, 0), (grips, 12), (0.8, 6), (0.96, 10), (1.24, 6), (1.4, 10), (out, 5), (sits, 12), (2.9, 0)])
        s.move(.nod, [(0.2, 0), (grips, 8), (0.8, -6), (0.96, 4), (1.24, -8), (1.4, 2), (out - 0.04, -12), (sits, 6), (2.7, 0)])
        s.shake(.sway, by: 2, beat: 12, 1.5, out)
        s.move(.eyes, [(1.44, 0), (1.54, -1), (out, -1), (out + 0.1, 0)])
        s.move(.mood, [(1.4, 0), (1.5, -0.75), (out, -0.75), (out + 0.12, 0)])
        s.hold(.blush, 0.8, 0.9, 2.3, in: 0.5)
        s.move(.squash, [(sits - 0.04, 0), (sits + 0.08, 0.16), (sits + 0.26, -0.04), (sits + 0.4, 0)])
        s.shake(.tail, by: 22, beat: 3.4, 2.6, 4)
        s.trot(3.2, 3.6, beat: 3.2, strength: 0.6)
        s.move(.eyes, [(2.86, 0), (2.98, -1), (3.96, -1), (4.08, 0)])
        s.props = { t, pose, reach in
            let mouth = pose.bite(reach), k = ramp(t, out - 0.02, out + 0.16), tug = arc(t, 0.6, 1.0) + 1.3 * arc(t, 1.05, 1.45) + 1.8 * ramp(t, 1.5, out)
            // By its leaves.
            let place = mix(at(196, floor + 12 - 6 * tug), at(Double(mouth.x) + 14, Double(mouth.y) + 34), k)
            var all = [item(.turnip, Double(place.x), Double(place.y), 1.25, turn: -8 * tug * (1 - k) - 8 + Double(pose[.nod]) * 0.6), item(.mound, 196, floor + 8, 0.95 - 0.3 * k, seen: 1 - ramp(t, 3.0, 3.6))]
            all += burst(.dirt, 14, at: out, from: at(196, floor - 14), now: t, speed: 320, lasts: 0.75, size: 1.1, area: CGSize(width: 26, height: 4))
            return all + puffs(landing: sits, at: 52, 3, now: t, size: 0.9)
        }
        return s
    }

    /// He blows, it turns. He blows harder.
    static func pinwheel() -> Script {
        var s = Script(length: 4.0, still: 2.1)
        s.move(.x, [(0, -44), (3.0, -44), (3.4, 0)])
        s.move(.lookX, [(0.1, 0), (0.3, 6), (3.0, 6), (3.2, 0)])
        for (breath, k) in [(0.7, 0.6), (1.6, 1.0)] {
            s.move(.squash, [(breath - 0.4, 0), (breath - 0.04, -0.1 * k), (breath + 0.1, 0.08 * k), (breath + 0.5, 0)])
            s.move(.nod, [(breath - 0.4, 0), (breath - 0.04, -13 * k), (breath + 0.1, 7 * k), (breath + 0.4, 6 * k), (breath + 0.56, 0)])
            s.move(.headX, [(breath - 0.4, 0), (breath - 0.04, -8 * k), (breath + 0.1, 9 * k), (breath + 0.4, 8 * k), (breath + 0.56, 0)])
            s.move(.mouth, [(breath - 0.02, 0), (breath + 0.06, 0.35), (breath + 0.4, 0.3), (breath + 0.5, 0)])
            s.move(.blush, [(breath - 0.3, 0), (breath, 0.9 * k), (breath + 0.6, 0)])
        }
        // Now he turns with it.
        s.shake(.nod, by: 9, beat: 2, 2.3, 3.0)
        s.shake(.lookX, by: 4, beat: 2, 2.3, 3.0, phase: 0.25)
        s.trot(3.0, 3.4, beat: 3.2, strength: 0.6)
        s.beam(3.2, 3.96)
        let turn = Track([(0, 0), (0.75, 0), (1.3, 200), (1.6, 240), (1.9, 900), (2.6, 2300), (3.6, 3000)])
        s.props = { t, _, _ in
            let gone = 1 - ramp(t, 3.3, 3.8)
            var all = [item(.post, 216, floor, 0.86, seen: gone), item(.pinwheel, 216, floor - 100, 1.35, turn: turn.value(at: t), seen: gone)]
            for (k, breath) in [0.7, 1.6].enumerated() { all += puffs(4 + 3 * k, at: breath, over: 0.3, now: t, side: 1.6, size: 0.6 + 0.2 * Double(k)) { _ in at(140, 150) } }
            return all + burst(.spark, 11, at: 2.1, from: at(216, floor - 100), now: t, speed: 250, lasts: 0.7)
        }
        return s
    }

    /// Once. Twice. Then with a run-up.
    static func nut() -> Script {
        var s = Script(length: 4.0, still: 2.75)
        let hits = [0.72, 1.24, 2.16]
        s.move(.lookX, [(0, 7), (hits[2], 7), (hits[2] + 0.2, 4), (3.2, 0)])
        s.move(.lookY, [(0, 6), (1.5, 6), (1.7, 0), (2.0, 5), (3.0, 5), (3.2, 0)])
        for hit in hits.dropLast() {
            for part in [BoarPose.Part.lean] { s.move(part, [(hit - 0.3, 0), (hit - 0.1, -14), (hit, 5), (hit + 0.16, 0)]) }
            s.move(.footY(3), [(hit - 0.3, 0), (hit - 0.1, 34), (hit, 14), (hit + 0.1, 20), (hit + 0.2, 0)])
            s.move(.footX(3), [(hit - 0.3, 0), (hit - 0.1, 34), (hit, 48), (hit + 0.1, 40), (hit + 0.2, 0)])
        }
        s.move(.x, [(1.4, 0), (1.62, -46), (1.74, -46), (hits[2], 62), (2.4, 62), (2.9, 0)])
        s.trot(1.4, 1.66, beat: 4, strength: 0.6)
        s.jump(at: 1.76, height: 110, air: hits[2] - 1.76, windup: 0.12, tuck: 1.5)
        s.trot(2.46, 2.9, beat: 3.4, strength: 0.6)
        // One half for him.
        s.shake(.headY, by: 3.4, beat: 4.4, 2.96, 3.5)
        s.hold(.blush, 0.7, 2.9, 3.6)
        s.beam(3.4, 3.96)
        s.props = { t, _, _ in
            let open = ramp(t, hits[2], hits[2] + 0.22), jolt = hits.dropLast().map { 14 * arc(t, $0, $0 + 0.2) }.reduce(0, +)
            var all: [Prop] = []
            if t < hits[2] {
                all.append(item(.nut, 184, floor - 22 - jolt, 1.25, turn: 40 * arc(t, hits[0], hits[0] + 0.3) - 40 * arc(t, hits[1], hits[1] + 0.3)))
            } else {
                for side in [-1.0, 1] {
                    let gone = side < 0 ? 1 - ramp(t, 2.86, 3.0) : 1 - ramp(t, 3.4, 3.8)
                    all.append(item(.nutHalf, 184 + side * (16 + 34 * open), floor - 22 - 60 * arc(t, hits[2], hits[2] + 0.4), 1.25, turn: 30 * side * open, seen: gone))
                }
            }
            for (i, hit) in hits.enumerated() { all += burst(.spark, 4 + 5 * (i / 2), at: hit, from: at(184, floor - 40), now: t, speed: 180 + 60 * Double(i), lasts: 0.4, size: 0.8, salt: i) }
            return all + puffs(landing: hits[2], at: 166, now: t)
        }
        return s
    }
}
