// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// Who sits on the boar's back when a medal for push-ups comes. All look to the right and stand on 0.
extension GraphicsContext {
    func load(_ c: GraphicsContext, _ prop: Prop) {
        var c = self.around(c, prop)
        switch prop.kind {
        case .car: car(&c, lights: prop.bend, wheels: prop.flap)
        case .elephant: elephant(&c, trunk: prop.bend, ears: prop.flap)
        case .longneck: longneck(&c, neck: prop.bend, startled: prop.flap)
        default: whale(&c, tail: prop.bend, spout: prop.flap)
        }
    }

    /// They turn around their middle, not around their feet.
    private func around(_ c: GraphicsContext, _ prop: Prop) -> GraphicsContext {
        var c = c
        let middle: Double = switch prop.kind {
        case .car: -58
        case .whale: -66
        default: -110
        }
        c.translateBy(x: 0, y: middle)
        c.rotate(by: .degrees(prop.turn))
        c.translateBy(x: 0, y: -middle)
        return c
    }

    /// Thick at its root and thin at its tip: a trunk, a neck, a tail.
    private func limb(_ a: CGPoint, _ b: CGPoint, _ d: CGPoint, _ e: CGPoint, _ from: Double, _ to: Double, _ color: Color) {
        var left: [CGPoint] = [], right: [CGPoint] = []
        for i in 0...20 {
            let t = Double(i) / 20, u = 1 - t
            let (k0, k1, k2, k3) = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
            let x = k0 * a.x + k1 * b.x + k2 * d.x + k3 * e.x, y = k0 * a.y + k1 * b.y + k2 * d.y + k3 * e.y
            let (l0, l1, l2) = (u * u, 2 * u * t, t * t)
            let dx = l0 * (b.x - a.x) + l1 * (d.x - b.x) + l2 * (e.x - d.x), dy = l0 * (b.y - a.y) + l1 * (d.y - b.y) + l2 * (e.y - d.y)
            let long = max(0.001, (dx * dx + dy * dy).squareRoot()), half = (from + (to - from) * t) / 2
            left.append(CGPoint(x: x - dy / long * half, y: y + dx / long * half))
            right.append(CGPoint(x: x + dy / long * half, y: y - dx / long * half))
        }
        var p = Path()
        p.addLines(left + right.reversed())
        p.closeSubpath()
        fill(p, with: .color(color))
        disc(a.x, a.y, from / 2, color)
        disc(e.x, e.y, to / 2, color)
    }

