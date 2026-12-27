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
        if ![.ice, .trampoline, .rope, .stalk, .rainbow, .marshmallow, .curtain, .block, .crater, .rock, .peak, .blaze, .road, .hills, .town, .bloom, .car, .elephant, .longneck, .whale].contains(prop.kind) { c.rotate(by: .degrees(prop.turn)) }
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
        case .peak:
            peak(c, ends: prop.turn - prop.at.y)
        case .range:
            for (points, color) in [
                ([(-420.0, 60.0), (-330, -40), (-280, -14), (-196, -92), (-110, 4), (-40, -58), (30, 20), (120, -34), (200, 10), (282, -118), (390, -30), (440, 60)], BoarColor.ridgeFar),
                ([(-420, 60), (-360, 10), (-262, -52), (-150, -96), (-70, 10), (10, 40), (150, 34), (230, -20), (318, -60), (440, 60)], BoarColor.ridgeFar.opacity(0.6)),
            ] {
                var p = Path()
                p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
                p.closeSubpath()
                c.fill(p, with: .linearGradient(Gradient(colors: [color, color.opacity(0)]), startPoint: CGPoint(x: 0, y: -60), endPoint: CGPoint(x: 0, y: 34)))
            }
        case .mist:
            // One shape, or the circles are seen in it.
            var cloud = Path()
            for (x, y, r) in [(-15.0, 2.0, 7.0), (-7, -4, 9), (4, -6, 11), (14, -1, 8), (21, 4, 5)] { cloud.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
            cloud.addRoundedRect(in: CGRect(x: -21, y: 0, width: 46, height: 9), cornerSize: CGSize(width: 4.5, height: 4.5))
            c.fill(cloud, with: .color(BoarColor.frost))
        case .beacon:
            for (x, y, turn) in [(-6.0, -8.0, 0.0), (10, -20, 14), (-10, -22, -16), (0, -34, 58), (4, -36, -56)] {
                var log = c
                log.translateBy(x: x, y: y)
                log.rotate(by: .degrees(turn))
                log.fill(Path(roundedRect: CGRect(x: -44, y: -8, width: 88, height: 16), cornerRadius: 7), with: .color(BoarColor.hoof))
                log.fill(Path(roundedRect: CGRect(x: -40, y: -6, width: 70, height: 4), cornerRadius: 2), with: .color(BoarColor.shade.opacity(0.7)))
                log.fill(Path(ellipseIn: CGRect(x: 34, y: -8, width: 11, height: 16)), with: .color(BoarColor.cream))
            }
        case .blaze:
            blaze(c, turn: prop.turn)
        case .moon:
            c.fill(Path(ellipseIn: CGRect(x: -110, y: -110, width: 220, height: 220)), with: .radialGradient(
                Gradient(colors: [BoarColor.cream.opacity(0.3), BoarColor.cream.opacity(0)]), center: .zero, startRadius: 24, endRadius: 110))
            c.disc(0, 0, 32, BoarColor.cream)
            for (x, y, r) in [(-11.0, -8.0, 7.0), (10, 6, 9), (6, -16, 4), (-9, 15, 5)] { c.disc(x, y, r, BoarColor.dust.opacity(0.6)) }
        case .hills:
            hills(c, gone: prop.turn)
        case .road:
            road(c, gone: prop.turn)
        case .milestone, .goal:
            milestone(c, isGold: prop.kind == .goal)
        case .skid:
            c.fill(Path(CGRect(x: -100, y: -3, width: 100, height: 6)), with: .linearGradient(
                Gradient(colors: [BoarColor.flame.opacity(0.35), BoarColor.flame, BoarColor.glow]), startPoint: CGPoint(x: -100, y: 0), endPoint: .zero))
        case .beam, .goldBeam:
            let isGold = prop.kind == .goldBeam
            var p = Path()
            p.addLines([CGPoint(x: -88, y: -8), CGPoint(x: 70, y: -8), CGPoint(x: 64, y: -3), CGPoint(x: 75, y: 0), CGPoint(x: 66, y: 4), CGPoint(x: 73, y: 8), CGPoint(x: -88, y: 8)])
            p.closeSubpath()
            if isGold {
                c.fill(Path(ellipseIn: CGRect(x: -95, y: -34, width: 190, height: 68)), with: .radialGradient(
                    Gradient(colors: [BoarColor.glow.opacity(0.4), BoarColor.glow.opacity(0)]), center: .zero, startRadius: 6, endRadius: 80))
            }
            // The stripes go on from one half to the other.
            let light = isGold ? BoarColor.glow : BoarColor.tusk, dark = isGold ? BoarColor.ember : BoarColor.flame, isLeft = prop.width > 0
            c.fill(p, with: .color(isLeft ? light : dark))
            var inside = c
            inside.clip(to: p)
            for x in stride(from: -84.0, to: 75, by: 50) {
                inside.fill(Path(CGRect(x: x, y: -8, width: 25, height: 16)), with: .color(isLeft ? dark : light))
            }
            inside.fill(Path(CGRect(x: -88, y: -8, width: 163, height: 4)), with: .color(BoarColor.tusk.opacity(0.35)))
        case .rails:
            rails(c)
        case .car, .elephant, .longneck, .whale:
            load(c, prop)
        case .calendar:
            calendar(c, left: prop.bend, tick: prop.flap)
        case .earth:
            earth(c, turned: prop.bend, dawn: prop.flap)
        case .storm, .flash, .ray, .shade:
            thunder(c, prop)
        case .town:
            town(c, lit: prop.turn)
        case .roof:
            c.fill(Path(CGRect(x: -760, y: 0, width: 1520, height: 46)), with: .linearGradient(
                Gradient(stops: [.init(color: BoarColor.ridge, location: 0), .init(color: BoarColor.ridge, location: 0.45), .init(color: BoarColor.ridge.opacity(0), location: 1)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: 46)))
            c.fill(Path(CGRect(x: -760, y: -2, width: 1520, height: 5)), with: .color(BoarColor.iron))
        case .bloom:
            bloom(c, color: Int(prop.turn), age: prop.turn.truncatingRemainder(dividingBy: 1))
        case .fade:
            c.blendMode = .destinationOut
            c.fill(Path(CGRect(x: -900, y: 0, width: 1800, height: 400)), with: .linearGradient(
                Gradient(colors: [.black.opacity(0), .black]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 60)))
        case .streak:
            c.fill(Path(roundedRect: CGRect(x: -90, y: -2, width: 180, height: 4), cornerRadius: 2), with: .linearGradient(
                Gradient(colors: [BoarColor.cream, BoarColor.cream.opacity(0)]), startPoint: CGPoint(x: -90, y: 0), endPoint: CGPoint(x: 90, y: 0)))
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

    private func blaze(_ c: GraphicsContext, turn: Double) {
        let t = turn / 360
        c.fill(Path(ellipseIn: CGRect(x: -150, y: -250, width: 300, height: 300)), with: .radialGradient(
            Gradient(colors: [BoarColor.ember.opacity(0.6), BoarColor.flame.opacity(0)]), center: CGPoint(x: 0, y: -100), startRadius: 20, endRadius: 150))
        for (color, large, lift) in [(BoarColor.flame, 1.0, 6.0), (BoarColor.ember, 0.72, 4), (BoarColor.glow, 0.44, 2)] {
            for (i, x, length, width) in [(0, -30.0, 92.0, 50.0), (1, 30, 104, 50), (2, -10, 138, 62), (3, 12, 158, 64)] {
                let beat = sin(t * (11 + Double(i) * 2.3) + Double(i) * 1.9)
                c.fill(
                    .tongue(at: CGPoint(x: x * large, y: lift), length: length * large * (1 + 0.11 * beat), width: width * large, lean: x * 0.3 + 6 * sin(t * 7 + Double(i)), bend: 12 * beat),
                    with: .color(color))
            }
        }
    }

    /// `at` is the middle of its flat top. It is gone at the height `ends`, however far away the top is.
    private func peak(_ c: GraphicsContext, ends: Double) {
        func shape(_ points: [(Double, Double)]) -> Path {
            var p = Path()
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            p.closeSubpath()
            return p
        }
        // Down to the left it goes as steep as he runs: 28 degrees.
        let steep = tan(28.0 * .pi / 180), left = -177.5, long = 2100.0, deep = long * steep
        c.drawLayer { c in
            let whole = shape([(left, 2), (left + 60, -3), (0, 1), (120, -2), (178, 3), (250, 46), (330, 80), (460, 190), (900, deep + 300), (left - long, deep + 300), (left - long, deep)])
            c.fill(whole, with: .color(BoarColor.ridge))
            var inside = c
            inside.clip(to: whole)
            // Dark sides of the rock, all the way down.
            for i in 0..<14 {
                let d = 60 + Double(i) * 150, x = left - d, y = d * steep, k = 0.8 + 0.5 * chance(i)
                inside.fill(shape([(x + 70, y + 20), (x + 150 * k, y + 130 * k), (x + 40, y + 260 * k), (x - 50 * k, y + 150)]), with: .color(BoarColor.ridgeFar))
            }
            inside.fill(shape([(20, 26), (110, 60), (90, 160), (-30, 170), (-60, 70)]), with: .color(BoarColor.ridgeFar))
            // Snow, thick where he runs, with teeth below.
            var snow: [(Double, Double)] = [(left - long, deep - 6), (left - 6, -4), (left + 60, -9), (0, -5), (120, -8), (180, -1), (252, 42), (262, 62), (214, 44), (196, 62), (150, 26), (112, 44), (70, 22), (30, 48), (-20, 22), (-66, 40), (-110, 20), (left + 12, 44)]
            for i in 0..<44 {
                let d = 14 + Double(i) * 48
                snow.append((left - d, d * steep + (i % 2 == 0 ? 20 : 46 + 22 * chance(i + 9))))
            }
            inside.fill(shape(snow), with: .color(BoarColor.frost))
            // Lost in the dark below.
            c.blendMode = .destinationOut
            c.fill(Path(CGRect(x: -2600, y: ends - 62, width: 4000, height: 2600)), with: .linearGradient(
                Gradient(colors: [.black.opacity(0), .black]), startPoint: CGPoint(x: 0, y: ends - 62), endPoint: CGPoint(x: 0, y: ends)))
        }
    }

    /// `at` is the middle of its foot.
    private func town(_ c: GraphicsContext, lit: Double) {
        var far = Path(), near = Path(), dark = Path(), light = Path()
        for i in 0..<18 {
            let x = -720 + Double(i) * 84
            let high = 120 + 90 * chance(i + 3)
            far.addRect(CGRect(x: x, y: -high, width: 66, height: high + 8))
        }
        var x = -740.0, i = 0
        while x < 740 {
            let wide = 62 + 46 * chance(i + 40), high = 62 + 78 * chance(i + 60)
            near.addRect(CGRect(x: x, y: -high, width: wide, height: high + 20))
            switch i % 4 {
            case 0: // A gable.
                near.addLines([CGPoint(x: x - 5, y: -high), CGPoint(x: x + wide / 2, y: -high - 34), CGPoint(x: x + wide + 5, y: -high)])
                near.closeSubpath()
            case 1: // A chimney.
                near.addRect(CGRect(x: x + wide * 0.65, y: -high - 20, width: 12, height: 24))
            case 2: // A slope.
                near.addLines([CGPoint(x: x, y: -high), CGPoint(x: x, y: -high - 26), CGPoint(x: x + wide, y: -high)])
                near.closeSubpath()
            default: break
            }
            let columns = Int((wide - 12) / 24), gap = (wide - Double(columns) * 13) / Double(columns + 1)
            for column in 0..<columns {
                for (row, y) in stride(from: -high + 13, to: -14, by: 27).enumerated() {
                    let window = CGRect(x: x + gap + Double(column) * (13 + gap), y: y, width: 13, height: 16), dice = chance(i * 31 + column * 7 + row * 3)
                    // Left of him, right of him, and the late ones, each in its turn. Two in ten sleep on.
                    let turn = dice > 0.62 ? 2 : window.midX < 0 ? 0.0 : 1, when = turn + 0.08 + 0.84 * chance(i * 17 + column * 5 + row * 11)
                    if dice > 0.17, lit > when { light.addRect(window) } else { dark.addRect(window) }
                }
            }
            x += wide + 3
            i += 1
        }
        c.fill(far, with: .color(BoarColor.ridgeFar.opacity(0.55)))
        c.fill(near, with: .color(BoarColor.ridgeFar))
        c.fill(dark, with: .color(BoarColor.shadow.opacity(0.35)))
        c.fill(light, with: .color(BoarColor.glow))
    }

    private func bloom(_ c: GraphicsContext, color: Int, age: Double) {
        let far = 118 * (1 - pow(1 - age, 3)), gone = 1 - max(0, (age - 0.45) / 0.55), sinks = 34 * age * age
        let (outer, inner) = [(BoarColor.ember, BoarColor.glow), (BoarColor.ice, BoarColor.tusk), (BoarColor.glow, BoarColor.flame), (BoarColor.blush, BoarColor.cream)][color % 4]
        c.fill(Path(ellipseIn: CGRect(x: -120, y: -120, width: 240, height: 240)), with: .radialGradient(
            Gradient(colors: [outer.opacity(0.32 * (1 - age)), outer.opacity(0)]), center: .zero, startRadius: 4, endRadius: 120))
        for (count, reach, color, turn) in [(20, 1.0, outer, 0.0), (12, 0.62, inner, 0.13)] {
            var rays = Path(), tips = Path()
            for i in 0..<count {
                let a = Double(i) / Double(count) * 2 * .pi + turn, long = far * reach * (0.88 + 0.12 * chance(i + count))
                func place(_ r: Double) -> CGPoint { CGPoint(x: r * cos(a), y: r * sin(a) + sinks * (r / 118) * (r / 118)) }
                rays.move(to: place(long * (0.35 + 0.55 * age)))
                rays.addLine(to: place(long))
                let tip = place(long), r = 3.4 * (1 - 0.6 * age)
                tips.addEllipse(in: CGRect(x: tip.x - r, y: tip.y - r, width: 2 * r, height: 2 * r))
            }
            c.stroke(rays, with: .color(color.opacity(0.85 * gone)), style: StrokeStyle(lineWidth: 3.2 * (1 - 0.7 * age), lineCap: .round))
            c.fill(tips, with: .color(color.opacity(gone)))
        }
    }

    private func rails(_ c: GraphicsContext) {
        let high = 1660.0
        c.fill(Path(roundedRect: CGRect(x: -196, y: -5, width: 392, height: 15), cornerRadius: 5), with: .color(BoarColor.ridge))
        c.fill(Path(roundedRect: CGRect(x: -196, y: -5, width: 392, height: 4), cornerRadius: 2), with: .color(BoarColor.iron.opacity(0.7)))
        for side in [-1.0, 1] {
            c.fill(Path(CGRect(x: 158 * side - 5, y: -high, width: 10, height: high)), with: .color(BoarColor.ridge))
            var steps = Path()
            for y in stride(from: 40.0, to: high, by: 40) {
                let long = y.truncatingRemainder(dividingBy: 200) == 0 ? 20.0 : 10
                steps.addRect(CGRect(x: side > 0 ? 163 : -163 - long, y: -y - 2, width: long, height: 4))
            }
            c.fill(steps, with: .color(BoarColor.ridge))
        }
    }

    private func hills(_ c: GraphicsContext, gone: Double) {
        for (far, high, beat, color) in [(0.6, 74.0, 0.011, BoarColor.ridgeFar.opacity(0.7)), (1.0, 42.0, 0.017, BoarColor.ridgeFar)] {
            var p = Path()
            p.move(to: CGPoint(x: -700, y: 20))
            for x in stride(from: -700.0, through: 700, by: 20) {
                let at = x + gone * far
                p.addLine(to: CGPoint(x: x, y: -high * (0.62 + 0.38 * sin(at * beat)) - 0.3 * high * sin(at * beat * 2.3 + 1)))
            }
            p.addLine(to: CGPoint(x: 700, y: 20))
            p.closeSubpath()
            c.fill(p, with: .color(color))
        }
    }

    /// `at` is under his hooves. Below, it is lost in the dark.
    private func road(_ c: GraphicsContext, gone: Double) {
        let top = -16.0, low = 46.0, dash = 150.0
        c.fill(Path(CGRect(x: -700, y: top, width: 1400, height: low - top)), with: .linearGradient(
            Gradient(stops: [.init(color: BoarColor.ridge, location: 0), .init(color: BoarColor.ridge, location: 0.5), .init(color: BoarColor.ridge.opacity(0), location: 1)]),
            startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: low)))
        c.fill(Path(CGRect(x: -700, y: top, width: 1400, height: 3)), with: .color(BoarColor.dust.opacity(0.7)))
        var lines = Path()
        let first = -gone.truncatingRemainder(dividingBy: dash)
        for x in stride(from: first - 750, through: 700, by: dash) {
            lines.addLines([CGPoint(x: x + 5, y: 16), CGPoint(x: x + 85, y: 16), CGPoint(x: x + 80, y: 23), CGPoint(x: x, y: 23)])
            lines.closeSubpath()
        }
        c.fill(lines, with: .color(BoarColor.cream.opacity(0.75)))
    }

    private func milestone(_ c: GraphicsContext, isGold: Bool) {
        let body = Path(roundedRect: CGRect(x: -26, y: -84, width: 52, height: 86), cornerRadii: RectangleCornerRadii(topLeading: 25, bottomLeading: 3, bottomTrailing: 3, topTrailing: 25))
        if isGold {
            c.fill(Path(ellipseIn: CGRect(x: -90, y: -132, width: 180, height: 180)), with: .radialGradient(
                Gradient(colors: [BoarColor.glow.opacity(0.5), BoarColor.glow.opacity(0)]), center: CGPoint(x: 0, y: -42), startRadius: 20, endRadius: 90))
        }
        c.fill(body, with: .color(isGold ? BoarColor.ember : BoarColor.rock))
        var inside = c
        inside.clip(to: body)
        inside.fill(Path(CGRect(x: -26, y: -84, width: 34, height: 90)), with: .color(isGold ? BoarColor.glow : BoarColor.rockLight))
        inside.fill(Path(CGRect(x: -26, y: -84, width: 52, height: 30)), with: .color(isGold ? BoarColor.flame : BoarColor.rockDark))
        if isGold {
            var star = inside
            star.translateBy(x: -2, y: -28)
            star.fill(.star(points: 5, outer: 14, inner: 6), with: .color(BoarColor.tusk))
        }
    }

    private func chance(_ i: Int) -> Double { let x = sin(Double(i) * 78.233) * 43758.5453; return x - x.rounded(.down) }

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
