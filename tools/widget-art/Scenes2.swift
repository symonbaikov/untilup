// The pictures of the widget are not under the GPL: see ARTWORK.md.
import SwiftUI

@MainActor let scenes = first + day + night + moments

extension G {
    func cloud(_ x: Double, _ y: Double, _ size: Double, _ light: Light, _ color: Color = .white) {
        moved(x, y, scale: size).solid(light) { l in
            for (cx, cy, r) in [(-34.0, 2.0, 15.0), (-14, -8, 21), (12, -12, 25), (36, 0, 16), (54, 6, 10), (-52, 7, 9)] { l.oval(cx, cy, 2 * r, 2 * r, color) }
            l.fill(Path(roundedRect: CGRect(x: -60, y: 2, width: 122, height: 15), cornerRadius: 7.5), with: .color(color))
        }
    }

    func stars(_ s: CGSize, _ count: Int, seed: UInt64, down: Double) {
        var dice = Dice(seed)
        for i in 0..<count {
            let x = dice.between(0, s.width), y = dice.between(0, down), a = dice.between(0.3, 1)
            if i % 9 == 0 {
                glow(x, y, 7, rgb(0xCFE0FF), 0.7)
                fill(.star(x, y, 4.2, 1), with: .color(rgb(0xFFFFFF, a)))
            } else {
                oval(x, y, 1.3, 1.3, rgb(0xFFFFFF, a))
            }
        }
    }

    /// Beams from one point.
    func rays(_ x: Double, _ y: Double, _ count: Int, _ color: Color, turn: Double = 0, soft r: Double = 1) {
        soft(r) { l in
            for i in 0..<count {
                let a = (Double(i) + turn) / Double(count) * 2 * .pi, b = a + .pi / Double(count)
                var p = Path()
                p.addLines([at(x, y), at(x + cos(a) * 600, y + sin(a) * 600), at(x + cos(b) * 600, y + sin(b) * 600)])
                p.closeSubpath()
                l.fill(p, with: .color(color))
            }
        }
    }

    func pine(_ x: Double, _ y: Double, _ high: Double, _ color: Color) {
        for (i, w) in [(0.0, 0.5), (1, 0.4), (2, 0.28)] {
            let foot = y - high * 0.24 * i, wide = high * w
            var p = Path()
            p.move(to: at(x - wide / 2, foot))
            p.addQuadCurve(to: at(x, foot - high * 0.52), control: at(x - wide * 0.12, foot - high * 0.16))
            p.addQuadCurve(to: at(x + wide / 2, foot), control: at(x + wide * 0.12, foot - high * 0.16))
            p.addQuadCurve(to: at(x - wide / 2, foot), control: at(x, foot + high * 0.07))
            fill(p, with: .color(color))
        }
    }
}

