// The pictures of the widget are not under the GPL: see ARTWORK.md.
import SwiftUI

typealias G = GraphicsContext

func rgb(_ v: Int, _ a: Double = 1) -> Color {
    Color(.sRGB, red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, opacity: a)
}

func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }

/// The same every time, so that a picture drawn again is the same picture.
struct Dice {
    var state: UInt64
    init(_ seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 | 1 }
    mutating func roll() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000
    }
    mutating func between(_ a: Double, _ b: Double) -> Double { a + (b - a) * roll() }
}

/// Where the light of a scene comes from. It falls on everything in it.
struct Light {
    /// Towards the light.
    var dx = -0.6, dy = -0.8
    var rim = rgb(0xFFF3D0), bright = 0.9, edge = 3.0
    var shade = rgb(0x6A1E10), dark = 0.6, depth = 11.0
    /// The colour of the air, over everything he is.
    var air = Color.clear
}

extension G {
    static let all = Path(CGRect(x: -3000, y: -3000, width: 6000, height: 6000))

    /// A flat shape gets a body: shade on the side away from the light, and an edge of light on the other.
    func solid(_ light: Light, _ size: Double = 1, _ draw: @escaping (G) -> Void) {
        drawLayer { l in
            draw(l)
            func side(_ color: Color, _ by: Double, _ soft: Double) {
                var on = l
                on.blendMode = .sourceAtop
                on.drawLayer { e in
                    e.fill(Self.all, with: .color(color))
                    var cut = e
                    cut.blendMode = .destinationOut
                    cut.addFilter(.blur(radius: soft))
                    cut.drawLayer { s in
                        s.translateBy(x: light.dx * by, y: light.dy * by)
                        draw(s)
                    }
                }
            }
            side(light.shade.opacity(light.dark), light.depth * size, light.depth * 0.65 * size)
            side(light.rim.opacity(light.bright), -light.edge * size, light.edge * 0.4 * size)
            var air = l
            air.blendMode = .sourceAtop
            air.fill(Self.all, with: .color(light.air))
        }
    }

    func soft(_ radius: Double, _ mode: G.BlendMode = .normal, _ draw: @escaping (G) -> Void) {
        var c = self
        c.blendMode = mode
        c.addFilter(.blur(radius: radius))
        c.drawLayer { draw($0) }
    }

    func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)), with: .color(color))
    }

    func glow(_ x: Double, _ y: Double, _ r: Double, _ color: Color, _ strength: Double = 1, mode: G.BlendMode = .screen) {
        var c = self
        c.blendMode = mode
        c.fill(
            Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
            with: .radialGradient(
                Gradient(colors: [color.opacity(strength), color.opacity(strength * 0.45), color.opacity(strength * 0.12), color.opacity(0)]),
                center: at(x, y), startRadius: 0, endRadius: r))
    }

    func sky(_ size: CGSize, _ stops: [(Double, Int)], from: CGPoint? = nil, to: CGPoint? = nil) {
        fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(stops: stops.map { .init(color: rgb($0.1), location: $0.0) }), startPoint: from ?? .zero,
                endPoint: to ?? at(0, size.height)))
    }

    /// Filled from top to bottom of its own box.
    func fade(_ path: Path, _ colors: [Color]) {
        let box = path.boundingRect
        fill(path, with: .linearGradient(Gradient(colors: colors), startPoint: at(box.midX, box.minY), endPoint: at(box.midX, box.maxY)))
    }

    func line(_ path: Path, _ width: Double, _ color: Color) {
        stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    func moved(_ x: Double, _ y: Double, turn: Double = 0, scale: Double = 1, flip: Bool = false) -> G {
        var c = self
        c.translateBy(x: x, y: y)
        c.rotate(by: .degrees(turn))
        c.scaleBy(x: flip ? -scale : scale, y: scale)
        return c
    }
}

extension Path {
    /// Through all the points, without a corner.
    static func smooth(_ p: [(Double, Double)], closed: Bool = true) -> Path {
        let n = p.count
        func q(_ i: Int) -> CGPoint {
            let k = closed ? (i % n + n) % n : min(max(i, 0), n - 1)
            return at(p[k].0, p[k].1)
        }
        var path = Path()
        path.move(to: q(0))
        for i in 0..<(closed ? n : n - 1) {
            let a = q(i - 1), b = q(i), c = q(i + 1), d = q(i + 2)
            path.addCurve(
                to: c, control1: at(b.x + (c.x - a.x) / 6, b.y + (c.y - a.y) / 6), control2: at(c.x - (d.x - b.x) / 6, c.y - (d.y - b.y) / 6))
        }
        if closed { path.closeSubpath() }
        return path
    }

    /// Land: a smooth line, and everything below it.
    static func land(_ p: [(Double, Double)], down: Double) -> Path {
        var path = smooth(p, closed: false)
        path.addLine(to: at(p.last!.0, down))
        path.addLine(to: at(p[0].0, down))
        path.closeSubpath()
        return path
    }

    /// A tongue of flame, an ear, a tusk: wide at the root, pointed at the tip. `lean` 0 is straight up.
    static func tongue(_ x: Double, _ y: Double, _ length: Double, _ width: Double, _ lean: Double, _ bend: Double) -> Path {
        let w = width / 2
        var p = Path()
        p.move(to: at(-w, 0))
        p.addCurve(to: at(bend, -length), control1: at(-w * 1.25, -length * 0.45), control2: at(bend - w * 0.25, -length * 0.7))
        p.addCurve(to: at(w, 0), control1: at(bend + w * 0.5, -length * 0.7), control2: at(w * 1.25, -length * 0.45))
        p.addQuadCurve(to: at(-w, 0), control: at(0, w * 0.8))
        p.closeSubpath()
        return p.applying(CGAffineTransform(translationX: x, y: y).rotated(by: lean * .pi / 180))
    }

    /// A lock of hair, pointed at both ends.
    static func lock(_ x: Double, _ y: Double, _ length: Double, _ width: Double, _ lean: Double) -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: at(0, -length), control: at(-width * 1.3, -length * 0.5))
        p.addQuadCurve(to: .zero, control: at(width * 0.7, -length * 0.45))
        p.closeSubpath()
        return p.applying(CGAffineTransform(translationX: x, y: y).rotated(by: lean * .pi / 180))
    }

    static func star(_ x: Double, _ y: Double, _ outer: Double, _ inner: Double, points: Int = 4, turn: Double = 0) -> Path {
        var p = Path()
        p.addLines((0..<points * 2).map { i in
            let r = i % 2 == 0 ? outer : inner, a = Double(i) * .pi / Double(points) - .pi / 2 + turn
            return at(x + r * cos(a), y + r * sin(a))
        })
        p.closeSubpath()
        return p
    }
}
