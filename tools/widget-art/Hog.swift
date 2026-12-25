// The pictures of the widget are not under the GPL: see ARTWORK.md.
import SwiftUI

/// The boar as a painter sees him: the same animal as in the app, with a body, hair, and the light of the place he is in.
struct Hog {
    enum Eyes { case open, glad, asleep, wink }

    var light = Light()

    static let fur = rgb(0xF28C42), pale = rgb(0xFFB672), deep = rgb(0xB9521F), cream = rgb(0xFFDDB3), ink = rgb(0x2B130B), snout = rgb(0xE58F78)
    static let ivory = rgb(0xFFFCF5), hoof = rgb(0x5E3628)

    // MARK: fire

    typealias Tongue = (x: Double, y: Double, length: Double, width: Double, lean: Double, bend: Double)

    /// Red, orange, yellow, one inside the other, and the air around them is lit.
    func fire(_ c: G, _ tongues: [Tongue], root: Double = 14, high: Double = 1, light air: Double = 0.7) {
        c.soft(13, .screen) { l in
            for t in tongues { l.fill(.tongue(t.x, t.y, t.length * high * 1.1 + root, t.width * 1.2, t.lean, t.bend), with: .color(rgb(0xFF6A1A, air))) }
        }
        for (part, low, top) in [(1.0, 0xE8481B, 0xD93412), (0.76, 0xFF9A2A, 0xFF7414), (0.48, 0xFFE58A, 0xFFC53D)] {
            for t in tongues {
                let path = Path.tongue(t.x, t.y, t.length * high * part + root, t.width * (0.25 + 0.75 * part), t.lean, t.bend * part)
                let a = t.lean * .pi / 180, l = t.length * high * part + root
                c.fill(
                    path,
                    with: .linearGradient(
                        Gradient(colors: [rgb(low), rgb(top)]), startPoint: at(t.x, t.y), endPoint: at(t.x + sin(a) * l, t.y - cos(a) * l)))
            }
        }
    }

    // MARK: head

