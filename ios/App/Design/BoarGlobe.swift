// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// The Earth, as it is seen from far away: round, and turning.
extension GraphicsContext {
    private static let radius = 76.0
    /// Longitude and latitude, by hand and by eye. Enough to know it by.
    private static let lands: [[(Double, Double)]] = [
        // Africa
        [(-6, 35), (10, 37), (20, 32), (32, 31), (36, 22), (43, 11), (51, 11), (41, -2), (40, -15), (33, -26), (26, -34), (18, -34), (12, -17), (13, -5), (9, 4), (-5, 5), (-14, 10), (-17, 16), (-13, 27)],
        // Europe and Asia
        [(-9, 38), (-9, 43), (-1, 44), (4, 52), (10, 58), (6, 62), (16, 69), (28, 71), (45, 67), (70, 73), (100, 78), (130, 72), (160, 70), (178, 66), (163, 59), (157, 51), (142, 54), (130, 42), (121, 39), (122, 30), (110, 20), (106, 10), (100, 14), (92, 22), (80, 15), (77, 8), (72, 20), (62, 25), (56, 25), (58, 20), (44, 13), (35, 28), (36, 36), (27, 37), (22, 38), (15, 40), (12, 44), (3, 42), (-2, 37)],
        // North America
        [(-166, 62), (-155, 71), (-125, 70), (-95, 72), (-80, 68), (-93, 60), (-82, 54), (-78, 60), (-62, 58), (-56, 51), (-66, 44), (-75, 38), (-81, 30), (-84, 30), (-97, 27), (-95, 18), (-87, 21), (-83, 10), (-95, 15), (-106, 22), (-115, 31), (-124, 40), (-125, 49), (-140, 60), (-155, 58)],
        // South America
        [(-78, 8), (-70, 12), (-52, 5), (-35, -6), (-39, -17), (-48, -27), (-57, -37), (-66, -46), (-69, -54), (-75, -50), (-72, -30), (-71, -18), (-81, -5)],
        // Australia, Greenland, Madagascar, the south
        [(114, -23), (122, -17), (131, -12), (137, -15), (142, -11), (147, -20), (153, -28), (148, -38), (139, -36), (130, -32), (116, -35)],
        [(-45, 60), (-54, 68), (-60, 76), (-35, 83), (-20, 78), (-24, 70), (-38, 65)],
        [(44, -17), (50, -15), (47, -25), (44, -23)],
        stride(from: -180.0, to: 180, by: 20).map { ($0, -72 + 4 * sin($0 / 20)) },
    ]
    private static let clouds: [(Double, Double, Double)] = [(-150, 22, 34), (-60, -12, 40), (20, 48, 30), (75, -30, 44), (140, 12, 30), (-20, 12, 24), (170, -44, 36)]

    func earth(_ c: GraphicsContext, turned: Double, dawn: Double) {
        typealias B = BoarColor
        var c = c
        let r = Self.radius, whole = Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
        if dawn > 0.01 {
            // The sun comes up behind it.
            var sun = c
            sun.opacity *= dawn
            sun.fill(
                Path(ellipseIn: CGRect(x: -3 * r, y: -3 * r, width: 6 * r, height: 6 * r)),
                with: .radialGradient(Gradient(colors: [B.tusk, B.glow.opacity(0.75), B.ember.opacity(0.28), B.ember.opacity(0)]), center: CGPoint(x: r * 0.3, y: -r * 0.3), startRadius: r * 0.8, endRadius: r * 2.7))
        }
        // Air.
        c.fill(Path(ellipseIn: CGRect(x: -r * 1.16, y: -r * 1.16, width: 2.32 * r, height: 2.32 * r)), with: .radialGradient(Gradient(colors: [B.ice.opacity(0.75), B.ice.opacity(0)]), center: .zero, startRadius: r * 0.97, endRadius: r * 1.16))
        c.fill(whole, with: .radialGradient(Gradient(colors: [B.water, B.deep]), center: CGPoint(x: r * 0.35, y: -r * 0.4), startRadius: r * 0.2, endRadius: r * 1.7))
        c.clip(to: whole)
        // It does not stand upright.
        var tilted = c
        tilted.rotate(by: .degrees(20))
        for (i, land) in Self.lands.enumerated() {
            let isIce = i == 5 || i == 7
            guard let path = Self.seen(land, turned) else { continue }
            tilted.fill(path, with: .color(isIce ? B.frost : B.grass))
            if !isIce { tilted.stroke(path, with: .color(B.leafDark), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round)) }
        }
        for (lon, lat, wide) in Self.clouds {
            // A little quicker than the ground.
            let at = (lon + 360 * turned * 1.12) * .pi / 180, up = lat * .pi / 180, depth = cos(up) * cos(at)
            guard depth > 0.05 else { continue }
            let x = r * cos(up) * sin(at), y = -r * sin(up), half = wide / 2 * max(0.2, depth)
            tilted.fill(Path(roundedRect: CGRect(x: x - half, y: y - 4, width: 2 * half, height: 8), cornerRadius: 4), with: .color(B.tusk.opacity(0.85)))
            tilted.fill(Path(roundedRect: CGRect(x: x - half * 0.4, y: y - 10, width: 1.2 * half, height: 9), cornerRadius: 4), with: .color(B.tusk.opacity(0.85)))
        }
        // Night on its far side, and light where the sun is.
        c.fill(whole, with: .radialGradient(Gradient(stops: [.init(color: B.ink.opacity(0), location: 0.55), .init(color: B.ink.opacity(0.5), location: 1)]), center: CGPoint(x: r * 0.4, y: -r * 0.45), startRadius: 0, endRadius: r * 1.6))
        if dawn > 0.01 { c.stroke(whole, with: .linearGradient(Gradient(colors: [B.tusk.opacity(dawn), B.glow.opacity(0)]), startPoint: CGPoint(x: r * 0.7, y: -r * 0.7), endPoint: CGPoint(x: -r * 0.4, y: r * 0.4)), lineWidth: 9) }
    }

    /// The part of a land that is on this side. What is behind it lies on the edge, so that the edge is round.
    private static func seen(_ land: [(Double, Double)], _ turned: Double) -> Path? {
        var points: [CGPoint] = [], isSeen = false
        for (a, b) in zip(land, land.dropFirst() + [land[0]]) {
            // The short way round.
            let far = (b.0 - a.0 + 540).truncatingRemainder(dividingBy: 360) - 180
            for i in 0..<5 {
                let u = Double(i) / 5, lon = (a.0 + far * u + 360 * turned) * .pi / 180, lat = (a.1 + (b.1 - a.1) * u) * .pi / 180
                var x = cos(lat) * sin(lon), y = -sin(lat)
                if cos(lat) * cos(lon) > 0 {
                    isSeen = true
                } else {
                    let long = max(0.001, hypot(x, y))
                    (x, y) = (1.03 * x / long, 1.03 * y / long)
                }
                points.append(CGPoint(x: x * radius, y: y * radius))
            }
        }
        guard isSeen else { return nil }
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }
}
