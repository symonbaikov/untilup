// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// And more of them.
extension GraphicsContext {
    func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)), with: .color(color))
    }

    /// From its upper left corner.
    func block(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ color: Color) {
        fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(color))
    }

    func line(_ points: [(Double, Double)], _ width: Double, _ color: Color) {
        var p = Path()
        p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    func shape(_ points: [(Double, Double)], _ color: Color) {
        var p = Path()
        p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        fill(p, with: .color(color))
        stroke(p, with: .color(color), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
    }

    func toy2(_ c: GraphicsContext, _ kind: Prop.Kind, turn: Double) {
        typealias B = BoarColor
        switch kind {
        case .kite:
            c.shape([(0, -38), (26, -6), (0, 38), (-26, -6)], B.flame)
            c.shape([(0, -36), (24, -6), (0, -6)], B.glow)
            c.shape([(-24, -6), (0, -6), (0, 34)], B.glow)
            c.line([(0, 40), (7, 52), (-5, 64), (6, 76)], 2, B.dust)
            for (x, y) in [(5.0, 52.0), (-4, 64), (5, 76)] { c.oval(x, y, 11, 6, B.water) }
        case .plank:
            c.block(-118, -5, 236, 10, 5, B.water)
        case .cannon:
            // It points to the right and up.
            var barrel = c
            barrel.translateBy(x: 0, y: -40)
            barrel.rotate(by: .degrees(-38))
            barrel.block(-46, -30, 118, 60, 18, B.iron)
            barrel.block(56, -35, 18, 70, 7, B.ironLight)
            c.disc(-6, -26, 27, B.hoof)
            c.disc(-6, -26, 18, B.dust)
            c.disc(-6, -26, 6, B.hoof)
        case .ringBack, .ringFront:
            // Two halves, so that he goes through it.
            var half = c
            half.clip(to: Path(CGRect(x: kind == .ringBack ? -140 : 0, y: -140, width: 140, height: 280)))
            for i in 0..<14 {
                let a = Double(i) / 14 * 2 * .pi, x = 46 * cos(a), y = 104 * sin(a)
                half.fill(.tongue(at: CGPoint(x: x, y: y), length: 27, width: 22, lean: a * 180 / .pi + 90, bend: 3), with: .color(B.flame))
                half.fill(.tongue(at: CGPoint(x: x, y: y), length: 15, width: 13, lean: a * 180 / .pi + 90, bend: 2), with: .color(B.glow))
            }
            half.stroke(Path(ellipseIn: CGRect(x: -46, y: -104, width: 92, height: 208)), with: .color(B.iron), lineWidth: 8)
        case .pin:
            c.oval(0, -20, 26, 40, B.tusk)
            c.oval(0, -52, 17, 20, B.tusk)
            c.block(-6, -50, 12, 24, 5, B.tusk)
            c.block(-7, -44, 14, 4, 2, B.flame)
        case .drum:
            c.block(-30, -44, 60, 44, 6, B.flame)
            c.line([(-28, -36), (-14, -6), (0, -36), (14, -6), (28, -36)], 3, B.glow)
            c.oval(0, -44, 64, 18, B.tusk)
            c.block(-31, -5, 62, 6, 3, B.glow)
        case .gift, .giftOpen:
            c.block(-72, -112, 144, 112, 8, B.water)
            c.block(-12, -112, 24, 112, 0, B.glow)
            guard kind == .gift else { break }
            c.block(-80, -132, 160, 26, 7, B.water)
            c.block(-12, -132, 24, 26, 0, B.glow)
            for side in [-1.0, 1] { c.fill(.tongue(at: CGPoint(x: 0, y: -132), length: 40, width: 26, lean: 52 * side, bend: 0), with: .color(B.glow)) }
        case .snowball:
            c.disc(0, 0, 20, B.frost)
            c.oval(-6, 8, 18, 9, B.ice)
            c.oval(9, -4, 9, 7, B.ice)
        case .sled:
            c.block(-74, -26, 148, 9, 4, B.flame)
            for x in [-46.0, 40] { c.block(x, -20, 6, 16, 2, B.hoof) }
            c.line([(-70, -3), (62, -3), (80, -10), (86, -24)], 6, B.hoof)
        case .bigLeaf:
            // Held by its stalk.
            c.line([(0, 0), (6, -60)], 5, B.leafDark)
            var p = Path()
            p.move(to: CGPoint(x: -96, y: -64))
            p.addCurve(to: CGPoint(x: 104, y: -70), control1: CGPoint(x: -70, y: -126), control2: CGPoint(x: 60, y: -130))
            p.addCurve(to: CGPoint(x: -96, y: -64), control1: CGPoint(x: 60, y: -62), control2: CGPoint(x: -30, y: -56))
            c.fill(p, with: .color(B.grass))
            c.line([(-84, -68), (0, -84), (90, -74)], 3, B.leafDark)
        case .rain:
            c.line([(0, -9), (-3, 9)], 3, B.ice)
        case .rainbow:
            for (i, color) in [B.flame, B.ember, B.glow, B.grass, B.water].enumerated() {
                var p = Path()
                p.addArc(center: .zero, radius: 190 - 13 * Double(i), startAngle: .degrees(180), endAngle: .degrees(180 + 180 * min(1, max(0, turn))), clockwise: false)
                c.stroke(p, with: .color(color), lineWidth: 13.6)
            }
        case .cloud:
            for (x, y, r) in [(-62.0, 2.0, 30.0), (-24, -10, 38), (24, -8, 40), (66, 4, 29), (0, 12, 34)] { c.disc(x, y, r, B.frost) }
            c.oval(0, 30, 130, 18, B.ice)
        case .dandelion:
            c.line([(0, 0), (4, -50), (0, -92)], 4, B.grass)
            c.disc(0, -96, 7, B.dust)
        case .seed:
            c.line([(0, 8), (0, -4)], 1.8, B.dust)
            for a in [-50.0, -25, 0, 25, 50] { c.line([(0, -4), (10 * sin(a * .pi / 180), -4 - 10 * cos(a * .pi / 180))], 1.8, B.tusk) }
        case .mushroom:
            c.block(-24, -50, 48, 50, 14, B.cream)
            var cap = Path()
            cap.move(to: CGPoint(x: -78, y: -44))
            cap.addCurve(to: CGPoint(x: 78, y: -44), control1: CGPoint(x: -70, y: -104), control2: CGPoint(x: 70, y: -104))
            cap.addQuadCurve(to: CGPoint(x: -78, y: -44), control: CGPoint(x: 0, y: -30))
            c.fill(cap, with: .color(B.flame))
            for (x, y, r) in [(-40.0, -62.0, 8.0), (-4, -76, 10), (36, -62, 9)] { c.disc(x, y, r, B.tusk) }
        case .stalk:
            // `turn`: from a seed to a flower.
            let high = 150 * min(1, turn), bloom = max(0, min(1, turn * 3 - 2))
            c.line([(0, 0), (4, -high * 0.5), (0, -high)], 6, B.grass)
            if turn > 0.4 {
                for side in [-1.0, 1] { c.fill(.lock(at: CGPoint(x: 2, y: -high * 0.35), length: 40 * min(1, turn * 1.4 - 0.4), width: 20, lean: 60 * side), with: .color(B.grass)) }
            }
            for i in 0..<7 { c.fill(.tongue(at: CGPoint(x: 0, y: -high), length: 34 * bloom, width: 26 * bloom, lean: Double(i) * 360 / 7, bend: 0), with: .color(B.snout)) }
            c.disc(0, -high, 5 + 7 * bloom, B.glow)
        case .flower:
            for i in 0..<6 { c.fill(.tongue(at: .zero, length: 17, width: 14, lean: Double(i) * 60, bend: 0), with: .color(B.snout)) }
            c.disc(0, 0, 6, B.glow)
        case .bee:
            for side in [-1.0, 1] { c.oval(4 * side, -11, 11, 15, B.frost.opacity(0.85)) }
            c.oval(0, 0, 26, 18, B.glow)
            for x in [-5.0, 2] { c.block(x, -8, 4, 16, 2, B.ink) }
            c.disc(9, -2, 2, B.ink)
        case .snail:
            c.line([(-30, -4), (24, -5), (32, -16)], 11, B.cream)
            for x in [28.0, 36] {
                c.line([(x, -20), (x + 3, -32)], 2.4, B.cream)
                c.disc(x + 3, -33, 2.6, B.ink)
            }
            c.disc(-6, -24, 22, B.snout)
            c.stroke(Path(ellipseIn: CGRect(x: -19, y: -37, width: 26, height: 26)), with: .color(B.shade), lineWidth: 3)
            c.disc(-6, -24, 5, B.shade)
        case .frog:
            for side in [-1.0, 1] {
                c.oval(24 * side, -9, 26, 18, B.leafDark)
                c.disc(12 * side, -38, 9, B.grass)
            }
            c.oval(0, -20, 48, 38, B.grass)
            c.oval(0, -12, 30, 20, B.cream)
            for side in [-1.0, 1] { c.disc(12 * side + 1, -39, 4.4, B.ink) }
            c.line([(-9, -25), (0, -22), (9, -25)], 2.4, B.ink)
        case .bird:
            c.shape([(-14, -14), (-30, -20), (-26, -8)], B.water)
            c.oval(0, -14, 32, 27, B.water)
            c.disc(11, -28, 10, B.water)
            c.shape([(20, -30), (29, -27), (20, -24)], B.glow)
            c.oval(3, -10, 18, 15, B.frost)
            c.disc(13, -30, 2.2, B.ink)
            c.oval(-5, -16, 16, 10, B.ice)
        case .kernel:
            c.fill(.tongue(at: CGPoint(x: 0, y: 6), length: 15, width: 13, lean: 0, bend: 0), with: .color(B.glow))
        case .popcorn:
            for (x, y, r) in [(-6.0, 1.0, 7.0), (5, -5, 8), (6, 5, 6), (-2, -6, 6)] { c.disc(x, y, r, B.tusk) }
            c.disc(1, 2, 3, B.glow)
        case .marshmallow:
            // `turn` is how brown it is; the stick goes to the left.
            c.line([(-120, 34), (0, 0)], 4, B.hoof)
            c.block(-15, -13, 32, 26, 8, B.tusk)
            c.block(-15, -13, 32, 26, 8, B.shade.opacity(0.55 * min(1, max(0, turn))))
        case .candle:
            c.block(-9, -62, 18, 62, 4, B.water)
            for y in [-50.0, -32, -14] { c.line([(-8, y + 4), (8, y - 4)], 4, B.tusk) }
            c.line([(0, -62), (0, -68)], 2.4, B.ink)
        case .firework:
            c.line([(0, 0), (0, -34)], 4, B.hoof)
            c.block(-11, -86, 22, 56, 4, B.flame)
            c.block(-11, -66, 22, 9, 0, B.glow)
            c.shape([(-14, -86), (0, -108), (14, -86)], B.water)
        case .mound:
            var p = Path()
            p.move(to: CGPoint(x: -60, y: 2))
            p.addCurve(to: CGPoint(x: 60, y: 2), control1: CGPoint(x: -34, y: -52), control2: CGPoint(x: 34, y: -52))
            c.fill(p, with: .color(B.hoof))
            for (x, y) in [(-24.0, -14.0), (4, -26), (26, -10)] { c.oval(x, y, 11, 7, B.shade) }
        case .turnip:
            // Its leaves are up.
            for a in [-34.0, -10, 14, 36] { c.fill(.lock(at: CGPoint(x: 0, y: -18), length: 46, width: 20, lean: a), with: .color(B.grass)) }
            c.oval(0, 4, 54, 48, B.cream)
            c.oval(0, -8, 46, 24, B.snout)
            c.fill(.tongue(at: CGPoint(x: 0, y: 24), length: 26, width: 12, lean: 180, bend: 3), with: .color(B.cream))
        case .pinwheel:
            for i in 0..<4 {
                var w = c
                w.rotate(by: .degrees(Double(i) * 90))
                w.shape([(0, 0), (0, -38), (22, -20)], i % 2 == 0 ? B.flame : B.glow)
            }
            c.disc(0, 0, 5, B.tusk)
        case .wheel:
            c.stroke(Path(ellipseIn: CGRect(x: -128, y: -128, width: 256, height: 256)), with: .color(B.iron), lineWidth: 8)
            for i in 0..<20 {
                let a = Double(i) / 20 * 2 * .pi
                c.line([(118 * cos(a), 118 * sin(a)), (134 * cos(a), 134 * sin(a))], 6, i % 5 == 0 ? B.glow : B.ironLight)
            }
        case .nut:
            c.oval(0, 0, 44, 40, B.hoof)
            c.oval(-8, -9, 14, 9, B.shade)
        case .nutHalf:
            var p = Path()
            p.addArc(center: .zero, radius: 21, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            p.closeSubpath()
            c.fill(p, with: .color(B.hoof))
            c.oval(0, 0, 38, 12, B.tusk)
        case .clock:
            for side in [-1.0, 1] {
                c.line([(16 * side, -10), (24 * side, 0)], 6, B.iron)
                c.fill(Path(ellipseIn: CGRect(x: 20 * side - 13, y: -88, width: 26, height: 20)), with: .color(B.glow))
            }
            c.line([(0, -76), (0, -90)], 5, B.iron)
            c.disc(0, -40, 36, B.flame)
            c.disc(0, -40, 28, B.tusk)
            c.line([(0, -58), (0, -40), (12, -32)], 4, B.ink)
        default: toy3(c, kind, turn: turn)
        }
    }
}