    /// In its own units: the skull is 114 wide, and its middle is 0, 0. `turn` -1 looks to the left, 1 to the right; `up` 1 looks up.
    func head(
        _ c: G, turn: Double = 0.5, up: Double = 0, eyes: Eyes = .open, gaze: (Double, Double) = (0, 0), mouth: Double = 0, high: Double = 1,
        wind: Double = 0, ears: Double = 0, light air: Double = 0.7
    ) {
        let fx = 18 * turn, fy = -9 * up
        fire(
            c,
            [
                (-34 - 4 * turn, -20, 40, 33, -56 + wind, 14), (-19 - 3 * turn, -30, 54, 39, -38 + wind, 17), (0, -35, 62, 42, -16 + wind, 15),
                (18, -32, 50, 36, 6 + wind, 10),
            ], root: 18, high: high, light: air)
        for side in [-1.0, 1] {
            let x = side * 34 - 3 * turn, lean = side * (58 + ears) - 3
            c.solid(light) { l in l.fill(.tongue(x, -23, 60, 40, lean, 7 * side), with: .color(Hog.fur)) }
            c.fade(.tongue(x + side * 2, -23, 46, 23, lean, 5 * side), [rgb(0x8E3A1A), rgb(0xD0703A)])
        }
        let skull = Hog.skull
        c.solid(light) { l in
            l.fill(skull, with: .color(Hog.fur))
            // Light on the forehead and the cheeks, and hair that follows the round of the head.
            l.drawLayer { h in
                h.clip(to: skull)
                h.glow(-16 + 12 * turn, -30, 46, Hog.pale, 0.75, mode: .normal)
                h.glow(0, 62, 60, Hog.deep, 0.5, mode: .normal)
                hair(l: h, seed: 7, count: 210, in: CGRect(x: -72, y: -52, width: 144, height: 120)) { x, y in atan2(x, -y - 40) * 180 / .pi }
            }
        }
        // Red cheeks.
        for side in [-1.0, 1] { c.soft(3) { $0.oval(side * 43 + fx * 0.75, 20 + fy * 0.6, 19, 11, rgb(0xE8552F, 0.5)) } }

        let m = c.moved(fx * 0.95, fy)
        m.soft(5) { l in l.fill(Hog.muzzle, with: .color(rgb(0x8A3512, 0.55))) }
        m.solid(light, 0.7) { l in
            l.fade(Hog.muzzle, [rgb(0xFFEBCB), Hog.cream, rgb(0xF3B988)])
            var dice = Dice(3)
            for _ in 0..<22 {
                let x = dice.between(-26, 26)
                l.fill(.lock(x, dice.between(24, 50), dice.between(8, 14), 2.6, 180 - x * 0.7), with: .color(dice.roll() > 0.5 ? rgb(0xFFF6E4, 0.8) : rgb(0xE0A06C, 0.5)))
            }
        }
        // A lock of the flame falls on the forehead.
        c.drawLayer { b in
            b.clip(to: skull)
            for (part, color) in [(1.0, 0xE8481B), (0.74, 0xFF8A1F), (0.44, 0xFFD257)] {
                b.fill(.tongue(-10 + fx * 0.2, -56, 38 * part, 23 * part, 196, 9 * part), with: .color(rgb(color)))
                b.fill(.tongue(11 + fx * 0.2, -56, 33 * part, 21 * part, 168, 8 * part), with: .color(rgb(color)))
            }
        }

        eye(c, -31 + fx * 0.9, -5 + fy * 1.1, 1 + 0.08 * turn, eyes == .wink ? .open : eyes, gaze)
        eye(c, 31 + fx * 0.9, -5 + fy * 1.1, 1 - 0.08 * turn, eyes == .wink ? .glad : eyes, gaze)

        let n = c.moved(fx * 1.15, fy * 1.2)
        self.mouth(n, mouth)
        for side in [-1.0, 1] {
            let tusk = Path.tongue(side * 20, 42, 19, 10.5, side * 22, -3 * side)
            n.soft(1.5) { $0.fill(tusk.offsetBy(dx: 1, dy: 2), with: .color(rgb(0x7A3414, 0.5))) }
            n.fade(tusk, [Hog.ivory, Hog.ivory, rgb(0xE9C79A)])
            n.line(tusk, 0.9, rgb(0x9A5A30, 0.55))
        }
        let s = c.moved(fx * 1.35, fy * 1.35)
        let disc = Path(ellipseIn: CGRect(x: -23, y: 2, width: 46, height: 32))
        s.soft(3) { $0.fill(disc.offsetBy(dx: 0, dy: 4), with: .color(rgb(0x8A3512, 0.5))) }
        s.solid(light, 0.45) { $0.fade(disc, [rgb(0xF5AB94), Hog.snout, rgb(0xC9634E)]) }
        s.soft(1.2) { $0.oval(-3, 8, 24, 6, rgb(0xFFFFFF, 0.6)) }
        for x in [-8.5, 8.5] {
            s.oval(x, 19, 7.5, 11.5, rgb(0x3A160D))
            s.oval(x, 22.5, 5, 4, rgb(0x7E3A2A, 0.8))
        }
    }

    private func eye(_ c: G, _ x: Double, _ y: Double, _ size: Double, _ eyes: Eyes, _ gaze: (Double, Double)) {
        let e = c.moved(x, y, scale: size)
        switch eyes {
        case .glad, .asleep, .wink:
            var lid = Path()
            let bend = eyes == .asleep ? -8.0 : 8.0
            lid.move(to: at(-12, 2 + bend * 0.45))
            lid.addQuadCurve(to: at(12, 2 + bend * 0.45), control: at(0, 2 - bend * 1.5))
            e.line(lid, 5, Hog.ink)
        case .open:
            let ball = Path(ellipseIn: CGRect(x: -12, y: -15.5, width: 24, height: 31))
            e.soft(2.5) { $0.fill(ball.offsetBy(dx: 0, dy: 1.5), with: .color(rgb(0x8A3512, 0.6))) }
            e.fill(ball, with: .color(Hog.ink))
            e.drawLayer { l in
                l.clip(to: ball)
                // Brown light at the bottom of a dark eye: that is what makes it wet.
                l.glow(gaze.0 * 3, 14 + gaze.1 * 3, 15, rgb(0xC2602A), 1, mode: .normal)
                l.glow(gaze.0 * 3, 14, 7, rgb(0xFFB562), 0.7, mode: .normal)
                l.oval(gaze.0 * 4, gaze.1 * 4 - 1, 13, 17, rgb(0x1A0A06, 0.9))
            }
            e.oval(3.5 + gaze.0 * 4, -6.5 + gaze.1 * 4, 10, 10.5, Hog.ivory)
            e.oval(-4 + gaze.0 * 4, 5 + gaze.1 * 3, 5, 5, rgb(0xFFFFFF, 0.85))
        }
    }

