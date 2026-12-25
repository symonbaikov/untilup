// The pictures of the widget are not under the GPL: see ARTWORK.md.
import SwiftUI

extension G {
    /// An alarm clock that rings, 116 wide, its middle at 0, 0.
    func clock(_ warm: Light) {
        let b = self
        // Twice more, as a shiver.
        for (a, o) in [(-9.0, 0.16), (9, 0.16)] { b.moved(0, 0, turn: a).oval(0, 0, 112, 112, rgb(0xFFF4C8, o)) }
        for side in [-1.0, 1] {
            b.solid(warm) { $0.fill(Path(roundedRect: CGRect(x: -6, y: 0, width: 12, height: 70), cornerRadius: 6).applying(CGAffineTransform(rotationAngle: side * -0.6)), with: .color(rgb(0x8A2A1A))) }
            let bell = b.moved(side * 34, -52, turn: side * 33)
            bell.solid(warm, 0.8) { l in
                var p = Path()
                p.move(to: at(-25, 8))
                p.addCurve(to: at(25, 8), control1: at(-25, -28), control2: at(25, -28))
                p.closeSubpath()
                l.fill(p, with: .color(rgb(0xFFC53D)))
                l.fill(Path(roundedRect: CGRect(x: -28, y: 5, width: 56, height: 7), cornerRadius: 3.5), with: .color(rgb(0xFFDE7A)))
            }
        }
        b.solid(warm) { l in
            l.fill(Path(roundedRect: CGRect(x: -4, y: -72, width: 8, height: 20), cornerRadius: 3), with: .color(rgb(0x8A2A1A)))
            l.oval(0, -74, 20, 14, rgb(0xE8481B))
        }
        b.solid(warm) { $0.oval(0, 0, 116, 116, rgb(0xE8381B)) }
        b.solid(Light(dx: 0.5, dy: 0.86, rim: .white, bright: 0.7, edge: 1.5, shade: rgb(0xC98A5A), dark: 0.5, depth: 8)) { $0.oval(0, 0, 88, 88, rgb(0xFFF6E4)) }
        for i in 0..<12 {
            let a = Double(i) * .pi / 6
            b.oval(cos(a) * 36, sin(a) * 36, i % 3 == 0 ? 5 : 3, i % 3 == 0 ? 5 : 3, rgb(0x8A2A1A))
        }
        var bolt = Path()
        bolt.addLines([at(6, -24), at(-15, 4), at(-2, 4), at(-7, 24), at(15, -5), at(2, -5)])
        bolt.closeSubpath()
        b.solid(warm, 0.5) { l in
            l.fill(bolt, with: .color(rgb(0xFF6A1A)))
            l.line(bolt, 5, rgb(0xFF6A1A))
        }
        for side in [-1.0, 1] {
            for (r, wide) in [(84.0, 24.0), (98, 32)] {
                var p = Path()
                p.addArc(center: .zero, radius: r, startAngle: .degrees(side > 0 ? -wide : 180 - wide), endAngle: .degrees(side > 0 ? wide : 180 + wide), clockwise: false)
                b.line(p, 5, rgb(0xFFF6D8, r > 90 ? 0.6 : 0.95))
            }
        }
    }
}

