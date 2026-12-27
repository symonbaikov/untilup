import CoreGraphics
import CoreText
import Foundation

/// Our own drawings, on a field from -1 to 1 with y up. No symbol of the system is used: brand.md.
enum Shape {
    typealias P = CGPoint

    static func p(_ x: Double, _ y: Double) -> P { P(x: x, y: y) }

    static func polygon(_ points: [P], corner: Double = 0) -> CGPath {
        let path = CGMutablePath()
        guard corner > 0 else {
            path.addLines(between: points)
            path.closeSubpath()
            return path
        }
        let n = points.count
        path.move(to: p((points[0].x + points[n - 1].x) / 2, (points[0].y + points[n - 1].y) / 2))
        for i in 0..<n { path.addArc(tangent1End: points[i], tangent2End: points[(i + 1) % n], radius: corner) }
        path.closeSubpath()
        return path
    }

    /// The first corner on top, unless turned.
    static func regular(_ sides: Int, radius: Double, corner: Double, turned: Double = 0) -> CGPath {
        polygon((0..<sides).map { around(Double($0) / Double(sides) + turned, radius) }, corner: corner)
    }

    /// A point at a part of the whole turn, clockwise from the top.
    static func around(_ part: Double, _ radius: Double) -> P {
        p(sin(part * 2 * .pi) * radius, cos(part * 2 * .pi) * radius)
    }

    /// An edge that waves `count` times around.
    static func wavy(_ count: Int, radius: Double, depth: Double) -> CGPath {
        polygon((0..<720).map { i in
            let part = Double(i) / 720
            return around(part, radius - depth + depth * cos(part * 2 * .pi * Double(count)))
        })
    }

    static func star(_ points: Int, _ outer: Double, _ inner: Double, corner: Double = 0, y: Double = 0) -> CGPath {
        moved(polygon((0..<points * 2).map { around(Double($0) / Double(points * 2), $0 % 2 == 0 ? outer : inner) }, corner: corner), 0, y)
    }