    private func mouth(_ c: G, _ open: Double) {
        let from = at(-20, 39), to = at(20, 39)
        var smile = Path()
        smile.move(to: from)
        smile.addQuadCurve(to: to, control: at(0, 55 - 5 * open))
        if open > 0.02 {
            var gap = smile
            gap.addCurve(to: from, control1: at(17, 49 + 18 * open), control2: at(-17, 49 + 18 * open))
            c.fill(gap, with: .color(rgb(0x4A140C)))
            c.drawLayer { l in
                l.clip(to: gap)
                l.oval(0, 53 + 6 * open, 26, 19, rgb(0xF0705A))
                l.oval(-3, 48 + 6 * open, 12, 5, rgb(0xFFB3A0, 0.7))
            }
            c.line(gap, 2, Hog.ink)
        }
        c.line(smile, 3, Hog.ink)
    }

    static let skull: Path = {
        var all = Path(ellipseIn: CGRect(x: -57, y: -49, width: 114, height: 98))
        for (dx, y, length, lean) in [(41.0, 0.0, 26.0, 106.0), (39, 12, 30, 119), (32, 24, 32, 134), (23, 32, 30, 150)] {
            all = all.union(.tongue(-dx, y, length, 28, -lean, -5)).union(.tongue(dx, y, length, 28, lean, 5))
        }
        return all
    }()

    private static let muzzle: Path = {
        var all = Path(ellipseIn: CGRect(x: -38, y: 3, width: 76, height: 49))
        for (dx, length, lean) in [(-21.0, 21.0, 194.0), (-11, 27, 187), (0, 30, 180), (11, 27, 173), (21, 21, 166)] {
            all = all.union(.tongue(dx, 36, length, 23, lean, 0))
        }
        return all
    }()

    // MARK: body

    /// Hair on anything, laid the way `lean` says.
    func hair(_ c: G, in path: Path, seed: UInt64, count: Int, lean: @escaping (Double, Double) -> Double) {
        c.drawLayer { h in
            h.clip(to: path)
            hair(l: h, seed: seed, count: count, in: path.boundingRect, lean: lean)
        }
    }

    /// In little bunches: hair by hair it would be noise, and one wide stroke is a leaf.
    private func hair(l: G, seed: UInt64, count: Int, in box: CGRect, lean: (Double, Double) -> Double) {
        var dice = Dice(seed)
        for _ in 0..<count / 3 {
            let x = dice.between(box.minX, box.maxX), y = dice.between(box.minY, box.maxY), to = lean(x, y) + dice.between(-9, 9)
            let isLight = dice.roll() > 0.4, long = dice.between(8, 14)
            for k in -1...1 {
                l.fill(
                    .lock(x + Double(k) * 2.6, y + abs(Double(k)) * 1.6, long * (k == 0 ? 1 : 0.72), 1.7, to + Double(k) * 9),
                    with: .color(isLight ? rgb(0xFFC587, 0.6) : rgb(0xA8481C, 0.34)))
            }
        }
    }

    typealias Leg = (hip: (Double, Double), knee: (Double, Double), foot: (Double, Double), toe: Double)

    func hoof(_ c: G, _ foot: (Double, Double), toe: Double = 0) {
        c.moved(foot.0, foot.1, turn: toe).solid(light, 0.5) { l in
            var hoof = Path()
            hoof.move(to: at(-10, -6))
            hoof.addLine(to: at(10, -6))
            hoof.addQuadCurve(to: at(13, 9), control: at(14, 3))
            hoof.addLine(to: at(2.5, 9))
            hoof.addLine(to: at(0.5, 2))
            hoof.addLine(to: at(-1.5, 9))
            hoof.addLine(to: at(-13, 9))
            hoof.addQuadCurve(to: at(-10, -6), control: at(-14, 3))
            l.fill(hoof, with: .color(Hog.hoof))
        }
    }

