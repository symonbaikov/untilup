// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// Clouds, lightning, and a shadow that is late.
extension GraphicsContext {
    func thunder(_ c: GraphicsContext, _ prop: Prop) {
        typealias B = BoarColor
        switch prop.kind {
        case .storm:
            var cloud = Path()
            for (x, y, r) in [(-78.0, 6.0, 34.0), (-36, -14, 46), (18, -20, 52), (66, -4, 40), (100, 12, 26)] { cloud.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
            cloud.addRoundedRect(in: CGRect(x: -112, y: 2, width: 238, height: 38), cornerSize: CGSize(width: 19, height: 19))
            c.fill(cloud, with: .linearGradient(Gradient(colors: [B.hideDark, B.ridge]), startPoint: CGPoint(x: 0, y: -72), endPoint: CGPoint(x: 0, y: 34)))
        case .flash:
            // Gone before the lower edge of the picture.
            c.fill(Path(CGRect(x: -900, y: -900, width: 1800, height: 1115)), with: .linearGradient(
                Gradient(colors: [B.frost, B.ice.opacity(0.8), B.ice.opacity(0)]), startPoint: CGPoint(x: 0, y: -380), endPoint: CGPoint(x: 0, y: 212)))
        case .ray:
            let long = prop.bend, thick = prop.flap
            for (much, color, seen) in [(3.4, B.ice, 0.22), (1.9, B.glow, 0.55), (1.2, B.glow, 1), (0.6, B.tusk, 1)] {
                let w = thick * much
                c.fill(Path(roundedRect: CGRect(x: -w / 2, y: -w / 2, width: long + w, height: w), cornerRadius: w / 2), with: .color(color.opacity(seen)))
            }
        default:
            shade(c, runs: prop.bend, steps: prop.flap)
        }
    }

    /// He, all dark, but for the eyes. It looks where he went.
    private func shade(_ c: GraphicsContext, runs: Double, steps: Double) {
        typealias B = BoarColor
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let bob = 7 * runs * abs(sin(steps * 2 * .pi))
        var all = Path()
        for (i, x) in [-52.0, -26, 8, 30].enumerated() {
            let swing = 30 * runs * sin(steps * 2 * .pi + [0, 2.6, 0.6, 3.4][i])
            var leg = Path()
            leg.move(to: p(x, -46))
            leg.addLine(to: p(x + swing, -11 - 0.24 * abs(swing)))
            all.addPath(leg.strokedPath(StrokeStyle(lineWidth: 22, lineCap: .round)))
        }
        var top = Path()
        top.addRoundedRect(in: CGRect(x: -80, y: -106, width: 126, height: 84), cornerSize: CGSize(width: 42, height: 42))
        top.addEllipse(in: CGRect(x: -32, y: -164, width: 122, height: 108))
        // Ears, and the mane. Blown back when he runs.
        for (a, b, tip) in [(p(-22, -128), p(4, -152), p(-34, -176)), (p(56, -152), p(82, -130), p(96, -176))] { top.addLines([a, tip, b]); top.closeSubpath() }
        for (x, y, dx, dy) in [(40.0, -154.0, 8.0, -46.0), (18, -156, -4, -62), (-8, -146, -26, -54), (-30, -124, -44, -40), (-52, -100, -48, -26), (-68, -78, -42, -8)] {
            top.addLines([p(x - 15, y + 12), p(x + dx - 24 * runs, y + dy + 16 * runs), p(x + 15, y + 8)])
            top.closeSubpath()
        }
        // One after the other: in one path the legs would cut holes into it.
        for part in [all, top.applying(CGAffineTransform(translationX: 0, y: -bob))] {
            c.fill(part, with: .color(B.hideDark))
            c.fill(part, with: .linearGradient(Gradient(colors: [B.ridge.opacity(0.35), B.ridge]), startPoint: p(0, -180), endPoint: p(0, -30)))
        }
        for x in [16.0, 60] {
            c.oval(x, -112 - bob, 21, 24, B.frost)
            c.disc(x + 3.5, -111 - bob, 5.5, B.ink)
        }
    }
}
