// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// The rest of them.
extension GraphicsContext {
    func toy3(_ c: GraphicsContext, _ kind: Prop.Kind, turn: Double) {
        typealias B = BoarColor
        switch kind {
        case .chair:
            // The seat is at -62.
            c.block(-92, -170, 20, 112, 10, B.water)
            c.block(-84, -72, 152, 18, 9, B.water)
            c.block(-5, -56, 10, 36, 3, B.iron)
            c.line([(-52, -10), (0, -24), (52, -10)], 8, B.iron)
            for x in [-52.0, 0, 52] { c.disc(x, -5, 7, B.ironLight) }
        case .laptop, .laptopShut:
            c.block(-50, -8, 100, 8, 4, B.iron)
            if kind == .laptop {
                c.block(-44, -74, 88, 64, 6, B.iron)
                c.block(-38, -68, 76, 52, 3, B.ice)
                for (y, w) in [(-60.0, 50.0), (-50, 62), (-40, 34), (-30, 56)] { c.block(-31, y, w, 4, 2, B.water) }
            } else {
                c.block(-50, -15, 100, 7, 3.5, B.ironLight)
            }
        case .ribbon:
            for i in 0..<9 { c.block(-81 + 18 * Double(i), -6, 18.6, 12, 0, i % 2 == 0 ? B.flame : B.tusk) }
        case .podium:
            c.block(-170, -34, 116, 38, 4, B.ember)
            c.block(54, -22, 116, 26, 4, B.ember)
            c.block(-62, -58, 124, 62, 5, B.glow)
            var badge = c
            badge.translateBy(x: 0, y: -28)
            badge.fill(.star(points: 5, outer: 17, inner: 8), with: .color(B.flame))
        case .hurdle:
            for x in [-20.0, 20] { c.block(x - 3, -52, 6, 52, 2, B.iron) }
            c.block(-28, -60, 56, 14, 4, B.tusk)
            for x in [-20.0, 2] { c.block(x, -60, 12, 14, 0, B.flame) }
        case .curtain:
            // Both halves; `turn` is how far it is open.
            for side in [-1.0, 1] {
                var half = c
                half.scaleBy(x: side, y: 1)
                let from = 370 * min(1, max(0, turn))
                for i in 0..<12 { half.block(from + 32 * Double(i), -480, 33, 494, 0, i % 2 == 0 ? B.flame : B.blush) }
                half.block(from, -10, 390, 12, 0, B.glow)
            }
        case .light:
            // From above, on whoever is in it.
            var p = Path()
            p.addLines([CGPoint(x: -22, y: -470), CGPoint(x: 22, y: -470), CGPoint(x: 134, y: 0), CGPoint(x: -134, y: 0)])
            p.closeSubpath()
            c.fill(p, with: .linearGradient(Gradient(colors: [B.glow.opacity(0.05), B.glow.opacity(0.3)]), startPoint: CGPoint(x: 0, y: -470), endPoint: .zero))
            c.oval(0, 0, 268, 22, B.glow.opacity(0.35))
        case .banana:
            for a in [-78.0, -26, 26, 78] { c.fill(.tongue(at: CGPoint(x: 0, y: -6), length: 34, width: 15, lean: a, bend: a > 0 ? 9 : -9), with: .color(B.glow)) }
            c.block(-4, -22, 8, 16, 3, B.ember)
        case .pogo:
            c.line([(0, 0), (0, -26)], 6, B.iron)
            for y in [-26.0, -20, -14, -8] { c.line([(-9, y), (9, y + 4)], 4, B.ironLight) }
            c.line([(-30, -32), (30, -32)], 7, B.flame)
            c.line([(0, -32), (0, -96)], 8, B.water)
            c.line([(-24, -96), (24, -96)], 8, B.water)
        case .unicycle:
            c.stroke(Path(ellipseIn: CGRect(x: -36, y: -36, width: 72, height: 72)), with: .color(B.iron), lineWidth: 8)
            for i in 0..<3 {
                let a = Double(i) * .pi / 3
                c.line([(-33 * cos(a), -33 * sin(a)), (33 * cos(a), 33 * sin(a))], 3, B.ironLight)
            }
            c.line([(-15, 0), (15, 0)], 7, B.flame)
        case .canopy:
            // Its ropes meet at 0.
            c.line([(-72, -150), (-34, 0)], 2.4, B.dust)
            c.line([(72, -150), (34, 0)], 2.4, B.dust)
            let all = Path(ellipseIn: CGRect(x: -98, y: -320, width: 196, height: 196))
            c.fill(all, with: .color(B.water))
            var inside = c
            inside.clip(to: all)
            inside.oval(0, -222, 116, 200, B.tusk)
            inside.oval(0, -222, 50, 200, B.flame)
        case .block:
            // `turn` is its colour, and it stands on its lower side.
            let color = [B.water, B.glow, B.flame, B.grass][Int(turn) % 4]
            c.block(-27, -54, 54, 54, 7, color)
            c.block(-19, -46, 38, 38, 4, B.tusk.opacity(0.35))
        case .feather:
            c.fill(.lock(at: CGPoint(x: 0, y: 16), length: 44, width: 22, lean: 0), with: .color(B.tusk))
            c.line([(0, 24), (0, -20)], 2, B.dust)
        case .wave:
            var p = Path()
            p.move(to: CGPoint(x: -560, y: 24))
            p.addLine(to: CGPoint(x: -560, y: -30))
            p.addCurve(to: CGPoint(x: 40, y: -118), control1: CGPoint(x: -330, y: -40), control2: CGPoint(x: -110, y: -118))
            p.addCurve(to: CGPoint(x: 116, y: -62), control1: CGPoint(x: 92, y: -118), control2: CGPoint(x: 122, y: -92))
            p.addCurve(to: CGPoint(x: 128, y: 24), control1: CGPoint(x: 74, y: -92), control2: CGPoint(x: 40, y: -20))
            p.closeSubpath()
            c.fill(p, with: .color(B.water))
            var foam = Path()
            foam.move(to: CGPoint(x: -300, y: -52))
            foam.addCurve(to: CGPoint(x: 40, y: -113), control1: CGPoint(x: -170, y: -80), control2: CGPoint(x: -60, y: -113))
            foam.addCurve(to: CGPoint(x: 114, y: -66), control1: CGPoint(x: 86, y: -113), control2: CGPoint(x: 114, y: -94))
            c.stroke(foam, with: .color(B.frost), style: StrokeStyle(lineWidth: 11, lineCap: .round))
        case .plane:
            c.shape([(34, 0), (-32, -15), (-20, 0)], B.tusk)
            c.shape([(34, 0), (-20, 0), (-24, 13)], B.dust)
        case .pump:
            // Its handle is a prop of its own: a `.post`.
            c.block(-34, -7, 68, 8, 3, B.iron)
            c.block(-9, -66, 18, 62, 5, B.flame)
        case .hose:
            var p = Path()
            p.move(to: .zero)
            p.addCurve(to: CGPoint(x: 78, y: -2), control1: CGPoint(x: 24, y: 14), control2: CGPoint(x: 50, y: 14))
            c.stroke(p, with: .color(B.ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        case .tile:
            // Chalk on the ground, seen from the side.
            c.shape([(-46, 7), (-34, -7), (46, -7), (34, 7)], B.water)
            c.shape([(-34, 4), (-26, -4), (34, -4), (26, 4)], B.ice)
        case .step:
            c.block(-52, 0, 104, 260, 4, B.dust)
            c.block(-54, 0, 108, 11, 4, B.cream)
        case .wire:
            c.line([(-600, 0), (600, 0)], 5, B.dust)
        default: break
        }
    }
}

extension GraphicsContext {
    /// Every calendar and none: no word, no number, no maker. One of its hours is taken.
    func calendar(_ c: GraphicsContext, left: Double, tick: Double) {
        typealias B = BoarColor
        for x in [-34.0, 34] { c.line([(x, -22), (x * 1.3, -3)], 7, B.hoof) }
        c.block(-56, -124, 112, 110, 14, B.hoof)
        c.block(-51, -119, 102, 100, 10, B.tusk)
        var top = c
        top.clip(to: Path(CGRect(x: -60, y: -130, width: 120, height: 36)))
        top.block(-51, -119, 102, 60, 10, B.flame)
        for x in [-26.0, 26] {
            c.block(x - 4.5, -133, 9, 25, 4.5, B.ink)
            c.block(x - 2, -130, 4, 16, 2, B.ironLight)
        }
        let side = 19.0, step = 23.5
        for row in 0..<3 {
            for column in 0..<4 where !(row == 1 && (1...2).contains(column)) {
                c.block(-44.7 + step * Double(column), -88 + step * Double(row) * 0.94, side, side * 0.84, 4, B.dust.opacity(0.42))
            }
        }
        // The meeting: twice as wide, and it runs out from the left.
        let busy = CGRect(x: -44.7 + step, y: -88 + step * 0.94 - 2.5, width: side + step, height: side * 0.84 + 5)
        c.fill(Path(roundedRect: busy, cornerRadius: 5), with: .color(B.glow.opacity(0.55)))
        var hour = c
        hour.clip(to: Path(roundedRect: busy, cornerRadius: 5))
        hour.fill(Path(CGRect(x: busy.maxX - busy.width * left, y: busy.minY, width: busy.width * left, height: busy.height)), with: .color(B.flame))
        if tick > 0.01 {
            var done = c
            done.translateBy(x: busy.midX, y: busy.midY)
            done.scaleBy(x: tick, y: tick)
            done.disc(0, 0, 17, B.leafDark)
            done.line([(-7.5, 0.5), (-2, 6), (8, -5.5)], 5, B.tusk)
        }
    }
}
