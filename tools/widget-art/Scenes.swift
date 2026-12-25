// The pictures of the widget are not under the GPL: see ARTWORK.md.
import SwiftUI

/// A picture of the widget. `s.height` is always 170: 170 wide for the small one, 364 for the others.
struct Scene {
    var name: String
    /// Drawn without him, too, for those who hid him and for when he should not be there.
    var alsoEmpty = false
    /// Of the large widget below the picture, where the lower edge is too light for it.
    var ground: Int?
    var draw: (_ c: G, _ s: CGSize, _ boar: Bool) -> Void
}

extension CGSize { var isWide: Bool { width > height * 1.5 } }

@MainActor let first: [Scene] = [
    // Early: he looks over the edge, right at the time.
    Scene(name: "peek", alsoEmpty: true) { c, s, boar in
        let w = s.width, h = s.height, x = s.isWide ? 268.0 : 110, k = s.isWide ? 1.0 : 0.70
        c.sky(s, [(0, 0x2C2F8F), (0.35, 0x7A3FA6), (0.65, 0xEE6A83), (1, 0xFFC073)], from: at(w * 0.1, 0), to: at(w * 0.55, h * 1.05))
        c.glow(x + 34, h * 0.42, 130, rgb(0xFFE0A0), 0.95)
        c.oval(x + 38, h * 0.36, 62, 62, rgb(0xFFF4D2))
        // Rays through the haze.
        c.soft(5, .screen) { l in
            for i in 0..<9 {
                let a = 2.6 + Double(i) * 0.27, r = 330.0
                var p = Path()
                p.move(to: at(x + 38, h * 0.36))
                p.addLine(to: at(x + 38 + cos(a) * r, h * 0.36 + sin(a) * r))
                p.addLine(to: at(x + 38 + cos(a + 0.1) * r, h * 0.36 + sin(a + 0.1) * r))
                p.closeSubpath()
                l.fill(p, with: .color(rgb(0xFFD9A0, 0.16)))
            }
        }
        c.fade(.land([(-5, 132), (w * 0.2, 120), (w * 0.45, 134), (w * 0.75, 118), (w + 5, 130)], down: h + 5), [rgb(0xB04C93, 0.85), rgb(0xE86A83, 0.6)])
        c.fade(.land([(-5, 150), (w * 0.3, 142), (w * 0.6, 152), (w + 5, 140)], down: h + 5), [rgb(0x7E347F), rgb(0x4A2568)])
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.55, dy: -0.83, rim: rgb(0xFFF0B8), bright: 1, edge: 4, shade: rgb(0x5B1B5E), dark: 0.62, depth: 16, air: rgb(0xFF7A5A, 0.06))
            hog.head(c.moved(s.isWide ? x : 118, s.isWide ? 113 : 134, turn: -7, scale: 1.12 * k), turn: -0.55, up: 0.7, gaze: (-0.6, -0.5), mouth: 0.55, high: 1.05, wind: 8, ears: -6)
        }
        // Grass and flowers too close to be sharp.
        c.soft(2.2) { l in
            var dice = Dice(21)
            for i in 0..<Int(w / 5) {
                let gx = Double(i) * 5 + dice.between(-3, 3)
                l.fill(.tongue(gx, h + 6, dice.between(8, 26) + 16 * abs(gx - x) / w, 7, dice.between(-24, 24), dice.between(-4, 4)), with: .color(dice.roll() > 0.5 ? rgb(0x3A1F5C) : rgb(0x542A70)))
            }
        }
    },
    // The end of the day, on a swing over the sea.
    Scene(name: "swing", alsoEmpty: true, ground: 0x3A1650) { c0, s, boar in
        let w = s.width, h = s.height, k = s.isWide ? 1.0 : 0.72, x = s.isWide ? 272.0 : 112
        c0.sky(s, [(0, 0x2A1B6B), (0.28, 0x7A2C8C), (0.5, 0xE0507A), (0.68, 0xFF9455), (1, 0xFFD88A)])
        let c = c0.moved(w * (1 - k), h * (1 - k), scale: k)
        let sx = x - 74, sea = 118.0
        c.glow(sx, sea - 8, 170, rgb(0xFFB45A), 0.85)
        c.solid(Light(dx: 0, dy: -1, rim: .white, bright: 0.6, edge: 2, shade: rgb(0xFF8A3C), dark: 0.55, depth: 12)) { $0.oval(sx, sea - 10, 62, 62, rgb(0xFFF3C4)) }
        // Long clouds, lit from below.
        for (cx, cy, size) in [(x - 176, 78.0, 0.62), (x + 84, 60, 0.42), (x - 98, 58, 0.36)] {
            c.cloud(cx, cy, size, Light(dx: 0.2, dy: 0.97, rim: rgb(0xFFD09A), bright: 0.7, edge: 2.6, shade: rgb(0x7A2C86), dark: 0.6, depth: 14), rgb(0xE8748E))
        }
        // The sea, and the road the sun lays on it.
        c.fade(Path(CGRect(x: -200, y: sea, width: w + 400, height: 70)), [rgb(0xE8627A), rgb(0x8A2E86), rgb(0x3A1A66)])
        var dice = Dice(14)
        c.soft(0.4) { l in
            for i in 0..<34 {
                let t = Double(i) / 33, y = sea + 1.5 + t * 44
                l.oval(sx + dice.between(-1, 1) * (8 + 26 * t), y, dice.between(14, 34) * (1 - 0.35 * t), 1.6 + 1.2 * t, rgb(0xFFE9A8, 0.95 - 0.5 * t))
            }
            for _ in 0..<26 { l.oval(dice.between(-120, w + 20), dice.between(sea + 6, sea + 44), dice.between(8, 26), 1.2, rgb(0xFFB0A0, 0.35)) }
        }
        c.fade(.land([(-140, 122), (x - 190, 112), (x - 150, 108), (x - 124, 118), (x - 112, 119.5)], down: 119.5), [rgb(0xA83C7E), rgb(0x7A2C7E)])
        // The hill below.
        let hill = Path.land([(-140, 166), (x - 120, 165), (x - 50, 158), (x + 30, 151), (w + 50, 146)], down: h + 10)
        for (up, color) in [(3.0, 0x7A2C6C), (0, 0x451A58)] {
            for i in 0..<120 {
                let gx = -120 + Double(i) * (w + 160) / 120 + dice.between(-2, 2), foot = 169 - 20 * max(0, min(1, (gx - x + 120) / 190))
                c.fill(.tongue(gx, foot - up, dice.between(5, 13), 3.6, dice.between(-20, 20), dice.between(-3, 3)), with: .color(rgb(color)))
            }
        }
        c.fade(hill, [rgb(0x451A58), rgb(0x2C1048)])
        if boar {
            var hog = Hog()
            hog.light = Light(dx: -0.8, dy: -0.4, rim: rgb(0xFFF0B0), bright: 1, edge: 3.8, shade: rgb(0x5A1658), dark: 0.6, depth: 14, air: rgb(0xFF6A5A, 0.05))
            let b = c.moved(x - 2, 129, turn: 10, scale: 0.56)
            c.soft(4) { $0.oval(x, 160, 84, 8, rgb(0x16062E, 0.6)) }
            // The ropes go up out of the picture.
            for side in [-1.0, 1] {
                let rope = Path { $0.move(to: at(side * 74, 0)); $0.addLine(to: at(side * 70, -340)) }
                b.line(rope, 5, rgb(0x5A2A34))
                b.line(rope.offsetBy(dx: -1, dy: 0), 1.8, rgb(0xFFCE8A))
            }
            b.solid(hog.light, 0.6) { $0.fill(Path(roundedRect: CGRect(x: -88, y: -8, width: 176, height: 13), cornerRadius: 5), with: .color(rgb(0xA45A34))) }
            hog.upright(
                b, arms: [((-30, -78), (-62, -46), (-73, -80), -4), ((30, -78), (62, -46), (73, -80), 4)],
                legs: [((-32, -24), (-64, -20), (-58, 9), 12), ((32, -24), (64, -24), (56, 5), -14)], wide: 1.08)
            hog.head(b.moved(-4, -124, turn: -9), turn: -0.4, up: 0.35, eyes: .glad, mouth: 0.85, high: 1, wind: 22, ears: 8)
        }
        // Twigs of the tree it hangs on.
        let leaf = Light(dx: -0.7, dy: 0.7, rim: rgb(0xFF9A6A), bright: 0.6, edge: 0.9, shade: rgb(0x1A0838), dark: 0.4, depth: 3)
        let sky = h * (1 - 1 / k)
        for (from, long, lean) in [(x + 76, 34.0, 10.0), (x + 92, 52, 5), (x + 106, 44, 8)] {
            let twig = c.moved(from, sky - 6, turn: lean)
            twig.line(Path { $0.move(to: at(0, -10)); $0.addLine(to: at(0, long)) }, 1.6, rgb(0x32104A))
            for i in 0..<Int(long / 8) {
                for side in [-1.0, 1] {
                    twig.solid(leaf) { $0.fill(.lock(0, Double(i) * 8 + 4, 17, 9, side * (128 - Double(i) * 1.5)), with: .color(rgb(0x5A2068))) }
                }
            }
            twig.solid(leaf) { $0.fill(.lock(0, long - 3, 17, 9, 180), with: .color(rgb(0x5A2068))) }
        }
    },
    // In the middle of the day, in the middle of a wave.
    Scene(name: "surf") { c, s, boar in
        let w = s.width, h = s.height, x = s.isWide ? 246.0 : 112, k = s.isWide ? 1.0 : 0.71
        c.sky(s, [(0, 0x0A6FC2), (0.5, 0x2FB4E6), (1, 0xBFF1F2)])
        c.glow(w * 0.9, 8, 120, rgb(0xFFF6C8), 0.9)
        let c = c.moved(w * (1 - k), h * (1 - k), scale: k)
        // The wave: a wall of water, light through its top, and the lip that falls over.
        let sea = Path.land([(-140, 128), (w * 0.3, 126), (w + 5, 124)], down: h + 5)
        c.fade(sea, [rgb(0x3BC3DE), rgb(0x0C6FAE)])
        let wall = Path.smooth([
            (x - 150, 200), (x - 118, 150), (x - 84, 116), (x - 52, 78), (x - 46, 46), (x - 28, 18), (x + 14, -14), (x + 80, -34), (x + 170, -30), (x + 210, 80), (x + 200, 200),
        ])
        c.fill(
            wall,
            with: .linearGradient(
                Gradient(colors: [rgb(0xA6FBE2), rgb(0x3AD3D2), rgb(0x1290C4), rgb(0x08579A)]), startPoint: at(x + 20, -10), endPoint: at(x + 46, 180)))
        c.drawLayer { l in
            l.clip(to: wall)
            // The hollow under the lip.
            l.soft(14) { $0.oval(x + 34, 84, 170, 104, rgb(0x064A8C, 0.62)) }
            for i in 0..<20 {
                let k = Double(i) / 19
                var p = Path()
                p.move(to: at(x - 60 + 300 * k, -40))
                p.addCurve(to: at(x - 170 + 330 * k, 200), control1: at(x + 30 + 230 * k, 40), control2: at(x + 20 + 190 * k, 130))
                l.line(p, i % 3 == 0 ? 4 : 1.7, rgb(0xDDFFF6, i % 3 == 0 ? 0.2 : 0.26))
            }
            l.glow(x + 60, 0, 90, rgb(0xE0FFE8), 0.75)
        }
        var dice = Dice(12)
        func foam(_ l: G, _ cx: Double, _ cy: Double, _ r: Double, _ n: Int) {
            for _ in 0..<n {
                let a = dice.between(0, 2 * .pi), d = sqrt(dice.roll()) * r, q = dice.between(3, 9)
                l.oval(cx + cos(a) * d, cy + sin(a) * d * 0.8, q, q, rgb(0xFFFFFF))
            }
        }
        let cold = Light(dx: 0.35, dy: -0.94, rim: .white, bright: 0.6, edge: 1.5, shade: rgb(0x3FAFD2), dark: 0.6, depth: 8)
        c.solid(cold) { l in
            dice = Dice(12)
            for (fx, fy, r) in [(-52.0, 72.0, 9.0), (-56, 58, 12), (-52, 42, 15), (-42, 26, 17), (-26, 11, 17), (-6, -1, 16), (18, -10, 15), (44, -17, 14), (74, -20, 12)] {
                foam(l, x + fx, fy, r, 34)
            }
        }
        if boar {
            var hog = Hog()
            hog.light = Light(dx: 0.45, dy: -0.88, rim: rgb(0xFFFBE0), bright: 1, edge: 3, shade: rgb(0x5A1F4A), dark: 0.5, depth: 13)
            let b = c.moved(x + 14, 136, turn: -14, scale: 0.6)
            // The board, and the water it throws up.
            let board = Path.smooth([(-108, -6), (-60, -4), (0, -2), (64, -7), (114, -26), (72, 9), (0, 14), (-66, 10)])
            b.solid(Light(dx: 0.3, dy: -0.95, rim: .white, bright: 0.9, edge: 2, shade: rgb(0x9A1F12), dark: 0.6, depth: 6)) { l in
                l.fill(board, with: .color(rgb(0xFFF1D6)))
                l.fill(.smooth([(-108, -1), (0, 5), (114, -21), (72, 6), (0, 10), (-66, 7)]), with: .color(rgb(0xE8481B)))
            }
            b.soft(2) { $0.oval(4, 0, 120, 7, rgb(0x5A1F10, 0.5)) }
            hog.fire(b, [(-66, -70, 48, 26, -74, 16)], root: 14)
            hog.fire(b, [(-50, -84, 42, 32, -60, 12), (-28, -98, 52, 36, -52, 14), (0, -104, 52, 36, -46, 15)], root: 16)
            hog.body(
                b, trunk: .smooth([(-70, -66), (-54, -96), (-12, -110), (34, -104), (56, -72), (42, -42), (-4, -32), (-52, -40)]),
                far: [((-44, -52), (-80, -34), (-74, -13), 2), ((28, -52), (74, -44), (66, -19), -8)],
                near: [((-42, -54), (-22, -26), (-40, -10), 2), ((26, -52), (52, -30), (32, -11), -3)]) { _, _ in -110 }
            hog.head(b.moved(46, -130, turn: 13, scale: 0.98), turn: 0.6, up: 0.2, eyes: .glad, mouth: 1, high: 1.05, wind: -14, ears: 10)
        }
        // Water in front of him.
        let front = Path.land([(-140, 160), (w * 0.2 - 10, 152), (x - 40, 152), (x + 10, 146), (x + 60, 150), (w + 5, 138)], down: h + 6)
        c.solid(Light(dx: 0.2, dy: -0.98, rim: .white, bright: 0.95, edge: 2.4, shade: rgb(0x053A6E), dark: 0.6, depth: 14)) { $0.fill(front, with: .color(rgb(0x1590BC))) }
        c.solid(cold) { l in
            dice = Dice(77)
            for (fx, fy, r) in [(x - 70, 144.0, 12.0), (x - 54, 138, 15), (x - 38, 146, 13), (x - 20, 150, 9), (x - 86, 150, 9)] { foam(l, fx, fy, r, 26) }
        }
        dice = Dice(31)
        for _ in 0..<26 {
            let q = dice.between(1.5, 4.5)
            c.oval(x - 60 + dice.between(-46, 40), 126 - dice.between(0, 52), q, q, rgb(0xFFFFFF, 0.9))
        }
    },
]