@MainActor let night: [Scene] = [
    // A stick, a marshmallow, and patience.
    Scene(name: "camp", ground: 0x201F4C) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.71, x = s.isWide ? 276.0 : 118
        c0.sky(s, [(0, 0x0B1033), (0.6, 0x1B2A66), (1, 0x3B4B8E)])
        c0.stars(s, s.isWide ? 60 : 34, seed: 71, down: 92)
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        var dice = Dice(6)
        for (y, high, color) in [(140.0, 66.0, 0x1A2C62), (152, 84, 0x101B47)] {
            for i in 0..<Int((w + 160) / 24) { c.pine(-140 + Double(i) * 24 + dice.between(-7, 7), y, high + dice.between(-18, 14), rgb(color)) }
        }
        c.fade(.land([(-140, 138), (x - 60, 134), (w + 50, 138)], down: h + 10), [rgb(0x24244F), rgb(0x0C0E2A)])
        let fx = x - 74
        c.glow(fx, 134, 130, rgb(0xFF8A2A), 0.75)
        c.soft(8) { $0.oval(fx + 8, 154, 160, 26, rgb(0xFF9A3C, 0.45)) }
        if boar {
            var hog = Hog()
            // Lit by the fire, from the left and below; the rest of him is night.
            hog.light = Light(dx: -0.95, dy: 0.12, rim: rgb(0xFFD98A), bright: 1, edge: 5, shade: rgb(0x0C1140), dark: 0.8, depth: 22, air: rgb(0x2A1A50, 0.12))
            let b = c.moved(x + 14, 158, scale: 0.66)
            b.soft(5) { $0.oval(16, 0, 150, 16, rgb(0x03051A, 0.8)) }
            hog.upright(
                b, arms: [((22, -60), (34, -30), (24, -9), 4)],
                legs: [((-36, -26), (-62, -20), (-56, -7), -12), ((36, -26), (60, -18), (52, -7), 12)], wide: 1.05)
            // The arm with the stick.
            b.line(Path { $0.move(to: at(-34, -66)); $0.addLine(to: at(-108, -74)) }, 4, rgb(0x7A4A2A))
            let arm = hog.limb(((-26, -76), (-34, -48), (-54, -64), 80), wide: 32)
            hog.hoof(b, (-56, -65), toe: 80)
            b.solid(hog.light, 0.8) { $0.fill(arm, with: .color(Hog.fur)) }
            b.moved(-116, -76, turn: 6).solid(Light(dx: 0.1, dy: 0.95, rim: rgb(0xFFC98A), bright: 1, edge: 3, shade: rgb(0xA98BB8), dark: 0.5, depth: 7)) {
                $0.fill(Path(roundedRect: CGRect(x: -13, y: -11, width: 26, height: 22), cornerRadius: 8), with: .color(rgb(0xFFF4E8)))
            }
            hog.head(b.moved(-6, -124, turn: -7), turn: -0.65, up: -0.25, gaze: (-0.6, 0.6), mouth: 0.3, high: 0.95, wind: 5, ears: -2)
        }
        // The fire, in front.
        for (lx, lean) in [(-15.0, -16.0), (15, 16), (0, 0)] {
            c.moved(fx + lx * 0.4, 157, turn: lean).solid(Light(dx: 0, dy: -1, rim: rgb(0xFFB860), bright: 1, edge: 2, shade: rgb(0x1A0A10), dark: 0.6, depth: 5)) {
                $0.fill(Path(roundedRect: CGRect(x: -25, y: -5, width: 50, height: 10), cornerRadius: 5), with: .color(rgb(0x7A4526)))
            }
        }
        Hog().fire(c, [(fx - 13, 152, 24, 20, -14, 5), (fx + 13, 152, 26, 20, 12, -5), (fx, 152, 44, 27, 3, 6)], root: 3, light: 0.9)
        for i in 0..<14 { c.glow(fx + dice.between(-30, 34), 96 - Double(i) * 6.5, dice.between(2, 4.5), rgb(0xFFC45A), 1) }
    },
    // Fishing, where the good ones are.
    Scene(name: "moon", alsoEmpty: true) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.71, x = s.isWide ? 268.0 : 110
        c0.sky(s, [(0, 0x0A0B2E), (0.55, 0x2A1F6E), (1, 0x6A3FA8)])
        c0.stars(s, s.isWide ? 90 : 46, seed: 33, down: 150)
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x + 12, 96, 130, rgb(0xFFE9A8), 0.55)
        // The sickle lies on its back.
        var sickle = Path()
        let m = at(x + 14, 86)
        sickle.addArc(center: m, radius: 72, startAngle: .degrees(4), endAngle: .degrees(196), clockwise: false)
        sickle.addQuadCurve(to: at(m.x + 71.8, m.y + 5), control: at(m.x + 10, m.y + 74))
        sickle.closeSubpath()
        c.solid(Light(dx: -0.4, dy: 0.9, rim: rgb(0xFFFBE8), bright: 1, edge: 4, shade: rgb(0xC98A4A), dark: 0.55, depth: 16)) { l in
            l.fill(sickle, with: .color(rgb(0xFFE08A)))
            for (px, py, r) in [(-22.0, 56.0, 7.0), (14, 62, 5), (44, 44, 6), (-48, 36, 4)] { l.oval(m.x + px, m.y + py, 2 * r, 1.5 * r, rgb(0xE9BC62, 0.8)) }
        }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.1, dy: 0.99, rim: rgb(0xFFEFB0), bright: 0.95, edge: 3.4, shade: rgb(0x1C1258), dark: 0.62, depth: 16, air: rgb(0x3A2A90, 0.1))
            let b = c.moved(x + 14, 131, scale: 0.58)
            hog.upright(
                b, arms: [((22, -60), (30, -34), (20, -14), 4)],
                legs: [((-30, -22), (-54, -10), (-50, 18), 6), ((26, -22), (40, -6), (30, 22), 0)])
            let tip = at(-150, -128)
            b.line(Path { $0.move(to: at(-30, -66)); $0.addQuadCurve(to: tip, control: at(-96, -120)) }, 3.6, rgb(0x9A5A2A))
            hog.hoof(b, (-46, -74), toe: 70)
            b.solid(hog.light, 0.8) { $0.fill(hog.limb(((-24, -80), (-28, -52), (-44, -72), 70), wide: 32), with: .color(Hog.fur)) }
            b.line(Path { $0.move(to: tip); $0.addLine(to: at(-150, -30)) }, 1.2, rgb(0xFFFFFF, 0.75))
            b.glow(-150, -14, 46, rgb(0xFFE27A), 0.9)
            b.solid(Light(dx: -0.4, dy: -0.9, rim: .white, bright: 1, edge: 2, shade: rgb(0xE07A1A), dark: 0.6, depth: 7)) { l in
                let star = Path.star(-150, -14, 20, 9.5, points: 5)
                l.fill(star, with: .color(rgb(0xFFD257)))
                l.line(star, 5, rgb(0xFFD257))
            }
            hog.head(b.moved(-4, -124, turn: -6), turn: -0.6, up: -0.1, gaze: (-0.7, 0.5), mouth: 0.6, high: 0.95, wind: 8, ears: 0)
        }
        let mist = Light(dx: 0, dy: -1, rim: rgb(0xFFE9C8), bright: 0.5, edge: 1.5, shade: rgb(0x3A2380), dark: 0.6, depth: 12)
        c.cloud(x - 110, 160, 0.7, mist, rgb(0x8C62C8))
        c.cloud(x + 78, 164, 0.85, mist, rgb(0x9A6CD2))
        c.cloud(x - 18, 174, 0.9, mist, rgb(0x7C54BA))
    },
]