    static func circle(_ x: Double, _ y: Double, _ r: Double) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r), transform: nil)
    }

    static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, corner: Double = 0) -> CGPath {
        CGPath(roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), cornerWidth: corner, cornerHeight: corner, transform: nil)
    }

    static func line(_ points: [P], width: Double, round: Bool = true) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        return path.copy(strokingWithWidth: width, lineCap: round ? .round : .butt, lineJoin: round ? .round : .miter, miterLimit: 8)
    }

    static func moved(_ path: CGPath, _ x: Double, _ y: Double, scale: Double = 1, turn: Double = 0) -> CGPath {
        var t = CGAffineTransform(translationX: x, y: y).rotated(by: turn).scaledBy(x: scale, y: scale)
        return path.copy(using: &t)!
    }

    static func union(_ paths: [CGPath]) -> CGPath { paths.dropFirst().reduce(paths[0]) { $0.union($1) } }

    /// In the app's own typeface, in the middle of `x` and `y`, never wider than `width`.
    static func text(_ string: String, height: Double, width: Double = 1.3, x: Double = 0, y: Double = 0, weight: Double = 800) -> CGPath {
        let axis = 0x7767_6874 as CFNumber  // wght
        let font = CTFontCreateWithFontDescriptor(
            CTFontDescriptorCreateWithAttributes([
                kCTFontFamilyNameAttribute: "Manrope", kCTFontVariationAttribute: [axis: weight],
            ] as CFDictionary), 100, nil)
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: string, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count), places = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetPositions(run, CFRange(), &places)
            // A letter the typeface lacks is set in another one.
            let used = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
            for (glyph, place) in zip(glyphs, places) {
                guard let shape = CTFontCreatePathForGlyph(used, glyph, nil) else { continue }
                path.addPath(shape, transform: CGAffineTransform(translationX: place.x, y: place.y))
            }
        }
        guard !path.isEmpty else { return path }
        // The letters of a variable font overlap; as one shape they have one ridge.
        let whole = path.normalized(using: .winding), box = whole.boundingBoxOfPath
        let cap = Double(CTFontGetCapHeight(font))
        let scale = min(height / cap, width / box.width)
        var t = CGAffineTransform(translationX: x, y: y).scaledBy(x: scale, y: scale)
            .translatedBy(x: -box.midX, y: -cap / 2)
        return whole.copy(using: &t)!
    }

    /// The mark of the app: tools/icon/gen_icon.swift.
    static func bolt(_ x: Double, _ y: Double, height: Double) -> CGPath {
        let half = [p(0.1658, 0.4287), p(-0.2605, -0.0711), p(-0.0308, -0.0711)]
        return moved(polygon(half + half.map { p(-$0.x, -$0.y) }), x, y, scale: height / 0.8574)
    }

    static func chevron(_ x: Double, _ y: Double, width: Double, turn: Double = 0, stroke: Double = 0.09) -> CGPath {
        moved(line([p(-width / 2, -width / 4), p(0, width / 4), p(width / 2, -width / 4)], width: stroke, round: false), x, y, turn: turn)
    }

    static var tower: [Layer] {
        // Wide feet, and thinner the higher it goes.
        func half(_ t: Double) -> Double { 0.018 + 0.42 * pow(1 - t, 2.6) }
        let low = -0.66, tall = 1.32
        let steps = (0...40).map { Double($0) / 40 }
        let outer = polygon(steps.map { p(-half($0), low + tall * $0) } + steps.reversed().map { p(half($0), low + tall * $0) })
        let gate = CGMutablePath()
        gate.move(to: p(-0.27, low - 0.01))
        gate.addCurve(to: p(0.27, low - 0.01), control1: p(-0.2, low + 0.27), control2: p(0.2, low + 0.27))
        gate.closeSubpath()
        let window = polygon([p(-0.1, low + 0.345), p(-0.045, low + 0.53), p(0.045, low + 0.53), p(0.1, low + 0.345)])
        let body = outer.subtracting(gate).subtracting(window)
        return [
            Layer(path: body, rise: 0.1, edge: .ridge(0.07)),
            Layer(path: box(0, low + 0.29, 0.5, 0.06), rise: 0.12, edge: .round(0.015)),
            Layer(path: box(0, low + 0.57, 0.25, 0.05), rise: 0.12, edge: .round(0.015)),
            Layer(path: box(0, low + 1.13, 0.1, 0.035), rise: 0.11, edge: .round(0.012)),
            Layer(path: box(0, low, 1.15, 0.035), rise: 0.06, edge: .round(0.015)),
        ]
    }

    static var skyscraper: [Layer] {
        let low = -0.66
        // Each wing ends at another height, as the steps of the real one do.
        let wings: [(Double, Double, Double)] = [
            (-0.3, 0.09, 0.3), (0.3, 0.09, 0.38), (-0.21, 0.1, 0.52), (0.21, 0.1, 0.62), (-0.115, 0.1, 0.78), (0.115, 0.1, 0.9), (0, 0.14, 1.06),
        ]
        return wings.enumerated().map { i, w in
            Layer(path: box(w.0, low + w.2 / 2, w.1, w.2, corner: 0.02), rise: 0.07 + 0.008 * Float(i), edge: .ridge(Float(w.1) / 2))
        } + [
            Layer(path: polygon([p(-0.035, low + 1.0), p(-0.008, 0.72), p(0.008, 0.72), p(0.035, low + 1.0)]), rise: 0.1, edge: .ridge(0.03)),
            Layer(path: box(0, low, 1.15, 0.035), rise: 0.06, edge: .round(0.015)),
        ]
    }

    static func mountains(_ ground: [P], snow: [P]) -> [Layer] {
        [
            Layer(path: polygon(ground), rise: 0.1, edge: .ridge(0.3)),
            Layer(path: polygon(snow), rise: 0.13, edge: .ridge(0.13)),
        ]
    }

    static let montBlanc = mountains(
        [p(-0.68, -0.5), p(-0.42, -0.06), p(-0.3, -0.16), p(-0.02, 0.3), p(0.1, 0.36), p(0.24, 0.24), p(0.4, -0.02), p(0.48, 0.02), p(0.68, -0.5)],
        snow: [p(-0.17, 0.05), p(-0.02, 0.3), p(0.1, 0.36), p(0.24, 0.24), p(0.35, 0.06), p(0.22, 0.12), p(0.12, -0.02), p(0.02, 0.12), p(-0.08, -0.02)])

    static let everest = mountains(
        [p(-0.68, -0.55), p(-0.46, -0.1), p(-0.36, -0.2), p(0, 0.45), p(0.24, 0.06), p(0.36, 0.16), p(0.68, -0.55)],
        snow: [p(-0.2, 0.09), p(0, 0.45), p(0.18, 0.155), p(0.1, 0.14), p(0.03, -0.02), p(-0.06, 0.12), p(-0.13, 0)])
        + [
            Layer(path: box(0, 0.54, 0.032, 0.26), rise: 0.1, edge: .round(0.012)),
            Layer(path: polygon([p(0, 0.67), p(0.26, 0.58), p(0, 0.48)]), rise: 0.1, edge: .ridge(0.05)),
        ]

    /// A bar that did not hold.
    static var through: [Layer] {
        let half = polygon([p(-0.8, -0.075), p(-0.2, -0.075), p(-0.26, -0.01), p(-0.19, 0.075), p(-0.8, 0.075)], corner: 0.02)
        let mirror = half.copy(using: [CGAffineTransform(scaleX: -1, y: 1)])!
        let arrow = polygon([p(0, 0.72), p(0.36, 0.26), p(0.15, 0.26), p(0.15, -0.6), p(-0.15, -0.6), p(-0.15, 0.26), p(-0.36, 0.26)], corner: 0.03)
        return [
            Layer(path: moved(half, 0, -0.1, turn: -0.3), rise: 0.07, edge: .round(0.04)),
            Layer(path: moved(mirror, 0, -0.1, turn: 0.3), rise: 0.07, edge: .round(0.04)),
            Layer(path: arrow, rise: 0.14, edge: .ridge(0.12)),
        ]
    }

    /// Three rings that hold each other, and the bolt in all of them.
    static var three: [Layer] {
        (0..<3).map { i in
            let at = around(Double(i) / 3, 0.27)
            return Layer(path: circle(at.x, at.y, 0.42).subtracting(circle(at.x, at.y, 0.33)), rise: 0.08, edge: .round(0.04))
        }
    }

    /// The Earth in its lines, and what carries it.
    static var globe: [Layer] {
        let y = 0.12, r = 0.5
        func ring(_ wide: Double) -> CGPath {
            let line = CGMutablePath()
            line.addEllipse(in: CGRect(x: -wide, y: y - r, width: 2 * wide, height: 2 * r))
            return line.copy(strokingWithWidth: 0.055, lineCap: .round, lineJoin: .round, miterLimit: 4)
        }
        let ball = circle(0, y, r)
        let lines = [ring(r - 0.02), ring(0.2), line([p(0, y - r), p(0, y + r)], width: 0.055), line([p(-r, y), p(r, y)], width: 0.055)]
            + [-0.26, 0.26].map { line([p(-0.42, y + $0), p(0.42, y + $0)], width: 0.055) }
        // Two arms from below.
        let arms = CGMutablePath()
        arms.addArc(center: p(0, y), radius: 0.66, startAngle: -.pi * 0.86, endAngle: -.pi * 0.14, clockwise: false)
        return [
            Layer(path: ball, rise: 0.05, edge: .round(0.1)),
            Layer(path: union(lines), rise: 0.12, edge: .round(0.026)),
            Layer(path: arms.copy(strokingWithWidth: 0.11, lineCap: .round, lineJoin: .round, miterLimit: 4), rise: 0.1, edge: .ridge(0.055)),
        ]
    }

    static var sun: [Layer] {
        (0..<12).map { i in
            let part = Double(i) / 12, far = i % 2 == 0 ? 0.8 : 0.68
            return Layer(path: polygon([around(part - 0.022, 0.47), around(part, far), around(part + 0.022, 0.47)]), rise: 0.09, edge: .ridge(0.05))
        } + [Layer(path: circle(0, 0, 0.4), rise: 0.12, edge: .round(0.09))]
    }

    /// Two soles, one step apart.
    static func steps(_ y: Double) -> [CGPath] {
        func sole(_ x: Double, _ y: Double, _ turn: Double) -> [CGPath] {
            let ball = CGMutablePath()
            ball.addEllipse(in: CGRect(x: -0.095, y: -0.02, width: 0.19, height: 0.3))
            let heel = box(0, -0.12, 0.13, 0.13, corner: 0.055)
            return [moved(ball, x, y, turn: turn), moved(heel, x, y, turn: turn)]
        }
        return sole(-0.17, y - 0.06, 0.16) + sole(0.17, y + 0.06, -0.16)
    }

    /// Through all points, without a corner.
    static func soft(_ points: [P]) -> CGPath {
        let path = CGMutablePath(), n = points.count
        path.move(to: points[0])
        for i in 0..<n {
            let a = points[(i + n - 1) % n], b = points[i], c = points[(i + 1) % n], d = points[(i + 2) % n]
            path.addCurve(
                to: c, control1: p(b.x + (c.x - a.x) / 6, b.y + (c.y - a.y) / 6), control2: p(c.x - (d.x - b.x) / 6, c.y - (d.y - b.y) / 6))
        }
        path.closeSubpath()
        return path
    }

    /// All of it, away from the rim.
    private static func smaller(_ layers: [Layer], _ scale: Double, _ x: Double, _ y: Double) -> [Layer] {
        layers.map { Layer(path: moved($0.path, x, y, scale: scale), rise: $0.rise, edge: $0.edge) }
    }

    /// What they stand on.
    private static func scale(_ y: Double) -> Layer { Layer(path: box(0, y, 1.3, 0.04, corner: 0.02), rise: 0.06, edge: .round(0.015)) }

    static var car: [Layer] {
        let low = -0.42
        let body = polygon([p(-0.68, low + 0.1), p(-0.66, 0.0), p(-0.44, 0.06), p(-0.26, 0.36), p(0.2, 0.36), p(0.4, 0.05), p(0.66, -0.02), p(0.7, low + 0.1)], corner: 0.06)
        let back = polygon([p(-0.32, 0.07), p(-0.2, 0.28), p(-0.03, 0.28), p(-0.03, 0.07)], corner: 0.025)
        let front = polygon([p(0.04, 0.07), p(0.04, 0.28), p(0.16, 0.28), p(0.29, 0.07)], corner: 0.025)
        let arches = circle(-0.38, low + 0.09, 0.2).union(circle(0.38, low + 0.09, 0.2))
        return [Layer(path: body.subtracting(back).subtracting(front).subtracting(arches), rise: 0.12, edge: .ridge(0.12))]
            + [-0.38, 0.38].flatMap { x in
                [
                    Layer(path: circle(x, low + 0.09, 0.155).subtracting(circle(x, low + 0.09, 0.075)), rise: 0.12, edge: .round(0.04)),
                    Layer(path: circle(x, low + 0.09, 0.04), rise: 0.1, edge: .round(0.03)),
                ]
            } + [scale(low - 0.1)]
    }

    static var elephant: [Layer] {
        let low = -0.5
        let legs = union([box(-0.44, low + 0.2, 0.2, 0.44, corner: 0.05), box(-0.14, low + 0.2, 0.19, 0.44, corner: 0.05), box(0.14, low + 0.2, 0.2, 0.44, corner: 0.05)])
        let body = soft([p(-0.62, 0.0), p(-0.48, 0.28), p(-0.12, 0.36), p(0.2, 0.3), p(0.3, 0.0), p(0.16, -0.2), p(-0.2, -0.2), p(-0.52, -0.2)])
        let head = soft([p(0.12, 0.36), p(0.32, 0.5), p(0.54, 0.4), p(0.6, 0.16), p(0.46, 0.02), p(0.2, 0.02)])
        // The trunk goes up: he greets.
        let trunk = CGMutablePath()
        trunk.move(to: p(0.5, 0.2))
        trunk.addCurve(to: p(0.74, 0.78), control1: p(0.84, -0.06), control2: p(0.92, 0.4))
        let tail = line([p(-0.6, 0.06), p(-0.7, -0.1), p(-0.69, -0.2)], width: 0.045)
        // Smaller, so that the trunk is not under the rim.
        func small(_ path: CGPath) -> CGPath { moved(path, -0.09, -0.08, scale: 0.84) }
        return [
            Layer(path: small(legs.union(body).union(tail).union(trunk.copy(strokingWithWidth: 0.13, lineCap: .round, lineJoin: .round, miterLimit: 4)).union(head)), rise: 0.11, edge: .ridge(0.16)),
            Layer(path: small(soft([p(0.24, 0.42), p(0.08, 0.44), p(-0.08, 0.28), p(-0.06, 0.02), p(0.1, -0.08), p(0.24, 0.1)])), rise: 0.17, edge: .ridge(0.07)),
            Layer(path: small(circle(0.42, 0.28, 0.04)), rise: -0.05, edge: .round(0.02)),
            scale(-0.56),
        ]
    }

    static var brachiosaurus: [Layer] {
        let low = -0.56
        let legs = union([
            box(-0.3, low + 0.17, 0.14, 0.38, corner: 0.04), box(-0.12, low + 0.17, 0.12, 0.38, corner: 0.04),
            box(0.12, low + 0.2, 0.14, 0.44, corner: 0.04), box(0.29, low + 0.2, 0.12, 0.44, corner: 0.04),
        ])
        // From the end of the tail, over the back, to the nose, and below back again.
        let body = soft([
            p(-0.76, -0.36), p(-0.52, -0.1), p(-0.24, 0.06), p(0.08, 0.12), p(0.24, 0.3), p(0.32, 0.6), p(0.42, 0.73), p(0.6, 0.68), p(0.62, 0.6),
            p(0.48, 0.56), p(0.42, 0.3), p(0.38, 0.0), p(0.32, -0.2), p(0.0, -0.26), p(-0.3, -0.24), p(-0.52, -0.24),
        ])
        return smaller([
            Layer(path: legs.union(body), rise: 0.12, edge: .ridge(0.12)),
            Layer(path: circle(0.44, 0.665, 0.025), rise: -0.05, edge: .round(0.015)),
        ], 0.9, 0.02, -0.06) + [scale(low - 0.06)]
    }

    static var whale: [Layer] {
        let body = soft([
            p(-0.5, 0.02), p(-0.2, 0.18), p(0.2, 0.2), p(0.54, 0.06), p(0.68, -0.14), p(0.56, -0.34), p(0.2, -0.42), p(-0.2, -0.3), p(-0.48, -0.1),
        ])
        let fluke = soft([p(-0.44, 0.02), p(-0.56, 0.16), p(-0.54, 0.36), p(-0.66, 0.2), p(-0.8, 0.22), p(-0.7, 0.08), p(-0.58, -0.02), p(-0.46, -0.1)])
        func jet(_ side: Double) -> CGPath {
            let path = CGMutablePath()
            path.move(to: p(0.22, 0.27))
            path.addCurve(to: p(0.22 + 0.24 * side, 0.46), control1: p(0.22, 0.66), control2: p(0.22 + 0.22 * side, 0.7))
            return path.copy(strokingWithWidth: 0.07, lineCap: .round, lineJoin: .round, miterLimit: 4)
        }
        let grooves = (0..<4).map { i in
            let y = -0.2 - 0.055 * Double(i)
            return Layer(path: line([p(0.6 - 0.05 * Double(i), y), p(0.36, y - 0.02), p(0.1 + 0.05 * Double(i), y - 0.02)], width: 0.022), rise: -0.045, edge: .round(0.01))
        }
        return smaller([
            Layer(path: body.union(fluke), rise: 0.13, edge: .ridge(0.2)),
            Layer(path: jet(-1).union(jet(1)), rise: 0.09, edge: .round(0.03)),
            Layer(path: soft([p(0.12, -0.24), p(0.0, -0.32), p(-0.18, -0.52), p(-0.02, -0.48), p(0.2, -0.36)]), rise: 0.18, edge: .ridge(0.05)),
            Layer(path: circle(0.46, -0.1, 0.03), rise: -0.05, edge: .round(0.02)),
            // The sea.
            Layer(path: line((0...24).map { p(-0.72 + 0.06 * Double($0), -0.66 + 0.025 * sin(Double($0) * 1.05)) }, width: 0.045), rise: 0.06, edge: .round(0.02)),
        ] + grooves, 0.9, 0.02, -0.03)
    }

    static var bell: [Layer] {
        let body = CGMutablePath()
        body.move(to: p(-0.46, -0.3))
        body.addCurve(to: p(-0.3, 0.12), control1: p(-0.34, -0.2), control2: p(-0.31, -0.08))
        body.addCurve(to: p(0, 0.45), control1: p(-0.29, 0.32), control2: p(-0.17, 0.45))
        body.addCurve(to: p(0.3, 0.12), control1: p(0.17, 0.45), control2: p(0.29, 0.32))
        body.addCurve(to: p(0.46, -0.3), control1: p(0.31, -0.08), control2: p(0.34, -0.2))
        body.closeSubpath()
        func wave(_ r: Double, _ side: Double) -> CGPath {
            let path = CGMutablePath()
            path.addArc(center: p(0, 0.12), radius: r, startAngle: side > 0 ? -0.35 : .pi - 0.55, endAngle: side > 0 ? 0.55 : .pi + 0.35, clockwise: false)
            return path.copy(strokingWithWidth: 0.06, lineCap: .round, lineJoin: .round, miterLimit: 4)
        }
        return [
            Layer(path: circle(0, 0.5, 0.075), rise: 0.08, edge: .round(0.05)),
            Layer(path: circle(0, -0.42, 0.105), rise: 0.08, edge: .round(0.08)),
            Layer(path: body, rise: 0.12, edge: .ridge(0.28)),
            Layer(path: box(0, -0.31, 1.0, 0.09, corner: 0.045), rise: 0.12, edge: .round(0.03)),
            Layer(path: wave(0.52, 1), rise: 0.06, edge: .round(0.02)), Layer(path: wave(0.52, -1), rise: 0.06, edge: .round(0.02)),
        ]
    }

    /// Once around and back to the start.
    static var comeback: CGPath {
        let arc = CGMutablePath()
        arc.addArc(center: .zero, radius: 0.42, startAngle: 0.15 * .pi, endAngle: 0.72 * .pi, clockwise: true)
        let ring = arc.copy(strokingWithWidth: 0.17, lineCap: .butt, lineJoin: .round, miterLimit: 4)
        let a = 0.72 * Double.pi, end = p(cos(a) * 0.42, sin(a) * 0.42)
        let head = moved(polygon([p(-0.21, 0), p(0.21, 0), p(0, 0.32)]), end.x, end.y, turn: a - .pi)
        return ring.union(head)
    }

    static var bubble: CGPath {
        box(0, 0.08, 1.04, 0.74, corner: 0.2)
            .union(polygon([p(-0.32, -0.2), p(-0.36, -0.56), p(0.05, -0.25)]))
    }

    static func tick(_ x: Double, _ y: Double, _ size: Double, width: Double) -> CGPath {
        line([p(x - 0.5 * size, y), p(x - 0.14 * size, y - 0.34 * size), p(x + 0.5 * size, y + 0.36 * size)], width: width, round: false)
    }

    static let crown: [Layer] = [
        Layer(path: polygon([
            p(-0.42, -0.26), p(-0.54, 0.24), p(-0.25, 0.02), p(0, 0.42), p(0.25, 0.02), p(0.54, 0.24), p(0.42, -0.26),
        ]), rise: 0.12, edge: .ridge(0.14)),
        Layer(path: box(0, -0.39, 0.84, 0.12, corner: 0.03), rise: 0.11, edge: .round(0.03)),
        Layer(path: circle(-0.54, 0.3, 0.07), rise: 0.1, edge: .round(0.06)), Layer(path: circle(0, 0.49, 0.08), rise: 0.1, edge: .round(0.07)),
        Layer(path: circle(0.54, 0.3, 0.07), rise: 0.1, edge: .round(0.06)),
    ]
}