@MainActor let day: [Scene] = [
    // Somebody has landed on his nose.
    Scene(name: "meadow", ground: 0x2A6B45) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.70, x = s.isWide ? 264.0 : 104
        c0.sky(s, [(0, 0x0B6E8A), (0.5, 0x2FA9A6), (1, 0xD9F0A8)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x + 60, 26, 150, rgb(0xFFF7BE), 0.85)
        c.cloud(x - 96, 62, 0.42, Light(dx: 0.5, dy: -0.85, rim: .white, bright: 0.5, edge: 1, shade: rgb(0x58B5B0), dark: 0.5, depth: 8), rgb(0xF2FFF2))
        c.fade(.land([(-140, 118), (x - 130, 104), (x - 40, 116), (x + 40, 98), (w + 40, 110)], down: h + 5), [rgb(0x6BBF7E), rgb(0x3F9A6B)])
        c.fade(.land([(-140, 142), (x - 100, 130), (x, 138), (w + 40, 126)], down: h + 5), [rgb(0x86C84E), rgb(0x2F7F4F)])
        var dice = Dice(8)
        func grass(_ l: G, _ y: Double, _ n: Int, _ high: ClosedRange<Double>, _ colors: [Int]) {
            for _ in 0..<n * 5 / 4 {
                let gx = dice.between(-110, w + 10)
                l.fill(.tongue(gx, y + dice.between(-3, 6), dice.between(high.lowerBound, high.upperBound), 4.6, dice.between(-22, 22), dice.between(-3, 3)), with: .color(rgb(colors[Int(dice.roll() * Double(colors.count))])))
            }
        }
        func flower(_ l: G, _ fx: Double, _ fy: Double, _ size: Double, _ color: Int) {
            for i in 0..<5 {
                let a = Double(i) / 5 * 2 * .pi
                l.oval(fx + cos(a) * 3.4 * size, fy + sin(a) * 3.4 * size, 5 * size, 5 * size, rgb(color))
            }
            l.oval(fx, fy, 4 * size, 4 * size, rgb(0xFFC83D))
        }
        grass(c, 150, 90, 8...16, [0x5FAE45, 0x7CC24F, 0x4A9A48])
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.6, dy: -0.8, rim: rgb(0xFFFBD8), bright: 1, edge: 3, shade: rgb(0x7A2A2A), dark: 0.5, depth: 13)
            let b = c.moved(x, 162, turn: 0, scale: 0.68)
            b.soft(5) { $0.oval(-4, 2, 140, 18, rgb(0x14472F, 0.55)) }
            hog.upright(
                b, arms: [((-20, -58), (-24, -30), (-17, -9), 0), ((20, -58), (24, -30), (17, -9), 0)],
                legs: [((-36, -26), (-60, -18), (-52, -7), -12), ((36, -26), (60, -18), (52, -7), 12)], wide: 1.05)
            hog.head(b.moved(-2, -122, turn: -5), turn: -0.18, up: 0.45, gaze: (0.0, 0.75), mouth: 0.35, high: 0.95, wind: 6, ears: -4)
            // The butterfly.
            let f = b.moved(-11, -128, turn: -12, scale: 0.72)
            f.solid(Light(dx: 0.4, dy: -0.9, rim: .white, bright: 0.8, edge: 1.2, shade: rgb(0x1E2F9C), dark: 0.6, depth: 5)) { l in
                for side in [-1.0, 1] {
                    l.fill(.smooth([(side * 2, -2), (side * 12, -22), (side * 27, -21), (side * 24, -6), (side * 9, 1)]), with: .color(rgb(0x5B6CFF)))
                    l.fill(.smooth([(side * 2, 0), (side * 17, 0), (side * 19, 11), (side * 8, 13)]), with: .color(rgb(0x8E9BFF)))
                    l.oval(side * 19, -14, 6, 6, rgb(0xE9ECFF))
                }
            }
            f.line(Path { $0.move(to: at(0, -8)); $0.addLine(to: at(0, 9)) }, 3.4, rgb(0x1B1440))
            for side in [-1.0, 1] { f.line(Path { $0.move(to: at(0, -9)); $0.addQuadCurve(to: at(side * 6, -20), control: at(side * 1, -16)) }, 1.1, rgb(0x1B1440)) }
        }
        grass(c, 170, 80, 12...24, [0x3F8F45, 0x66B548, 0x2F7B45])
        for (fx, fy, size, color) in [(x - 78, 152.0, 1.3, 0xFFFFFF), (x - 60, 164, 1.6, 0xFF8FB4), (x + 70, 158, 1.5, 0xFFFFFF), (x + 86, 146, 1.1, 0xFF8FB4), (x - 104, 160, 1.1, 0xFFE27A), (x - 150, 158, 1.4, 0xFF8FB4), (x + 44, 167, 1.3, 0xFFE27A)] { flower(c, fx, fy, size, color) }
    },
    // Up and away.
    Scene(name: "sail", alsoEmpty: true, ground: 0x1B55B4) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.68, x = s.isWide ? 262.0 : 122
        c0.sky(s, [(0, 0x1550B8), (0.55, 0x4FA8EE), (1, 0xCDEBFF)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x - 60, 120, 130, rgb(0xFFF3CF), 0.6)
        let air = Light(dx: 0.55, dy: -0.8, rim: .white, bright: 0.7, edge: 1.5, shade: rgb(0x6FA6DE), dark: 0.65, depth: 12)
        c.cloud(x - 120, 104, 0.5, air)
        c.cloud(x + 74, 116, 0.8, air)
        // The balloon: only its lower half is in the picture.
        let b = c.moved(x, 0, turn: 5)
        let skin = Path.smooth([(-14, 66), (-52, 34), (-86, -16), (-92, -70), (0, -130), (92, -70), (86, -16), (52, 34), (14, 66)])
        b.solid(Light(dx: 0.55, dy: -0.6, rim: rgb(0xFFF0C4), bright: 0.9, edge: 4, shade: rgb(0x7A0F3A), dark: 0.6, depth: 26)) { l in
            l.fill(skin, with: .color(rgb(0xF0452A)))
            l.drawLayer { g in
                g.clip(to: skin)
                for (a, wide) in [(-62.0, 17.0), (-24, 22), (24, 22), (62, 17)] {
                    var p = Path()
                    p.move(to: at(a * 0.13 - 1.5, 68))
                    p.addQuadCurve(to: at(a * 1.1 - wide, -120), control: at(a * 1.35 - wide, 0))
                    p.addLine(to: at(a * 1.1 + wide, -120))
                    p.addQuadCurve(to: at(a * 0.13 + 1.5, 68), control: at(a * 1.35 + wide, 0))
                    p.closeSubpath()
                    g.fill(p, with: .color(rgb(0xFFD257)))
                }
            }
        }
        for side in [-1.0, 1] { b.line(Path { $0.move(to: at(side * 14, 64)); $0.addLine(to: at(side * 40, 128)) }, 1.4, rgb(0x5A3420)) }
        b.glow(0, 66, 36, rgb(0xFFB040), 0.9)
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.6, dy: -0.8, rim: rgb(0xFFF6D6), bright: 1, edge: 3, shade: rgb(0x5E1F48), dark: 0.5, depth: 13)
            hog.head(b.moved(-4, 97, turn: -8, scale: 0.62), turn: -0.75, up: 0.25, gaze: (-0.7, 0.3), mouth: 0.8, high: 0.8, wind: 24, ears: 6)
        }
        let basket = Path.smooth([(-42, 128), (0, 131), (42, 128), (36, 164), (0, 168), (-36, 164)])
        b.solid(Light(dx: 0.6, dy: -0.75, rim: rgb(0xFFE2A8), bright: 0.9, edge: 2, shade: rgb(0x4A1E10), dark: 0.65, depth: 12)) { l in
            l.fill(basket, with: .color(rgb(0xB87333)))
            l.drawLayer { g in
                g.clip(to: basket)
                for i in 0..<7 { for j in 0..<10 where (i + j) % 2 == 0 { g.fill(Path(roundedRect: CGRect(x: -46 + Double(j) * 9.4, y: 126 + Double(i) * 6.4, width: 8.6, height: 5.4), cornerRadius: 2), with: .color(rgb(0xD99A52))) } }
            }
            l.fill(Path(roundedRect: CGRect(x: -45, y: 124, width: 90, height: 8), cornerRadius: 4), with: .color(rgb(0x8A4E22)))
        }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.6, dy: -0.8, shade: rgb(0x5E1F48))
            for side in [-1.0, 1] { hog.hoof(b.moved(side * 27, 126, turn: side * 8, scale: 0.8), (0, 0)) }
        }
        c.soft(1.5) { l in
            l.cloud(x - 118, 170, 0.8, air)
            l.cloud(x + 84, 178, 0.9, air)
            l.cloud(x - 214, 178, 0.7, air)
        }
    },
    // Up close, and not the first one.
    Scene(name: "pushup") { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.64, x = s.isWide ? 262.0 : 100
        c0.sky(s, [(0, 0x24106B), (0.6, 0x5A2BD0), (1, 0x9A5BFF)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.rays(x, 96, 14, rgb(0xB79BFF, 0.17), turn: 0.3)
        c.glow(x, 86, 120, rgb(0xD9C2FF), 0.55)
        // The floor, with his light on it.
        let floor = Path.land([(-140, 142), (x, 138), (w + 60, 142)], down: h + 10)
        c.fade(floor, [rgb(0x3A1A98), rgb(0x1C0B55)])
        c.soft(6) { $0.oval(x, 156, 190, 22, rgb(0x0E0436, 0.75)) }
        c.glow(x, 150, 90, rgb(0xFF9A3C), 0.35)
        guard boar else { return }
        var hog = Hog()
        hog.light = Light(dx: -0.5, dy: -0.86, rim: rgb(0xFFF0DC), bright: 1, edge: 3.4, shade: rgb(0x3A0E6A), dark: 0.6, depth: 15)
        let b = c.moved(x, 158, scale: 0.86)
        // The back, far behind his head.
        hog.fire(b, [(-34, -100, 36, 28, -30, 10), (34, -100, 36, 28, 30, -10), (0, -108, 44, 34, 0, 0)], root: 14)
        hog.trunk(b, .smooth([(-66, -34), (-72, -72), (-42, -108), (0, -118), (42, -108), (72, -72), (66, -34), (0, -22)])) { x, _ in x * 0.8 }
        for side in [-1.0, 1] {
            let arm: Hog.Leg = ((side * 56, -54), (side * 96, -34), (side * 80, -8), side * 6)
            hog.hoof(b, arm.foot, toe: arm.toe)
            let path = hog.limb(arm, wide: 46)
            b.solid(hog.light) { l in
                l.fill(path, with: .color(Hog.fur))
                hog.hair(l, in: path, seed: 4, count: 70) { _, _ in 180 }
            }
        }
        b.soft(5) { $0.oval(0, -28, 108, 50, rgb(0x2A0A40, 0.55)) }
        hog.head(b.moved(0, -54, turn: 4, scale: 0.82), turn: -0.05, up: 0.35, eyes: .wink, mouth: 0.75, high: 1.15, ears: 8)
        // Hard work.
        for (dx, dy, r, lean) in [(-74.0, -128.0, 10.0, -38.0), (-94, -104, 8, -58), (76, -128, 9, 40), (96, -102, 7, 60)] {
            let d = Path.tongue(dx, dy, r * 1.7, r, lean + 180, 0)
            b.fade(d, [rgb(0xBFEFFF), rgb(0x59B7F2)])
            b.oval(dx + 1, dy, r * 0.3, r * 0.3, .white)
        }
    },
    // The fire does not mind.
    Scene(name: "dive") { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.70, x = s.isWide ? 256.0 : 92
        c0.sky(s, [(0, 0x0A5E9E), (0.4, 0x0B7FB0), (1, 0x06305E)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x + 70, -20, 190, rgb(0x9CF7E6), 0.8)
        c.soft(5, .screen) { l in
            for (i, a) in [1.35, 1.6, 1.85, 2.1, 2.35].enumerated() {
                var p = Path()
                p.addLines([at(x + 74, -50), at(x + 74 + cos(a) * 340, -50 + sin(a) * 340), at(x + 74 + cos(a + 0.11) * 340, -50 + sin(a + 0.11) * 340)])
                p.closeSubpath()
                l.fill(p, with: .color(rgb(0xB8FFF0, i % 2 == 0 ? 0.24 : 0.14)))
            }
        }
        // Weed and stones at the bottom.
        var dice = Dice(14)
        c.fade(.land([(-140, 158), (x - 130, 150), (x - 40, 162), (x + 60, 150), (w + 50, 158)], down: h + 10), [rgb(0x0B4F7E), rgb(0x062A52)])
        for i in 0..<16 {
            let gx = -110 + Double(i) * (w + 130) / 16 + dice.between(-6, 6), high = dice.between(16, 40)
            c.fill(.smooth([(gx - 3, 172), (gx - 7, 172 - high * 0.5), (gx + 2, 172 - high), (gx + 3, 172 - high * 0.5), (gx + 4, 172)]), with: .color(dice.roll() > 0.5 ? rgb(0x0E7C7B) : rgb(0x12605F)))
        }
        // Three who wonder.
        for (fx, fy, size) in [(x - 104, 96.0, 1.0), (x - 122, 110, 0.75), (x - 96, 116, 0.7)] {
            let f = c.moved(fx, fy, scale: size)
            f.solid(Light(dx: 0.4, dy: -0.9, rim: rgb(0xFFF6C0), bright: 0.8, edge: 1, shade: rgb(0xB03A1A), dark: 0.5, depth: 4)) { l in
                l.fill(.smooth([(-11, 0), (-2, -6), (10, -1), (10, 2), (-2, 6)]), with: .color(rgb(0xFFC23D)))
                l.fill(.smooth([(-9, 0), (-18, -6), (-16, 0), (-18, 6)]), with: .color(rgb(0xFF8F2A)))
            }
            f.oval(5, -1, 2.6, 2.6, rgb(0x2B130B))
        }
        dice = Dice(41)
        for i in 0..<20 {
            let r = i < 5 ? dice.between(6, 10) : dice.between(1.5, 5), bx = x + 60 + dice.between(-30, 40) + (i > 12 ? -90 : 0), by = dice.between(4, 90)
            c.oval(bx, by, r * 2, r * 2, rgb(0xBFFFF4, 0.22))
            c.line(Path(ellipseIn: CGRect(x: bx - r, y: by - r, width: 2 * r, height: 2 * r)), 0.9, rgb(0xE8FFFB, 0.8))
            c.oval(bx - r * 0.35, by - r * 0.4, r * 0.6, r * 0.5, rgb(0xFFFFFF, 0.9))
        }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.35, dy: -0.93, rim: rgb(0xD8FFF2), bright: 1, edge: 3.2, shade: rgb(0x0B2E6E), dark: 0.6, depth: 15, air: rgb(0x1AA0C8, 0.1))
            let b = c.moved(x + 2, 100, turn: -12, scale: 0.64)
            hog.fire(b, [(-76, -4, 52, 28, -84, 14)], root: 14, light: 0.5)
            hog.fire(b, [(-56, -22, 44, 32, -66, 10), (-32, -36, 52, 36, -60, 12), (-4, -42, 52, 36, -56, 14)], root: 16, light: 0.5)
            hog.body(
                b, trunk: .smooth([(-84, -4), (-62, -34), (-16, -48), (34, -42), (60, -10), (44, 22), (-6, 30), (-62, 22)]),
                far: [((-52, 8), (-86, 30), (-112, 22), 74), ((30, 6), (64, 38), (92, 34), -62)],
                near: [((-46, 10), (-62, 46), (-92, 52), 60), ((26, 10), (28, 52), (54, 66), -40)]) { _, _ in -104 }
            hog.head(b.moved(52, -56, turn: 16, scale: 0.98), turn: 0.55, up: 0.3, gaze: (0.4, -0.4), mouth: 0, high: 1.05, wind: -26, ears: 16)
        }
    },
    // Two hundred. Of what, he does not say.
    Scene(name: "lift") { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.61, x = s.isWide ? 262.0 : 88
        c0.sky(s, [(0, 0x0E2A4A), (0.6, 0x14647A), (1, 0x1E9C96)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        // Two lamps from above.
        c.soft(6, .screen) { l in
            for (a, b, m) in [(x - 90, -70.0, 40.0), (x + 90, 70, -40)] {
                var p = Path()
                p.addLines([at(a - 8 - b * 0.4, -90), at(a + 8 - b * 0.4, -90), at(x + m * 0.4 - b * 0.2 + 70, h - 14), at(x + m * 0.4 - b * 0.2 - 70, h - 14)])
                p.closeSubpath()
                l.fill(p, with: .linearGradient(Gradient(colors: [rgb(0xE8FFF4, s.isWide ? 0.6 : 0.36), rgb(0xE8FFF4, 0.08)]), startPoint: at(x, -10), endPoint: at(x, h)))
            }
        }
        c.fade(.land([(-140, 146), (x, 143), (w + 60, 146)], down: h + 10), [rgb(0x0F4A5C), rgb(0x0A2B40)])
        c.soft(5) { $0.oval(x, 153, 130, 14, rgb(0x04141F, 0.8)) }
        guard boar else { return }
        var hog = Hog()
        hog.light = Light(dx: 0.3, dy: -0.95, rim: rgb(0xF4FFE8), bright: 1, edge: 3, shade: rgb(0x2A1440), dark: 0.6, depth: 14)
        let b = c.moved(x, 152, scale: 0.63)
        // The bar bends.
        let iron = Light(dx: 0.3, dy: -0.95, rim: rgb(0xE6F4FF), bright: 0.95, edge: 2, shade: rgb(0x05070F), dark: 0.7, depth: 9)
        for side in [-1.0, 1] { hog.hoof(b, (side * 34, -6), toe: side * 8) }
        hog.upright(
            b, arms: [((-32, -92), (-74, -120), (-66, -186), 176), ((32, -92), (74, -120), (66, -186), -176)],
            legs: [((-28, -30), (-42, -18), (-34, -8), -6), ((28, -30), (42, -18), (34, -8), 6)], behind: true)
        hog.head(b.moved(0, -124, turn: -3), turn: 0.12, up: 0.25, eyes: .glad, mouth: 1, high: 0.62, ears: 12)
        b.line(Path { $0.move(to: at(-132, -180)); $0.addQuadCurve(to: at(132, -180), control: at(0, -212)) }, 8, rgb(0x59636F))
        b.line(Path { $0.move(to: at(-132, -182)); $0.addQuadCurve(to: at(132, -182), control: at(0, -214)) }, 2.4, rgb(0xE6F0F8))
        for side in [-1.0, 1] {
            for (d, high, color) in [(104.0, 74.0, 0xE8481B), (117, 58, 0xFFC53D), (128, 40, 0x59636F)] {
                b.moved(side * d, -186 + d * 0.05, turn: side * 5).solid(iron) { $0.fill(Path(roundedRect: CGRect(x: -7, y: -high / 2, width: 14, height: high), cornerRadius: 5), with: .color(rgb(color))) }
            }
            hog.hoof(b, (side * 62, -194), toe: 180 + side * 6)
        }
    },
    // Down is the easy part.
    Scene(name: "sled", ground: 0x2A5FB8) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.70, x = s.isWide ? 256.0 : 112
        c0.sky(s, [(0, 0x1C4FB0), (0.55, 0x5AA9F0), (1, 0xD6F0FF)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        c.glow(x - 40, 30, 120, rgb(0xFFF2D0), 0.7)
        let cold = Light(dx: -0.4, dy: -0.9, rim: .white, bright: 1, edge: 3, shade: rgb(0x3E7FD0), dark: 0.55, depth: 26)
        // Peaks with snow on them.
        for (px, py, wide, color) in [(x - 150, 98.0, 120.0, 0x7FB2EA), (x + 60, 30, 190, 0x5E97DC), (x - 40, 84, 130, 0x8FC0F2)] {
            var p = Path()
            p.addLines([at(px - wide * 0.8, py + (160 - py) * 1.6), at(px, py), at(px + wide * 0.8, py + (160 - py) * 1.6)])
            c.fill(p, with: .color(rgb(color)))
            var top = Path()
            top.addLines([at(px, py), at(px + wide * 0.16, py + (160 - py) * 0.32), at(px + wide * 0.06, py + (160 - py) * 0.26), at(px, py + (160 - py) * 0.36), at(px - wide * 0.07, py + (160 - py) * 0.27), at(px - wide * 0.16, py + (160 - py) * 0.32)])
            c.fill(top, with: .color(.white))
        }
        for (px, py, high) in [(x - 128, 132.0, 44.0), (x - 108, 136, 34), (x + 92, 108, 60), (x + 74, 116, 40), (x - 170, 128, 38)] {
            c.pine(px, py, high, rgb(0x1E5B7A))
            // Snow on the left side of every branch.
            for i in 0..<3 { c.line(Path { $0.move(to: at(px - high * [0.24, 0.19, 0.13][i], py - high * (0.24 * Double(i) + 0.01))); $0.addQuadCurve(to: at(px, py - high * (0.24 * Double(i) + 0.5)), control: at(px - high * 0.05, py - high * (0.24 * Double(i) + 0.16))) }, high * 0.045, rgb(0xFFFFFF, 0.9)) }
        }
        // The slope goes down to the left: that is where he goes.
        c.solid(cold) { $0.fill(.land([(-140, 176), (x - 130, 164), (x - 50, 150), (x + 40, 122), (w + 40, 96)], down: h + 10), with: .color(rgb(0xF4FAFF))) }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: -0.45, dy: -0.89, rim: .white, bright: 1, edge: 3, shade: rgb(0x3A2A7A), dark: 0.5, depth: 13)
            let b = c.moved(x + 6, 128, turn: -19).moved(0, 0, scale: 0.62, flip: true)
            hog.fire(b, [(-58, -34, 52, 28, -84, 14)], root: 14)
            hog.fire(b, [(-46, -62, 44, 32, -72, 10), (-26, -82, 54, 36, -66, 12), (-2, -92, 54, 36, -62, 14)], root: 16)
            hog.body(
                b, trunk: .smooth([(-56, -30), (-52, -68), (-22, -98), (18, -102), (42, -70), (40, -30), (0, -12), (-40, -14)]),
                far: [((8, -30), (54, -40), (74, -16), -20)], near: [((-16, -28), (34, -34), (56, -12), -18), ((24, -66), (56, -62), (72, -40), -30)]) { _, _ in -120 }
            hog.head(b.moved(34, -118, turn: 8, scale: 0.98), turn: 0.6, up: 0.15, eyes: .open, gaze: (0.5, 0.2), mouth: 1, high: 1.05, wind: -30, ears: 18)
            // The sled.
            let wood = Light(dx: 0.45, dy: -0.89, rim: rgb(0xFFE2A8), bright: 1, edge: 1.6, shade: rgb(0x5A1A10), dark: 0.6, depth: 6)
            b.solid(wood) { l in
                l.fill(Path(roundedRect: CGRect(x: -74, y: -12, width: 156, height: 12), cornerRadius: 6), with: .color(rgb(0xD8412A)))
                for bx in [-46.0, 40] { l.fill(Path(CGRect(x: bx, y: -2, width: 8, height: 14)), with: .color(rgb(0x9A5A2A))) }
            }
            b.line(Path { $0.move(to: at(-78, 14)); $0.addLine(to: at(74, 14)); $0.addQuadCurve(to: at(96, -14), control: at(100, 12)) }, 5.5, rgb(0x8A4E22))
        }
        // Snow thrown up in front and behind.
        var dice = Dice(19)
        c.solid(Light(dx: -0.3, dy: -0.95, rim: .white, bright: 0.6, edge: 1, shade: rgb(0x8FBDF0), dark: 0.6, depth: 6)) { l in
            for (fx, fy, r) in [(x - 56, 146.0, 10.0), (x - 40, 142, 12), (x - 20, 140, 9), (x - 72, 152, 8), (x + 44, 122, 8), (x + 60, 116, 10)] {
                for _ in 0..<18 {
                    let a = dice.between(0, 2 * .pi), d = sqrt(dice.roll()) * r, q = dice.between(3, 8)
                    l.oval(fx + cos(a) * d, fy + sin(a) * d * 0.7, q, q, .white)
                }
            }
        }
        for i in 0..<60 {
            let q = i % 8 == 0 ? dice.between(4, 7) : dice.between(1.2, 3)
            c.oval(dice.between(x - 190, w + 10), dice.between(-20, 165), q, q, rgb(0xFFFFFF, i % 8 == 0 ? 0.55 : 0.85))
        }
    },
]
