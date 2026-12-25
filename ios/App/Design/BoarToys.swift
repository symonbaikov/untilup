// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// More things to play with. Drawn like the others: around their own middle, or standing on the ground at 0.
extension GraphicsContext {
    func toy(_ c: GraphicsContext, _ kind: Prop.Kind, size: Double = 1, turn: Double = 0) {
        switch kind {
        case .ball:
            let all = Path(ellipseIn: CGRect(x: -20, y: -20, width: 40, height: 40))
            c.fill(all, with: .color(BoarColor.tusk))
            var inside = c
            inside.clip(to: all)
            for i in 0..<3 {
                var p = Path()
                let a = Double(i) * 2 * .pi / 3
                p.move(to: .zero)
                p.addArc(center: .zero, radius: 24, startAngle: .radians(a), endAngle: .radians(a + .pi / 3), clockwise: false)
                p.closeSubpath()
                inside.fill(p, with: .color([BoarColor.flame, BoarColor.glow, BoarColor.water][i]))
            }
            c.fill(Path(ellipseIn: CGRect(x: -4, y: -4, width: 8, height: 8)), with: .color(BoarColor.tusk))
            c.stroke(all, with: .color(BoarColor.dust), lineWidth: 1)
        case .balloon:
            // Held by the end of its string.
            var string = Path()
            string.move(to: .zero)
            string.addCurve(to: CGPoint(x: 0, y: -128), control1: CGPoint(x: 10, y: -42), control2: CGPoint(x: -10, y: -84))
            c.stroke(string, with: .color(BoarColor.dust), lineWidth: 1.8)
            var p = Path()
            p.move(to: CGPoint(x: 0, y: -130))
            p.addCurve(to: CGPoint(x: 0, y: -200), control1: CGPoint(x: -44, y: -154), control2: CGPoint(x: -34, y: -200))
            p.addCurve(to: CGPoint(x: 0, y: -130), control1: CGPoint(x: 34, y: -200), control2: CGPoint(x: 44, y: -154))
            c.fill(p, with: .color(BoarColor.flame))
            c.fill(Path(ellipseIn: CGRect(x: -17, y: -188, width: 9, height: 16)), with: .color(BoarColor.tusk.opacity(0.55)))
            var knot = Path()
            knot.addLines([CGPoint(x: 0, y: -133), CGPoint(x: -5, y: -125), CGPoint(x: 5, y: -125)])
            c.fill(knot, with: .color(BoarColor.flame))
        case .butterfly:
            for side in [-1.0, 1] {
                var w = c
                w.scaleBy(x: side, y: 1)
                w.fill(Path(ellipseIn: CGRect(x: 1, y: -17, width: 19, height: 18)), with: .color(BoarColor.water))
                w.fill(Path(ellipseIn: CGRect(x: 1, y: -2, width: 14, height: 14)), with: .color(BoarColor.ice))
                w.fill(Path(ellipseIn: CGRect(x: 8, y: -12, width: 7, height: 7)), with: .color(BoarColor.tusk))
            }
            c.fill(Path(roundedRect: CGRect(x: -2, y: -12, width: 4, height: 22), cornerRadius: 2), with: .color(BoarColor.hoof))
        case .apple, .core:
            if kind == .apple {
                for x in [-7.0, 7] { c.fill(Path(ellipseIn: CGRect(x: x - 11, y: -14, width: 22, height: 29)), with: .color(BoarColor.flame)) }
                c.fill(Path(ellipseIn: CGRect(x: -12, y: -9, width: 6, height: 9)), with: .color(BoarColor.tusk.opacity(0.5)))
            } else {
                c.fill(Path(ellipseIn: CGRect(x: -11, y: -14, width: 22, height: 10)), with: .color(BoarColor.flame))
                c.fill(Path(ellipseIn: CGRect(x: -11, y: 5, width: 22, height: 10)), with: .color(BoarColor.flame))
                c.fill(Path(roundedRect: CGRect(x: -5, y: -9, width: 10, height: 18), cornerRadius: 4), with: .color(BoarColor.cream))
                c.fill(Path(ellipseIn: CGRect(x: -1.6, y: -3, width: 3.2, height: 6)), with: .color(BoarColor.hoof))
            }
            c.fill(Path(roundedRect: CGRect(x: -1.4, y: -21, width: 2.8, height: 10), cornerRadius: 1.4), with: .color(BoarColor.hoof))
            c.fill(.lock(at: CGPoint(x: 1, y: -15), length: 14, width: 9, lean: 62), with: .color(BoarColor.grass))
        case .bush:
            for (x, y, r, dark) in [
                (-74.0, -34.0, 36.0, true), (72, -36, 38, true), (0, -56, 42, true), (-40, -40, 42, false), (40, -44, 43, false), (0, -34, 40, false), (-82, -20, 22, false), (84, -20, 22, false),
            ] {
                c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: r - y)), with: .color(dark ? BoarColor.leafDark : BoarColor.grass))
            }
            for (x, y) in [(-52.0, -52.0), (-18, -30), (22, -58), (56, -34), (4, -78)] {
                c.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)), with: .color(BoarColor.flame))
            }
        case .puddle:
            c.fill(Path(ellipseIn: CGRect(x: -96, y: -9, width: 192, height: 20)), with: .color(BoarColor.water))
            c.fill(Path(ellipseIn: CGRect(x: -62, y: -5, width: 70, height: 5)), with: .color(BoarColor.ice.opacity(0.8)))
        case .fog:
            c.fill(
                Path(ellipseIn: CGRect(x: -60, y: -40, width: 120, height: 80)),
                with: .radialGradient(Gradient(colors: [BoarColor.frost.opacity(0.75), BoarColor.frost.opacity(0.45), BoarColor.frost.opacity(0)]), center: .zero, startRadius: 6, endRadius: 58))
        case .board:
            for x in [-44.0, 44] {
                c.fill(Path(ellipseIn: CGRect(x: x - 8, y: -16, width: 16, height: 16)), with: .color(BoarColor.glow))
                c.fill(Path(ellipseIn: CGRect(x: x - 3, y: -11, width: 6, height: 6)), with: .color(BoarColor.iron))
            }
            var deck = Path()
            deck.move(to: CGPoint(x: -80, y: -28))
            deck.addQuadCurve(to: CGPoint(x: -56, y: -18), control: CGPoint(x: -70, y: -18))
            deck.addLine(to: CGPoint(x: 56, y: -18))
            deck.addQuadCurve(to: CGPoint(x: 80, y: -28), control: CGPoint(x: 70, y: -18))
            c.stroke(deck, with: .color(BoarColor.water), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
        case .note:
            c.fill(Path(ellipseIn: CGRect(x: -11, y: 4, width: 14, height: 11)), with: .color(BoarColor.glow))
            c.fill(Path(roundedRect: CGRect(x: 0, y: -18, width: 3.4, height: 28), cornerRadius: 1.6), with: .color(BoarColor.glow))
            c.fill(.lock(at: CGPoint(x: 1, y: -17), length: 18, width: 8, lean: 128), with: .color(BoarColor.glow))
        case .paper:
            let sheet = Path(roundedRect: CGRect(x: -15, y: -20, width: 30, height: 40), cornerRadius: 2)
            c.fill(sheet, with: .color(BoarColor.tusk))
            c.stroke(sheet, with: .color(BoarColor.dust), lineWidth: 1.2)
            for y in [-12.0, -5, 2, 9] { c.fill(Path(CGRect(x: -10, y: y, width: y > 5 ? 12 : 20, height: 2.4)), with: .color(BoarColor.dust)) }
        case .heap:
            for (x, y, a) in [(-78.0, -14.0, 74.0), (80, -14, -70), (-52, -30, 38), (54, -32, -34), (-24, -22, 82), (28, -20, 96), (-30, -62, 20), (34, -64, -24), (0, -46, 6), (-4, -88, -12), (0, -20, 88), (62, -16, 80), (-60, -14, 98)] {
                var s = c
                s.translateBy(x: x, y: y)
                s.rotate(by: .degrees(a))
                s.scaleBy(x: 1.55, y: 1.55)
                s.toy(s, .paper)
            }
        case .star:
            let p = Path.star(points: 5, outer: 20, inner: 9)
            c.fill(p, with: .color(BoarColor.glow))
            c.stroke(p, with: .color(BoarColor.glow), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
        case .log:
            c.fill(Path(ellipseIn: CGRect(x: -20, y: -20, width: 40, height: 40)), with: .color(BoarColor.hoof))
            c.fill(Path(ellipseIn: CGRect(x: -15.5, y: -15.5, width: 31, height: 31)), with: .color(BoarColor.cream))
            for r in [10.5, 5.5] { c.stroke(Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)), with: .color(BoarColor.light), lineWidth: 2) }
        case .leaf:
            // Three colours by its size, so that a heap of them is not one.
            let color = [BoarColor.flame, BoarColor.ember, BoarColor.glow][Int((size * 97).rounded()) % 3]
            c.fill(.lock(at: CGPoint(x: 0, y: 12), length: 26, width: 17, lean: 0), with: .color(color))
            c.fill(Path(roundedRect: CGRect(x: -0.8, y: 2, width: 1.6, height: 15), cornerRadius: 0.8), with: .color(BoarColor.hoof))
        case .pile:
            for i in 0..<34 {
                let u = Double(i) / 33 * 2 - 1, layer = Double(i * 7 % 5) / 4
                var l = c
                l.translateBy(x: 92 * u, y: -6 - 46 * layer * (1 - u * u))
                l.rotate(by: .degrees(Double(i * 73 % 360)))
                l.scaleBy(x: 0.9, y: 0.9)
                l.toy(l, .leaf, size: 0.5 + Double(i % 3) / 97)
            }
        case .scrap:
            c.fill(Path(roundedRect: CGRect(x: -6, y: -4, width: 12, height: 8), cornerRadius: 3), with: .color(BoarColor.flame))
        case .lock:
            c.fill(.lock(at: CGPoint(x: 0, y: 8), length: 18, width: 11, lean: 0), with: .color(BoarColor.grass))
        case .water:
            c.fill(Path(roundedRect: CGRect(x: -520, y: -12, width: 940, height: 40), cornerRadius: 12), with: .color(BoarColor.water))
        case .pad:
            c.fill(Path(ellipseIn: CGRect(x: -62, y: 0, width: 124, height: 26)), with: .color(BoarColor.iron))
            c.fill(Path(ellipseIn: CGRect(x: -62, y: -5, width: 124, height: 22)), with: .color(BoarColor.ironLight))
        case .trampoline:
            for x in [-104.0, -36, 36, 104] {
                c.fill(Path(roundedRect: CGRect(x: x - 3, y: -34, width: 6, height: 34), cornerRadius: 3), with: .color(BoarColor.iron))
            }
            var mat = Path()
            mat.move(to: CGPoint(x: -110, y: -36))
            mat.addQuadCurve(to: CGPoint(x: 110, y: -36), control: CGPoint(x: 0, y: -36 + 56 * turn))
            c.stroke(mat, with: .color(BoarColor.water), style: StrokeStyle(lineWidth: 7, lineCap: .round))
            for x in [-110.0, 110] { c.fill(Path(ellipseIn: CGRect(x: x - 7, y: -43, width: 14, height: 14)), with: .color(BoarColor.glow)) }
        case .rope:
            var p = Path()
            p.move(to: CGPoint(x: -150, y: -96))
            p.addCurve(to: CGPoint(x: 150, y: -96), control1: CGPoint(x: -120, y: -96 + 132 * turn), control2: CGPoint(x: 120, y: -96 + 132 * turn))
            c.stroke(p, with: .color(BoarColor.glow), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            for x in [-150.0, 150] { c.fill(Path(roundedRect: CGRect(x: x - 5, y: -100, width: 10, height: 26), cornerRadius: 5), with: .color(BoarColor.flame)) }
        default: toy2(c, kind, turn: turn)
        }
    }
}