    /// From the hip to the hoof, bent at the knee. Thick at the hip, thin above the hoof, where the hair hangs over it.
    func limb(_ leg: Leg, wide: Double = 38) -> Path {
        let (hip, knee, foot, _) = leg
        var left: [(Double, Double)] = [], right: [(Double, Double)] = []
        for i in 0...10 {
            let t = Double(i) / 10, u = 1 - t
            let x = u * u * hip.0 + 2 * u * t * knee.0 + t * t * foot.0, y = u * u * hip.1 + 2 * u * t * knee.1 + t * t * foot.1
            let dx = 2 * u * (knee.0 - hip.0) + 2 * t * (foot.0 - knee.0), dy = 2 * u * (knee.1 - hip.1) + 2 * t * (foot.1 - knee.1)
            let l = max(0.001, hypot(dx, dy)), w = (wide * u + 21 * t) / 2 + (t > 0.8 ? (t - 0.8) * 10 : 0)
            left.append((x - dy / l * w, y + dx / l * w))
            right.append((x + dy / l * w, y - dx / l * w))
        }
        var path = Path()
        path.addLines((left + right.reversed()).map { at($0.0, $0.1) })
        path.closeSubpath()
        for k in [-7.0, 0, 7] { path = path.union(.tongue(foot.0 + k, foot.1 - 3, 9, 9, 180, 0)) }
        return path.union(Path(ellipseIn: CGRect(x: hip.0 - wide / 2, y: hip.1 - wide / 2, width: wide, height: wide)))
    }

    /// The far legs behind, then the trunk and the near legs as one.
    func body(_ c: G, trunk: Path, far: [Leg], near: [Leg], wide: Double = 38, seed: UInt64 = 11, lean: @escaping (Double, Double) -> Double) {
        for leg in far {
            hoof(c, leg.foot, toe: leg.toe)
            c.solid(light, 0.8) { $0.fill(limb(leg, wide: wide - 4), with: .color(rgb(0xC0602B))) }
        }
        for leg in near { hoof(c, leg.foot, toe: leg.toe) }
        let all = near.reduce(trunk) { $0.union(limb($1, wide: wide)) }
        c.solid(light, 1.1) { l in
            l.fill(all, with: .color(Hog.fur))
            l.drawLayer { d in
                d.clip(to: all)
                // A thigh stands out from the belly.
                for leg in near { d.soft(4) { $0.stroke(limb(leg, wide: wide), with: .color(rgb(0x9A3F18, 0.38)), lineWidth: 4) } }
            }
            hair(l, in: all, seed: seed, count: 200, lean: lean)
        }
    }

    func trunk(_ c: G, _ path: Path, seed: UInt64 = 11, lean: @escaping (Double, Double) -> Double) {
        c.solid(light, 1.2) { l in
            l.fill(path, with: .color(Hog.fur))
            hair(l, in: path, seed: seed, count: 170, lean: lean)
        }
    }

    // MARK: whole figures

    /// On two legs or sitting, seen from the front; 0, 0 is the ground between his feet. He is 190 high without the mane.
    func upright(_ c: G, arms: [Leg], legs: [Leg], behind: Bool = false, wide: Double = 1) {
        fire(c, [(46 * wide, -28, 42, 24, 66, -14)], root: 12)
        let trunk = Path.smooth([
            (-22, -108), (22, -108), (44 * wide, -76), (55 * wide, -42), (46 * wide, -14), (0, -6), (-46 * wide, -14), (-55 * wide, -42), (-44 * wide, -76),
        ])
        body(c, trunk: trunk, far: behind ? arms : [], near: legs, wide: 40) { x, _ in 180 - x * 0.5 }
        // A light belly.
        c.drawLayer { l in
            l.clip(to: trunk)
            l.soft(5) { $0.oval(0, -40, 58 * wide, 66, rgb(0xFFDDB3, 0.85)) }
        }
        guard !behind else { return }
        for arm in arms {
            hoof(c, arm.foot, toe: arm.toe)
            let path = limb(arm, wide: 34)
            c.soft(4) { $0.fill(path.offsetBy(dx: 0, dy: 4), with: .color(rgb(0x5A1F10, 0.4))) }
            c.solid(light, 0.8) { l in
                l.fill(path, with: .color(Hog.fur))
                hair(l, in: path, seed: 17, count: 60) { _, _ in 180 }
            }
        }
    }
}
