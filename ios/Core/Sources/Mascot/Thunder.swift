import CoreGraphics
import Foundation

/// A medal for a quick start: lightning strikes him, he draws it into the sky himself, and his shadow comes too late.
extension Story {
    static func thunder() -> Script {
        var s = Script(length: 4.9, still: 3.75)
        let blow = Story.thunder.blow!, strike = blow.first!, hit = blow.time, lit = Story.thunder.medalLands
        let off = 1.0, comes = 1.2, top = 1.4, left = 1.53, right = 1.67
        s.move(.edge, [(0, -1), (0.3, 0)], flying: false)
        s.gallop(0, 0.32, beat: 5, strength: 1)
        // What was that rumble?
        s.move(.lookY, [(0.24, 0), (0.36, -8), (strike, -8), (strike + 0.06, 0)])
        s.move(.nod, [(0.24, 0), (0.38, -12), (strike - 0.02, -12), (strike + 0.05, 4), (0.86, 0), (0.95, 9), (off + 0.05, -4), (comes, 0)])
        s.move(.earLeft, [(0.26, 0), (0.36, -14), (strike, -14), (strike + 0.1, 0)])
        // It does not hurt. It goes into his mane.
        s.move(.y, [(strike, 0), (strike + 0.09, 30), (strike + 0.2, 0)])
        s.move(.squash, [(strike - 0.01, 0), (strike + 0.07, -0.16), (strike + 0.22, -0.05), (0.84, -0.04), (0.95, 0.17), (off + 0.07, -0.08), (comes, 0)])
        s.shake(.sway, by: 3.2, beat: 17, strike + 0.02, 0.92)
        s.shake(.headX, by: 2.6, beat: 19, strike + 0.02, 0.92, phase: 0.4)
        s.shake(.wind, by: 16, beat: 14, strike, 0.94)
        s.move(.flame, [(strike - 0.02, 0), (strike + 0.06, 1.2), (off, 1), (hit, 0.9), (hit + 0.3, 0.2), (lit - 0.06, 0)])
        s.move(.glow, [(strike - 0.02, 0), (strike + 0.05, 1), (hit + 0.1, 1), (lit - 0.08, 0)])
        s.move(.mouth, [(strike, 0), (strike + 0.08, 0.9), (0.84, 0.7), (0.95, 0)])
        for (i, x) in [(0, -12.0), (1, 12), (2, -14), (3, 12)] { s.move(.footX(i), [(strike, 0), (strike + 0.1, x), (0.9, x), (off, 0)]) }
        // Off, and out of sight before anybody sees it.
        s.move(.crouch, [(0.84, 0), (0.95, 14), (off + 0.04, 0)])
        s.move(.lean, [(0.84, 0), (0.95, -7), (off + 0.05, 5), (comes, 0)])
        s.move(.mood, [(0.84, 0), (0.94, -0.6), (hit, -0.6), (hit + 0.1, 0)])
        s.move(.edge, [(off, 0), (off + 0.18, 1), (comes, 1), (comes, 1), (top, 0)], flying: true)
        s.gallop(off, hit - 0.02, beat: 7, strength: 1.2)
        // From the upper right to the left, back to the right, and down: that is the sign.
        let xs = [(comes, 128.0), (top, 128), (left, -36), (right, 164), (hit, 0)], ys = [(comes, 330.0), (top, 330), (left, 138), (right, 192), (hit, 0)]
        s.move(.x, [(comes - 0.005, 0), (comes - 0.005, 128)] + xs.dropFirst(), flying: true)
        s.move(.y, [(comes - 0.005, 0), (comes - 0.005, 330)] + ys.dropFirst(), flying: true)
        s.move(.turn, [(comes - 0.012, 0), (comes - 0.002, 1), (left - 0.035, 1), (left + 0.04, 0), (right - 0.035, 0), (right + 0.04, 1), (hit - 0.11, 1), (hit - 0.03, 0)], flying: true)
        s.move(.spin, [(top - 0.02, 0), (top + 0.05, -34), (left - 0.015, -34), (left + 0.05, -12), (right - 0.03, -12), (right + 0.05, -40), (hit - 0.1, -34), (hit - 0.01, 0)])
        s.move(.wind, [(off, 0), (off + 0.08, -40), (hit, -40), (hit + 0.14, 20), (hit + 0.36, 0)])
        // Into the ground.
        s.move(.squash, [(hit - 0.03, 0), (hit + 0.05, 0.34), (hit + 0.17, -0.08), (hit + 0.3, 0)])
        s.move(.y, [(hit + 0.07, 0), (hit + 0.2, 26), (hit + 0.33, 0)])
        s.move(.lookY, [(hit + 0.12, 0), (hit + 0.24, -8), (lit + 0.2, -8), (lit + 0.5, 0)])
        hero(&s, lit: lit)
        // There is somebody still missing.
        let late = 2.84, there = 3.24, melts = 4.0
        s.move(.lookX, [(late, 0), (late + 0.14, -9), (melts, -9), (melts + 0.3, 0)])
        s.move(.lookY, [(melts, 0), (melts + 0.2, 5), (melts + 0.5, 0)])

        let way = (x: Track(xs, flying: true), y: Track(ys, flying: true))
        @Sendable func place(_ t: Double) -> CGPoint { CGPoint(x: 112 + way.x.value(at: t), y: 128 - way.y.value(at: t)) }
        @Sendable func ray(_ a: CGPoint, _ b: CGPoint, thick: Double, opacity: Double = 1, isBehind: Bool = true) -> Prop {
            var one = Prop(kind: .ray, at: a, turn: atan2(b.y - a.y, b.x - a.x) * 180 / .pi, opacity: opacity, isBehind: isBehind)
            one.bend = hypot(b.x - a.x, b.y - a.y)
            one.flap = thick
            return one
        }
        let shade = Track([(0, 112), (off + 0.3, 112), (off + 0.38, 96), (off + 0.72, 780)], flying: false)
        let back = Track([(late, -420), (there, -84), (there + 0.14, -106), (melts, -106), (melts + 0.4, 112)], flying: false)
        s.props = { t, pose, reach in
            var all: [Prop] = []
            // Clouds come together, and the last blow drives them apart.
            let gone = ramp(t, hit, hit + 0.45)
            if gone < 1 {
                for (i, (x, y, size, from)) in [(-70.0, -262.0, 1.5, -520.0), (330, -270, 1.6, 560), (130, -300, 1.9, -640), (-190, -300, 1.7, -420), (440, -305, 1.5, 460)].enumerated() {
                    let near = 1 - ramp(t, 0.02 + 0.03 * Double(i), 0.4 + 0.03 * Double(i))
                    let shaken = t > strike ? 9 * exp(-6 * (t - strike)) * sin((t - strike) * 40 + Double(i)) : 0
                    all.append(Prop(kind: .storm, at: CGPoint(x: x + from * near + (x - 120) * 2.4 * gone + shaken, y: y - 60 * gone), size: size * (1 + 0.02 * sin(t * 3 + Double(i) * 2)), opacity: max(0.012, (1 - near) * (1 - gone)), isBehind: true))
                }
            }
            // One flash for each of the two, and never more.
            for (time, much) in [(strike, 0.42), (hit, 0.34)] where t > time - 0.01 && t < time + 0.4 {
                all.append(Prop(kind: .flash, at: CGPoint(x: 120, y: 40), opacity: much * ramp(t, time - 0.01, time + 0.03) * (1 - ramp(t, time + 0.05, time + 0.4)), isBehind: true))
            }
            if t < 0.2 { all += [Prop(kind: .flash, at: CGPoint(x: 120, y: 40), opacity: 0.012, isBehind: true), ray(CGPoint(x: 100, y: 100), CGPoint(x: 120, y: 120), thick: 6, opacity: 0.012)] }

            // His shadow. It is still there when he is gone, and it cannot run as fast as he does.
            var dark = Prop(kind: .shade, at: CGPoint(x: 112, y: floor), isBehind: true)
            if t < off + 0.8 {
                dark.at.x = shade.value(at: t)
                dark.opacity = t < off ? 0.004 : 1
                // Startled. Then it understands.
                let jump = t > off + 0.1 ? 0.12 * exp(-9 * (t - off - 0.1)) * sin((t - off - 0.1) * 30) : 0
                dark.size = 1 + jump
                dark.width = (1 - jump) / dark.size
                dark.bend = ramp(t, off + 0.3, off + 0.42)
                dark.flap = max(0, t - off - 0.3) * 6
                all.append(dark)
                all += puffs(5, at: off + 0.4, over: 0.14, now: t, side: -1.6, size: 1) { u in CGPoint(x: 90 + 150 * u, y: floor) }
            } else if t > late {
                let away = ramp(t, melts, melts + 0.36)
                dark.at.x = back.value(at: t)
                dark.bend = 1 - ramp(t, there - 0.06, there + 0.06)
                dark.flap = min(t, there) * 6
                // Out of breath. And then it lies down where it belongs.
                let breath = 0.055 * sin((t - there) * 24) * ramp(t, there + 0.08, there + 0.2)
                dark.size = (1 + breath) * (1 - 0.93 * away)
                dark.width = (1 - breath) * (1 + 0.1 * away) / dark.size
                dark.opacity = 1 - ramp(t, melts + 0.26, melts + 0.5)
                all.append(dark)
                all += puffs(6, at: there - 0.08, over: 0.14, now: t, side: 1.6, size: 1.1) { u in CGPoint(x: -90 + 40 * u, y: floor) }
                for (i, at) in [there + 0.16, there + 0.42, there + 0.66].enumerated() {
                    all += burst(.drop, 2, at: at, from: CGPoint(x: i % 2 == 0 ? -140 : -20, y: 92), now: t, speed: 170, up: 1.2, lasts: 0.5, size: 1.1, side: i % 2 == 0 ? -0.8 : 0.5, salt: 60 + i)
                }
            }

            // From the clouds into his mane, twice as bright at first.
            if t > strike - 0.03, t < strike + 0.3 {
                let crown = pose.onHead(CGPoint(x: 120, y: 58), reach: reach), seen = 1 - ramp(t, strike + 0.1, strike + 0.3), down = ramp(t, strike - 0.03, strike + 0.01)
                var a = CGPoint(x: 176, y: -330)
                for (i, (x, y)) in [(118.0, -236.0), (168, -196), (96, -104), (146, -72)].map({ ($0.0, $0.1) }).enumerated() where Double(i) / 5 < down {
                    let b = CGPoint(x: x + 8 * (chance(i, Int(t * 24)) - 0.5), y: y)
                    all.append(ray(a, b, thick: 13 - Double(i), opacity: seen))
                    // A small one goes its own way.
                    if i == 0 || i == 2 { all.append(ray(b, CGPoint(x: b.x + (i == 0 ? -64 : -58), y: b.y + 62), thick: 5, opacity: seen * 0.8)) }
                    a = b
                }
                all.append(ray(a, crown, thick: 9, opacity: seen))
            }
            // It crackles around him as long as it lasts.
            let full = ramp(t, strike, strike + 0.05) * (1 - 0.6 * ramp(t, hit, hit + 0.2)) * (1 - ramp(t, lit + 0.6, lit + 1.5))
            if full > 0.02, abs(pose[.edge]) < 0.9 {
                let beat = Int(t * 16)
                for i in 0..<4 {
                    let angle = 2 * .pi * chance(i, beat), far = 74 + 26 * chance(i, beat + 7), at = CGPoint(x: 112 + far * cos(angle), y: 124 + 0.82 * far * sin(angle)).applying(pose.root(reach: reach))
                    let on = angle + (chance(i, beat + 3) - 0.5) * 2.4, long = 20 + 22 * chance(i, beat + 5), mid = CGPoint(x: at.x + long * cos(on), y: at.y + long * sin(on))
                    all.append(ray(at, mid, thick: 3.4, opacity: full, isBehind: i % 2 == 0))
                    all.append(ray(mid, CGPoint(x: mid.x + long * 0.8 * cos(on + 1.3), y: mid.y + long * 0.8 * sin(on + 1.3)), thick: 2.6, opacity: full, isBehind: i % 2 == 0))
                }
            }
            // Where he ran, the sky stays open for a moment.
            if t > off + 0.04, t < off + 0.34 {
                // It goes after him, and leaves his shadow alone.
                let far = 112 + (t < off + 0.18 ? pose[.edge] : 1) * reach + (t > off + 0.15 ? 60 : 0)
                let near = min(far, 196 + (far - 196) * ramp(t, off + 0.12, off + 0.34)), thin = 1 - ramp(t, off + 0.16, off + 0.34)
                if far > 200 { all.append(ray(CGPoint(x: near, y: 146), CGPoint(x: far, y: 146), thick: 15 * thin + 0.1, opacity: thin)) }
            }
            if t > comes, t < hit + 0.34 {
                let fades = 1 - ramp(t, hit + 0.06, hit + 0.34), thick = 17 + 16 * ramp(t, hit - 0.02, hit + 0.05)
                let ends = [comes, top, left, right, hit]
                for (from, to) in zip(ends, ends.dropFirst()) where t > from {
                    let a = from == comes ? CGPoint(x: 112 + 128 + reach, y: 128 - 330) : place(from)
                    let b = from == comes && t < to ? CGPoint(x: 112 + 128 + pose[.edge] * reach, y: 128 - 330) : place(min(t, to))
                    all.append(ray(a, b, thick: from == comes ? 17 : thick, opacity: from == comes ? fades * (1 - ramp(t, top + 0.1, top + 0.4)) : fades))
                }
                for (i, at) in [top, left, right].enumerated() { all += burst(.spark, 8, at: at, from: place(at), now: t, speed: 330, up: 0.5, fall: 500, lasts: 0.7, size: 1, spread: 1.4, isBehind: true, salt: 20 + i) }
            }
            // It strikes the ground.
            if t > strike { all.append(Prop(kind: .crater, at: CGPoint(x: 112, y: floor + 2), size: 1.05 * ramp(t, hit, hit + 0.06), turn: 1 - ramp(t, hit + 0.1, lit + 0.4), opacity: 1 - ramp(t, lit + 0.1, lit + 0.42), isBehind: true)) }
            for (time, large) in [(strike, 2.2), (hit, 5.2)] where t > time && t < time + 0.5 {
                let u = (t - time) / 0.5
                all.append(Prop(kind: .shock, at: CGPoint(x: 112, y: floor), size: 0.3 + large * (1 - (1 - u) * (1 - u)), opacity: (1 - u) * 0.9, isBehind: true))
            }
            all += burst(.spark, 14, at: strike, from: CGPoint(x: 118, y: 66), now: t, speed: 380, up: 1, lasts: 0.7, size: 1.1, spread: 1.4, isBehind: true, salt: 3)
            all += burst(.spark, 26, at: hit, from: CGPoint(x: 116, y: 150), now: t, speed: 640, up: 1.1, fall: 560, lasts: 1.1, size: 1.35, area: CGSize(width: 40, height: 20), spread: 1.3, isBehind: true, salt: 5)
            all += burst(.dirt, 14, at: hit, from: CGPoint(x: 112, y: floor - 4), now: t, speed: 460, up: 1.1, lasts: 0.8, size: 1.2, area: CGSize(width: 60, height: 2), spread: 1.2, salt: 9)
            for side in [-1.0, 1] { all += puffs(8, at: hit, over: 0.09, now: t, side: 3.6 * side, size: 1.7) { _ in CGPoint(x: 112 + 60 * side, y: floor) } }
            return all + cheer(at: lit, now: t)
        }
        return s
    }
}
