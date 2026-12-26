// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// What the boar plays with. Each is drawn around its own middle, about 40 units large; things on the ground stand on it.
extension GraphicsContext {
    func draw(_ prop: Prop) {
        guard prop.opacity > 0.01, prop.size > 0.01 else { return }
        var c = self
        c.opacity *= prop.opacity
        c.translateBy(x: prop.at.x, y: prop.at.y)
        if ![.ice, .trampoline, .rope, .stalk, .rainbow, .marshmallow, .curtain, .block, .crater, .rock].contains(prop.kind) { c.rotate(by: .degrees(prop.turn)) }
        c.scaleBy(x: prop.size * prop.width, y: prop.size)
        switch prop.kind {
        case .dust:
            // One cloud, not three circles.
            var cloud = Path()
            for (x, y, r) in [(-7.0, 1.0, 8.0), (4, -3, 10), (11, 3, 6)] { cloud.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
            c.fill(cloud, with: .color(BoarColor.dust))
        case .spark:
            c.fill(.star(points: 4, outer: 9, inner: 3), with: .color(BoarColor.glow))
        case .wisp:
            // An ember with light around it, or it is lost against his fur.
            c.fill(
                Path(ellipseIn: CGRect(x: -17, y: -20, width: 34, height: 34)),
                with: .radialGradient(
                    Gradient(colors: [BoarColor.glow, BoarColor.glow.opacity(0.7), BoarColor.glow.opacity(0)]), center: CGPoint(x: 0, y: -3), startRadius: 3, endRadius: 17))
            ember(c)
        case .ember:
            ember(c)
        case .flake:
            flake(c)
        case .bolt:
            // Light around it, or it is lost against his fur.
            c.stroke(.bolt, with: .color(BoarColor.tusk), style: StrokeStyle(lineWidth: 9, lineJoin: .round))
            c.stroke(.bolt, with: .color(BoarColor.flame), style: StrokeStyle(lineWidth: 4, lineJoin: .round))
            c.fill(.bolt, with: .color(BoarColor.glow))
        case .comet:
            // Drawn as if it went to the right.
            let hot: [(Double, Double, Color, Double)] = [(520, 190, BoarColor.flame, 0.5), (400, 156, BoarColor.ember, 0.75), (270, 120, BoarColor.glow, 0.85)]
            for (length, wide, color, seen) in hot {
                var p = Path()
                p.move(to: CGPoint(x: -length, y: 0))
                p.addCurve(to: CGPoint(x: 30, y: -wide / 2), control1: CGPoint(x: -length * 0.6, y: -wide * 0.16), control2: CGPoint(x: -length * 0.25, y: -wide / 2))
                p.addArc(center: CGPoint(x: 30, y: 0), radius: wide / 2, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
                p.addCurve(to: CGPoint(x: -length, y: 0), control1: CGPoint(x: -length * 0.25, y: wide / 2), control2: CGPoint(x: -length * 0.6, y: wide * 0.16))
                c.fill(p, with: .linearGradient(Gradient(colors: [color.opacity(0), color.opacity(seen)]), startPoint: CGPoint(x: -length, y: 0), endPoint: CGPoint(x: 20, y: 0)))
            }
        case .shock:
            c.stroke(Path(ellipseIn: CGRect(x: -60, y: -9, width: 120, height: 18)), with: .color(BoarColor.glow), lineWidth: 5)
        case .crater:
            c.fill(Path(ellipseIn: CGRect(x: -112, y: -15, width: 224, height: 30)), with: .color(BoarColor.hoof))
            c.fill(Path(ellipseIn: CGRect(x: -96, y: -10, width: 192, height: 23)), with: .color(BoarColor.ink))
            c.opacity *= prop.turn
            c.fill(Path(ellipseIn: CGRect(x: -96, y: -10, width: 192, height: 23)), with: .radialGradient(
                Gradient(colors: [BoarColor.glow, BoarColor.flame, BoarColor.flame.opacity(0)]), center: .zero, startRadius: 4, endRadius: 92))
        case .kettlebell:
            c.stroke(
                Path(roundedRect: CGRect(x: -14, y: -50, width: 28, height: 28), cornerRadius: 11), with: .color(BoarColor.iron), lineWidth: 7)
            c.disc(0, -19, 20, BoarColor.iron)
            c.fill(Path(ellipseIn: CGRect(x: -13, y: -33, width: 14, height: 8)), with: .color(BoarColor.ironLight))
            c.translateBy(x: 0, y: -16)
            c.scaleBy(x: 0.42, y: 0.42)
            c.fill(.bolt, with: .color(BoarColor.ember))
        case .dirt:
            c.fill(Path(roundedRect: CGRect(x: -5, y: -4, width: 10, height: 8), cornerRadius: 3), with: .color(BoarColor.hoof))
        case .tuft:
            for (x, l, lean) in [(-5.0, 15.0, -22.0), (0, 21, 2), (5, 16, 24)] {
                c.fill(.tongue(at: CGPoint(x: x, y: 1), length: l, width: 7, lean: lean, bend: 1), with: .color(BoarColor.grass))
            }
        case .stone:
            c.fill(Path(ellipseIn: CGRect(x: -11, y: -9, width: 22, height: 12)), with: .color(BoarColor.dust))
        case .post:
            c.fill(Path(roundedRect: CGRect(x: -3.5, y: -104, width: 7, height: 104), cornerRadius: 3), with: .color(BoarColor.iron))
            c.fill(Path(roundedRect: CGRect(x: -11, y: -5, width: 22, height: 5), cornerRadius: 2.5), with: .color(BoarColor.iron))
        case .bar:
            c.fill(Path(roundedRect: CGRect(x: -40, y: -3.5, width: 80, height: 7), cornerRadius: 3.5), with: .color(BoarColor.flame))
            for x in [-26.0, 0, 26] { c.fill(Path(CGRect(x: x - 5, y: -3.5, width: 10, height: 7)), with: .color(BoarColor.tusk)) }
        case .bubble:
            c.disc(0, 0, 14, BoarColor.ice.opacity(0.75))
            c.stroke(Path(ellipseIn: CGRect(x: -14, y: -14, width: 28, height: 28)), with: .color(BoarColor.frost), lineWidth: 1.6)
            c.fill(Path(ellipseIn: CGRect(x: -8, y: -9, width: 7, height: 5)), with: .color(BoarColor.frost))
        case .drop:
            c.fill(.tongue(at: CGPoint(x: 0, y: 3), length: 12, width: 8, lean: 0, bend: 0), with: .color(BoarColor.ice))
        case .shard:
            var p = Path()
            p.addLines([CGPoint(x: -9, y: 6), CGPoint(x: -3, y: -10), CGPoint(x: 10, y: -4), CGPoint(x: 6, y: 8)])
            p.closeSubpath()
            c.fill(p, with: .color(BoarColor.ice))
            c.stroke(p, with: .color(BoarColor.frost), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
        case .chunk:
            var p = Path()
            p.addLines([CGPoint(x: -12, y: 5), CGPoint(x: -9, y: -7), CGPoint(x: 2, y: -11), CGPoint(x: 12, y: -3), CGPoint(x: 8, y: 9), CGPoint(x: -4, y: 11)])
            p.closeSubpath()
            c.fill(p, with: .color(BoarColor.rock))
            var top = Path()
            top.addLines([CGPoint(x: -9, y: -7), CGPoint(x: 2, y: -11), CGPoint(x: 12, y: -3), CGPoint(x: 0, y: -2)])
            top.closeSubpath()
            c.fill(top, with: .color(BoarColor.rockLight))
        case .rock:
            rock(c, cracked: prop.turn)
        case .ice:
            ice(c, cracked: prop.turn)
        default:
            toy(c, prop.kind, size: prop.size, turn: prop.turn)
        }
    }

    func disc(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(color))
    }

    private func ember(_ c: GraphicsContext) {
        c.fill(.tongue(at: CGPoint(x: 0, y: 6), length: 20, width: 13, lean: 0, bend: 3), with: .color(BoarColor.flame))
        c.fill(.tongue(at: CGPoint(x: 0, y: 6), length: 13, width: 8, lean: 0, bend: 2), with: .color(BoarColor.ember))
        c.fill(.tongue(at: CGPoint(x: 0, y: 6), length: 7, width: 5, lean: 0, bend: 1), with: .color(BoarColor.glow))
    }

    private func flake(_ c: GraphicsContext) {
        var p = Path()
        for i in 0..<6 {
            var arm = Path()
            arm.move(to: .zero)
            arm.addLine(to: CGPoint(x: 0, y: -17))
            for side in [-1.0, 1] {
                arm.move(to: CGPoint(x: 0, y: -9))
                arm.addLine(to: CGPoint(x: 5.5 * side, y: -14))
            }
            p.addPath(arm, transform: CGAffineTransform(rotationAngle: Double(i) * .pi / 3))
        }
        c.stroke(p, with: .color(AppColor.ice), style: StrokeStyle(lineWidth: 5.4, lineCap: .round))
        c.stroke(p, with: .color(BoarColor.frost), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
    }

    /// Higher than he is, with something bright inside. `at` is the middle of its foot.
    private func rock(_ c: GraphicsContext, cracked: Double) {
        func shape(_ points: [(Double, Double)]) -> Path {
            var p = Path()
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            p.closeSubpath()
            return p
        }
        let whole = shape([(-98, 2), (-104, -62), (-84, -128), (-92, -176), (-46, -238), (18, -262), (66, -226), (84, -160), (106, -104), (100, 2)])
        if cracked > 0 {
            c.fill(Path(ellipseIn: CGRect(x: -210, y: -340, width: 420, height: 420)), with: .radialGradient(
                Gradient(colors: [BoarColor.glow.opacity(0.55 * cracked), BoarColor.ember.opacity(0)]), center: CGPoint(x: 0, y: -130), startRadius: 40, endRadius: 210))
        }
        c.fill(whole, with: .color(BoarColor.rock))
        var inside = c
        inside.clip(to: whole)
        for (points, color) in [
            ([(-92.0, -176.0), (-46, -238), (18, -262), (6, -196), (-38, -160)], BoarColor.rockLight),
            ([(-104, -62), (-84, -128), (-92, -176), (-38, -160), (-52, -84)], BoarColor.rockLight.opacity(0.45)),
            ([(18, -262), (66, -226), (84, -160), (106, -104), (100, 2), (46, 2), (62, -90), (30, -150), (6, -196)], BoarColor.rockDark),
            ([(-98, 2), (-104, -62), (-52, -84), (-30, 2)], BoarColor.rockDark.opacity(0.4)),
        ] { inside.fill(shape(points), with: .color(color)) }
        guard cracked > 0 else { return }
        // From where he hits it.
        for (points, late) in [
            ([(-100.0, -96.0), (-66, -104), (-48, -78), (-14, -108), (6, -88), (44, -116), (70, -98), (104, -112)], 0.0),
            ([(-48, -78), (-40, -40), (-62, -22), (-50, 4)], 0.15), ([(-14, -108), (-26, -152), (0, -184), (-12, -222), (10, -260)], 0.2),
            ([(6, -88), (22, -52), (10, -26), (26, 4)], 0.4), ([(44, -116), (52, -160), (40, -196), (62, -226)], 0.5),
            ([(-26, -152), (-58, -164), (-90, -160)], 0.55),
        ] {
            let grown = min(1, max(0, (cracked - late) / 0.45))
            guard grown > 0 else { continue }
            var line = Path()
            line.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            let seen = line.trimmedPath(from: 0, to: grown), wide = 3 + 6 * cracked
            inside.stroke(seen, with: .color(BoarColor.ember), style: StrokeStyle(lineWidth: wide + 5, lineCap: .round, lineJoin: .miter))
            inside.stroke(seen, with: .color(BoarColor.glow), style: StrokeStyle(lineWidth: wide, lineCap: .round, lineJoin: .miter))
            inside.stroke(seen, with: .color(BoarColor.tusk), style: StrokeStyle(lineWidth: wide * 0.4, lineCap: .round, lineJoin: .miter))
        }
    }

    /// A block around the whole boar. `at` is the middle of its foot.
    private func ice(_ c: GraphicsContext, cracked: Double) {
        var block = Path()
        block.addLines([
            CGPoint(x: -118, y: 4), CGPoint(x: -124, y: -120), CGPoint(x: -104, y: -192), CGPoint(x: -20, y: -226), CGPoint(x: 78, y: -222),
            CGPoint(x: 122, y: -178), CGPoint(x: 126, y: -60), CGPoint(x: 118, y: 4),
        ])
        block.closeSubpath()
        c.fill(block, with: .color(BoarColor.ice.opacity(0.5)))
        var light = c
        light.clip(to: block)
        for (x, w) in [(-96.0, 26.0), (-58, 10)] {
            var p = Path()
            p.addLines([CGPoint(x: x, y: 10), CGPoint(x: x + 90, y: -240), CGPoint(x: x + 90 + w, y: -240), CGPoint(x: x + w, y: 10)])
            light.fill(p, with: .color(BoarColor.frost.opacity(0.5)))
        }
        c.stroke(block, with: .color(BoarColor.frost), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
        guard cracked > 0 else { return }
        var cracks = Path()
        cracks.addLines([CGPoint(x: 78, y: -222), CGPoint(x: 52, y: -168), CGPoint(x: 70, y: -128), CGPoint(x: 34, y: -84), CGPoint(x: 46, y: -40)])
        cracks.addLines([CGPoint(x: -124, y: -120), CGPoint(x: -78, y: -104), CGPoint(x: -62, y: -62), CGPoint(x: -22, y: -56), CGPoint(x: -8, y: -14)])
        cracks.addLines([CGPoint(x: 126, y: -60), CGPoint(x: 92, y: -70), CGPoint(x: 70, y: -128)])
        cracks.addLines([CGPoint(x: -20, y: -226), CGPoint(x: -34, y: -176), CGPoint(x: -12, y: -148)])
        c.stroke(cracks.trimmedPath(from: 0, to: cracked), with: .color(BoarColor.tusk), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
    }
}

extension Path {
    /// Our own bolt, 44 units high.
    static let bolt: Path = {
        var p = Path()
        p.addLines([
            CGPoint(x: 6, y: -24), CGPoint(x: -15, y: 4), CGPoint(x: -2, y: 4), CGPoint(x: -7, y: 24), CGPoint(x: 15, y: -5), CGPoint(x: 2, y: -5),
        ])
        p.closeSubpath()
        return p
    }()

    static func star(points: Int, outer: Double, inner: Double) -> Path {
        var p = Path()
        p.addLines((0..<points * 2).map { i in
            let r = i % 2 == 0 ? outer : inner, a = Double(i) * .pi / Double(points) - .pi / 2
            return CGPoint(x: r * cos(a), y: r * sin(a))
        })
        p.closeSubpath()
        return p
    }
}