    private func eye(_ x: Double, _ y: Double, _ r: Double, glad: Bool = false, wide: Double = 0) {
        if glad {
            var p = Path()
            p.addArc(center: CGPoint(x: x, y: y + r * 0.5), radius: r, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
            stroke(p, with: .color(BoarColor.ink), style: StrokeStyle(lineWidth: r * 0.6, lineCap: .round))
            return
        }
        if wide > 0.02 { disc(x, y, r * (1 + 0.7 * wide), BoarColor.tusk) }
        disc(x, y, r, BoarColor.ink)
        disc(x + r * 0.32, y - r * 0.36, r * 0.34, BoarColor.tusk)
    }

    private func car(_ c: inout GraphicsContext, lights: Double, wheels: Double) {
        typealias B = BoarColor
        if lights > 0.02 {
            var beam = Path()
            beam.addLines([CGPoint(x: 126, y: -62), CGPoint(x: 330, y: -112), CGPoint(x: 330, y: 0), CGPoint(x: 126, y: -46)])
            c.fill(beam, with: .linearGradient(Gradient(colors: [B.glow.opacity(0.75 * lights), B.glow.opacity(0)]), startPoint: CGPoint(x: 126, y: 0), endPoint: CGPoint(x: 320, y: 0)))
        }
        // The roof, its windows, and all below.
        var roof = Path()
        roof.move(to: CGPoint(x: -98, y: -68))
        roof.addQuadCurve(to: CGPoint(x: -52, y: -124), control: CGPoint(x: -88, y: -122))
        roof.addLine(to: CGPoint(x: 18, y: -124))
        roof.addQuadCurve(to: CGPoint(x: 78, y: -68), control: CGPoint(x: 54, y: -122))
        roof.closeSubpath()
        c.fill(roof, with: .color(B.deep))
        c.shape([(-78, -74), (-62, -108), (-24, -110), (-24, -74)], B.frost)
        c.shape([(-10, -74), (-10, -110), (16, -110), (54, -74)], B.frost)
        var low = Path()
        low.move(to: CGPoint(x: -134, y: -24))
        low.addQuadCurve(to: CGPoint(x: -116, y: -76), control: CGPoint(x: -138, y: -72))
        low.addLine(to: CGPoint(x: 70, y: -76))
        low.addQuadCurve(to: CGPoint(x: 136, y: -24), control: CGPoint(x: 136, y: -70))
        low.closeSubpath()
        c.fill(low, with: .color(B.water))
        c.block(-138, -34, 276, 15, 7, B.iron)
        c.line([(-17, -70), (-17, -40)], 2.4, B.deep)
        c.block(-8, -62, 18, 5, 2.5, B.frost)
        c.block(-134, -62, 12, 15, 5, B.flame)
        c.oval(120, -54, 17, 20, lights > 0.3 ? B.glow : B.cream)
        for x in [-80.0, 78] {
            c.disc(x, -24, 34, B.deep)
            c.disc(x, -25, 25, B.ink)
            c.disc(x, -25, 14, B.ironLight)
            for i in 0..<3 {
                let a = wheels * 2 * .pi + Double(i) * .pi / 3
                c.line([(x - 11 * cos(a), -25 - 11 * sin(a)), (x + 11 * cos(a), -25 + 11 * sin(a))], 2.4, B.iron)
            }
        }
    }

    private func elephant(_ c: inout GraphicsContext, trunk: Double, ears: Double) {
        typealias B = BoarColor
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        func between(_ a: CGPoint, _ b: CGPoint) -> CGPoint { p(a.x + (b.x - a.x) * trunk, a.y + (b.y - a.y) * trunk) }
        // The tail, and the two legs behind.
        c.limb(p(-118, -150), p(-146, -140), p(-146, -106), p(-150, -84), 9, 5, B.hideDark)
        c.disc(-150, -80, 7, B.ink)
        c.block(-72, -96, 42, 96, 14, B.hideDark)
        c.block(16, -96, 42, 96, 14, B.hideDark)
        // The body with the legs in front.
        c.block(-116, -96, 46, 96, 15, B.hide)
        c.block(-24, -96, 46, 96, 15, B.hide)
        c.oval(-30, -142, 200, 152, B.hide)
        c.oval(-34, -186, 120, 44, B.hideLight.opacity(0.5))
        for x in [-116.0, -24] {
            for i in 0..<3 { c.oval(x + 9 + 14 * Double(i), -4, 11, 9, B.cream) }
        }
        // The trunk hangs, or stands high.
        let up = trunk > 0.7
        c.limb(p(116, -154), between(p(166, -146), p(178, -138)), between(p(156, -84), p(196, -178)), between(p(172, -40), p(174, -234)), 42, 19, B.hide)
        // The mouth, open while it blows its horn.
        if up { c.oval(107, -121, 26, 20, B.ink) }
        c.disc(80, -166, 58, B.hide)
        c.oval(86, -200, 62, 26, B.hideLight.opacity(0.5))
        c.limb(p(112, -132), p(126, -118), p(142, -116), p(154, -128), 12, 5, B.tusk)
        c.eye(104, -174, 8.5, glad: up)
        c.oval(88, -148, 20, 12, B.blush.opacity(0.35))
        // The ear, in front of all.
        var ear = c
        ear.translateBy(x: 62, y: -198)
        ear.rotate(by: .degrees(8 + 24 * ears))
        ear.scaleBy(x: 1 + 0.22 * ears, y: 1)
        var leaf = Path()
        leaf.move(to: p(10, -8))
        leaf.addCurve(to: p(-22, 96), control1: p(28, 40), control2: p(8, 96))
        leaf.addCurve(to: p(10, -8), control1: p(-86, 96), control2: p(-82, -26))
        ear.fill(leaf, with: .color(B.hideDark))
        ear.translateBy(x: -4, y: 7)
        ear.scaleBy(x: 0.78, y: 0.78)
        ear.fill(leaf, with: .color(B.snout.opacity(0.55)))
    }

    private func longneck(_ c: inout GraphicsContext, neck: Double, startled: Double) {
        typealias B = BoarColor
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        c.limb(p(-70, -92), p(-126, -86), p(-150, -34), p(-206, -42 - 16 * neck), 62, 6, B.grass)
        c.block(-66, -70, 38, 70, 14, B.leafDark)
        c.block(28, -70, 38, 70, 14, B.leafDark)
        // The neck bends forward and back, and the head stays level.
        let head = p(112 + 54 * neck, -304 + 26 * abs(neck))
        c.limb(p(56, -108), p(118, -150), p(74 + 16 * neck, -238), head, 66, 27, B.grass)
        c.oval(-6, -98, 186, 112, B.grass)
        c.oval(2, -64, 128, 40, B.cream.opacity(0.75))
        c.block(-94, -74, 42, 74, 15, B.grass)
        c.block(-2, -74, 42, 74, 15, B.grass)
        for x in [-94.0, -2] {
            for i in 0..<3 { c.oval(x + 8 + 13 * Double(i), -4, 10, 8, B.cream) }
        }
        for (x, y, r) in [(-52.0, -128.0, 11.0), (-24, -140, 8), (-70, -106, 7), (6, -132, 10), (36, -118, 7)] { c.disc(x, y, r, B.leafDark) }
        c.oval(head.x + 14, head.y + 2, 68, 42, B.grass)
        c.oval(head.x + 28, head.y + 8, 46, 28, B.grass)
        c.disc(head.x - 2, head.y - 16, 10, B.grass)
        c.disc(head.x + 43, head.y + 2, 2.2, B.leafDark)
        if startled > 0.5 {
            c.oval(head.x + 32, head.y + 15, 14, 11, B.ink)
        } else {
            var smile = Path()
            smile.move(to: p(head.x + 18, head.y + 12))
            smile.addQuadCurve(to: p(head.x + 45, head.y + 10), control: p(head.x + 33, head.y + 21))
            c.stroke(smile, with: .color(B.ink), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        c.eye(head.x + 8, head.y - 7, 7, wide: startled)
    }

    private func whale(_ c: inout GraphicsContext, tail: Double, spout: Double) {
        typealias B = BoarColor
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        if spout > 0.02 {
            // Two arms of water out of the top of its head.
            for side in [-1.0, 1] {
                let high = 92 * spout
                c.limb(p(70, -124), p(70, -124 - high * 0.8), p(70 + 20 * side, -124 - high * 1.25), p(70 + 46 * spout * side, -124 - high * 0.72), 12, 8, B.ice)
                c.disc(70 + 46 * spout * side, -122 - high * 0.72, 9 * spout, B.ice)
            }
        }
        let end = p(-176, -78 - 58 * tail)
        for (x, y) in [(-34.0, -30.0), (10, -40)] {
            c.limb(end, p(end.x + x * 0.2, end.y + y * 0.6), p(end.x + x * 0.8, end.y + y), p(end.x + x, end.y + y), 20, 7, B.deep)
        }
        c.limb(p(-22, -72), p(-100, -74), p(-146, -60 - 20 * tail), end, 104, 18, B.deep)
        var body = Path()
        body.move(to: p(-90, -22))
        body.addCurve(to: p(-40, -122), control1: p(-120, -80), control2: p(-90, -114))
        body.addCurve(to: p(164, -66), control1: p(50, -142), control2: p(158, -128))
        body.addCurve(to: p(70, 0), control1: p(168, -18), control2: p(124, 0))
        body.addCurve(to: p(-90, -22), control1: p(0, 2), control2: p(-60, 0))
        c.fill(body, with: .color(B.deep))
        var below = c
        below.clip(to: body)
        below.oval(70, -8, 250, 86, B.frost)
        for i in 0..<4 { below.line([(-10 + 12 * Double(i), -26 + 8 * Double(i)), (140 - 8 * Double(i), -30 + 9 * Double(i))], 2.2, B.ice) }
        below.oval(20, -122, 170, 26, B.water.opacity(0.7))
        var fin = c
        fin.translateBy(x: 26, y: -34)
        fin.rotate(by: .degrees(-26 + 34 * tail))
        fin.limb(p(0, 0), p(-14, 14), p(-34, 26), p(-62, 26), 30, 9, B.water)
        c.eye(116, -62, 8, glad: spout > 0.6)
        c.oval(100, -46, 20, 11, B.blush.opacity(0.35))
    }
}