@MainActor let moments: [Scene] = [
    // A few minutes before: he knows.
    Scene(name: "ready") { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.66, x = s.isWide ? 258.0 : 92
        c0.sky(s, [(0, 0x6E0F3C), (0.55, 0xC4213C), (1, 0xFF7A2A)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.rays(x, 150, 18, rgb(0xFFC23D, 0.17), turn: 0.25)
        c.glow(x, 120, 150, rgb(0xFFC04A), 0.75)
        var dice = Dice(4)
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.1, dy: -0.99, rim: rgb(0xFFF3B0), bright: 1, edge: 4, shade: rgb(0x5A0A3A), dark: 0.6, depth: 16)
            // Only what fits over the edge.
            hog.head(c.moved(x, 144, scale: 1.24), turn: -0.12, up: 0.55, gaze: (-0.25, -0.75), mouth: 0, high: 1.3, ears: -16)
        }
        let ledge = Path(roundedRect: CGRect(x: -140, y: 154, width: w + 250, height: 60), cornerRadius: 8)
        c.solid(Light(dx: 0, dy: -1, rim: rgb(0xFFD98A), bright: 1, edge: 2.4, shade: rgb(0x2A0626), dark: 0.6, depth: 12)) { $0.fill(ledge, with: .color(rgb(0x7A1440))) }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.1, dy: -0.99, rim: rgb(0xFFF3B0), bright: 1, edge: 3, shade: rgb(0x5A0A3A))
            for side in [-1.0, 1] {
                let p = c.moved(x + side * 60, 150, turn: side * 6, scale: 1.15)
                p.soft(3) { $0.oval(0, 10, 30, 8, rgb(0x2A0626, 0.7)) }
                p.solid(hog.light, 0.8) { $0.fill(.smooth([(-15, 2), (-14, -9), (0, -14), (14, -9), (15, 2), (0, 5)]), with: .color(Hog.fur)) }
                hog.hoof(p, (0, 4))
            }
        }
        for _ in 0..<26 { c.glow(x + dice.between(-120, 100), dice.between(-20, 140), dice.between(2, 5), rgb(0xFFD86A), 1) }
    },
    // It rings. Nobody is in this one: that is up to you.
    Scene(name: "ring", ground: 0xA32A12) { c0, s, _ in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.64, x = s.isWide ? 268.0 : 100, y = 98.0
        c0.sky(s, [(0, 0x9A1A10), (0.5, 0xF04A18), (1, 0xFF9A2E)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.rays(x, y, 16, rgb(0xFFE27A, 0.32), turn: 0.4)
        c.glow(x, y, 120, rgb(0xFFF0A8), 0.8)
        let warm = Light(dx: -0.5, dy: -0.86, rim: rgb(0xFFF8DC), bright: 1, edge: 3, shade: rgb(0x7A0F1E), dark: 0.6, depth: 14)
        c.soft(6) { $0.oval(x, 164, 120, 14, rgb(0x6A0F10, 0.6)) }
        let b = c.moved(x, y, turn: 9)
        b.clock(warm)
    },
    // The day counts.
    Scene(name: "party", ground: 0x8A1C78) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.64, x = s.isWide ? 262.0 : 96
        c0.sky(s, [(0, 0x3A0F6E), (0.6, 0xA01E8A), (1, 0xF0508A)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.rays(x, 100, 16, rgb(0xFFB8E0, 0.17), turn: 0.1)
        c.glow(x, 90, 140, rgb(0xFFD0A8), 0.75)
        var dice = Dice(90)
        func paper(_ n: Int, _ size: ClosedRange<Double>, _ blur: Double) {
            c.soft(blur) { l in
                for _ in 0..<n {
                    let p = l.moved(dice.between(x - 210, w + 20), dice.between(-30, h), turn: dice.between(0, 360)), r = dice.between(size.lowerBound, size.upperBound)
                    let color = rgb([0xFFD257, 0x5BE0D0, 0xFFFFFF, 0xFF8A1F, 0x7C9BFF, 0xFF6AA8][Int(dice.roll() * 6)])
                    if dice.roll() > 0.35 { p.fill(Path(roundedRect: CGRect(x: -r, y: -r * 0.45, width: 2 * r, height: r * 0.9), cornerRadius: 1), with: .color(color)) } else { p.oval(0, 0, r * 1.3, r * 1.3, color) }
                }
            }
        }
        paper(60, 1.6...3.4, 0.2)
        c.soft(6) { $0.oval(x, 166, 90, 10, rgb(0x3A0A4A, 0.7)) }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: -0.35, dy: -0.93, rim: rgb(0xFFF6D8), bright: 1, edge: 3.2, shade: rgb(0x5A0F5E), dark: 0.55, depth: 14)
            let b = c.moved(x, 146, turn: 7, scale: 0.68)
            hog.upright(
                b, arms: [((-34, -88), (-84, -86), (-92, -136), 158), ((34, -88), (84, -84), (96, -128), -158)],
                legs: [((-28, -28), (-62, -14), (-66, 12), 34), ((28, -28), (56, 2), (40, 22), -14)])
            hog.head(b.moved(0, -120, turn: -4), turn: -0.1, up: 0.3, eyes: .glad, mouth: 1, high: 1.2, ears: 14)
        }
        paper(9, 5...8, 1.6)
    },
    // Nothing rings.
    Scene(name: "sleep", ground: 0x34508F) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.66, x = s.isWide ? 258.0 : 98
        c0.sky(s, [(0, 0x101B4E), (0.6, 0x32509A), (1, 0x8AA8DC)])
        c0.stars(s, s.isWide ? 60 : 32, seed: 12, down: 110)
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x + 70, 20, 90, rgb(0xFFF2C8), 0.8)
        c.solid(Light(dx: 0.5, dy: -0.8, rim: .white, bright: 0.8, edge: 2, shade: rgb(0xD8B878), dark: 0.4, depth: 8)) { $0.oval(x + 74, 20, 38, 38, rgb(0xFFF1C4)) }
        let bed = Light(dx: 0.45, dy: -0.89, rim: .white, bright: 0.9, edge: 2.4, shade: rgb(0x5A74BE), dark: 0.7, depth: 18)
        c.cloud(x - 130, 116, 0.42, bed, rgb(0xC8D6F6))
        c.solid(bed) { l in
            for (cx, cy, r) in [(-84.0, 150.0, 25.0), (-48, 142, 28), (-8, 146, 30), (36, 142, 30), (74, 148, 27), (102, 158, 20)] { l.oval(x + cx, cy, 2 * r, 2 * r, rgb(0xEAF0FF)) }
        }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.5, dy: -0.86, rim: rgb(0xFFF6DA), bright: 0.95, edge: 3, shade: rgb(0x1E2468), dark: 0.6, depth: 15, air: rgb(0x3A50A8, 0.1))
            let b = c.moved(x + 14, 138, scale: 0.72)
            b.soft(6) { $0.oval(-6, -2, 180, 22, rgb(0x35478F, 0.6)) }
            hog.fire(b, [(82, -22, 32, 22, 76, -12)], root: 10, light: 0.45)
            hog.fire(b, [(18, -62, 28, 28, 14, -8), (42, -56, 28, 26, 30, -10), (-6, -62, 28, 28, 0, 6)], root: 12, light: 0.45)
            hog.body(
                b, trunk: .smooth([(-44, -20), (-28, -58), (14, -76), (58, -66), (88, -34), (86, -8), (40, 2), (-20, 2)]), far: [],
                near: [((62, -26), (74, 4), (44, -3), 78)], wide: 50) { x, _ in 120 + x * 0.2 }
            hog.hoof(b, (-62, -1), toe: -78)
            b.solid(hog.light, 0.8) { $0.fill(hog.limb(((-18, -20), (-40, -4), (-56, -4), 0), wide: 30), with: .color(Hog.fur)) }
            hog.head(b.moved(-52, -40, turn: -13, scale: 0.92), turn: -0.35, up: -0.35, eyes: .asleep, mouth: 0, high: 0.62, wind: 24, ears: 22)
            // The bubble that goes in and out.
            let r = 13.0, bx = -82.0, by = -10.0
            b.oval(bx, by, 2 * r, 2 * r, rgb(0xCFE8FF, 0.45))
            b.line(Path(ellipseIn: CGRect(x: bx - r, y: by - r, width: 2 * r, height: 2 * r)), 1.4, rgb(0xFFFFFF, 0.9))
            b.oval(bx - 5, by - 6, 8, 5, rgb(0xFFFFFF, 0.95))
        }
        c.solid(bed) { l in
            for (cx, cy, r) in [(-104.0, 172.0, 22.0), (-66, 170, 24), (-26, 174, 25), (18, 170, 25), (62, 172, 25), (104, 172, 24)] { l.oval(x + cx, cy, 2 * r, 2 * r, rgb(0xF4F7FF)) }
        }
        c.cloud(x - 190, 172, 0.7, bed, rgb(0xE2EAFF))
    },
    // A day off.
    Scene(name: "beach", ground: 0x0A6A8C) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.59, x = s.isWide ? 258.0 : 92
        c0.sky(s, [(0, 0x0878A8), (0.55, 0x38C0C8), (1, 0xFFE9B0)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x + 10, 60, 140, rgb(0xFFF4C0), 0.8)
        c.fade(.land([(-140, 104), (x, 104), (w + 40, 104)], down: 150), [rgb(0x1AA5B8), rgb(0x7FE3D4)])
        c.soft(0.5) { l in for (a, y) in [(x - 60, 112.0), (x + 40, 118), (x - 150, 120)] { l.oval(a, y, 60, 1.8, rgb(0xFFFFFF, 0.7)) } }
        let sun = Light(dx: 0.2, dy: -0.97, rim: rgb(0xFFFBE0), bright: 0.95, edge: 2.4, shade: rgb(0xB06A3A), dark: 0.5, depth: 16)
        c.solid(sun) { $0.fill(.land([(-140, 146), (x - 80, 138), (x + 20, 144), (w + 50, 134)], down: h + 10), with: .color(rgb(0xF6D08C))) }
        // Two palms, and what hangs between them.
        func palm(_ px: Double, _ lean: Double) {
            var trunk: [(Double, Double)] = [], back: [(Double, Double)] = []
            for i in 0...8 {
                let t = Double(i) / 8, tx = px + lean * t * t, ty = 152 - 150 * t
                trunk.append((tx - 5 + 1.5 * t, ty))
                back.append((tx + 5 - 1.5 * t, ty))
            }
            c.solid(sun, 0.5) { $0.fill(.smooth(trunk + back.reversed()), with: .color(rgb(0xA0683A))) }
            for i in 1..<9 { c.line(Path { $0.move(to: at(px + lean * pow(Double(i) / 9, 2) - 4, 152 - 150 * Double(i) / 9)); $0.addLine(to: at(px + lean * pow(Double(i) / 9, 2) + 4, 150 - 150 * Double(i) / 9)) }, 1.2, rgb(0x6A3E20, 0.7)) }
            let top = c.moved(px + lean, 2)
            for a in [-108.0, -72, -34, 30, 70, 106, 140, -140] {
                top.solid(Light(dx: 0.2, dy: -0.97, rim: rgb(0xE8FFB0), bright: 0.8, edge: 1.4, shade: rgb(0x0B4A3A), dark: 0.6, depth: 6)) {
                    $0.fill(.tongue(0, 0, 56, 17, a, a > 0 ? 15 : -15), with: .color(rgb(0x2E9A58)))
                }
            }
        }
        palm(x - 96, 14)
        palm(x + 98, -16)
        let left = at(x - 87, 66), right = at(x + 88, 62)
        var back = Path()
        back.move(to: left)
        back.addQuadCurve(to: right, control: at(x, 122))
        back.addQuadCurve(to: left, control: at(x, 152))
        c.solid(sun, 0.6) { $0.fill(back, with: .color(rgb(0xC92F5E))) }
        c.soft(6) { $0.oval(x, 154, 130, 9, rgb(0x9A6A3A, 0.6)) }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.2, dy: -0.97, rim: rgb(0xFFFBE0), bright: 1, edge: 3, shade: rgb(0x6A1F4A), dark: 0.5, depth: 13)
            let b = c.moved(x + 6, 104, turn: 3, scale: 0.6)
            hog.fire(b, [(78, 6, 38, 24, 58, -12)], root: 10)
            hog.body(
                b, trunk: .smooth([(-50, 14), (-36, -18), (6, -30), (50, -24), (80, 0), (70, 26), (0, 34)]), far: [((60, -4), (104, -18), (112, -42), 150)],
                near: [((48, 2), (84, -30), (84, -54), 168)], wide: 40) { _, _ in 90 }
            b.drawLayer { $0.soft(5) { $0.oval(14, 0, 74, 34, rgb(0xFFDDB3, 0.8)) } }
            // The front leg hangs out.
            let arm = hog.limb(((-20, 6), (-14, 48), (-22, 72), 0), wide: 32)
            hog.hoof(b, (-22, 74), toe: 6)
            b.solid(hog.light, 0.8) { $0.fill(arm, with: .color(Hog.fur)) }
        }
        var front = Path()
        front.move(to: left)
        front.addQuadCurve(to: right, control: at(x + 4, 142))
        front.addQuadCurve(to: left, control: at(x + 2, 178))
        c.solid(sun, 0.7) { l in
            l.fill(front, with: .color(rgb(0xF2477A)))
            l.drawLayer { g in
                g.clip(to: front)
                for i in 0..<9 where i % 2 == 0 { g.fill(Path(CGRect(x: x - 92 + Double(i) * 21, y: 40, width: 10, height: 130)), with: .color(rgb(0xFFE2A0))) }
            }
        }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.2, dy: -0.97, rim: rgb(0xFFFBE0), bright: 1, edge: 3, shade: rgb(0x6A1F4A), dark: 0.5, depth: 13)
            hog.head(c.moved(x - 34, 82, turn: -16, scale: 0.57), turn: -0.1, up: 0.1, eyes: .asleep, mouth: 0.3, high: 0.9, wind: -8, ears: 18)
        }
    },
]
