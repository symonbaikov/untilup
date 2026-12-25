import CoreGraphics

/// How the boar stands at one moment. Lengths are in the units he is drawn in: he is 240 tall and wide.
public struct BoarPose: Equatable, Sendable {
    public enum Part: Int, CaseIterable, Sendable {
        /// Where he is: right, up, and sideways as a part of the way out of sight (-1 left, 1 right).
        case x, y, edge
        /// Turned over, in degrees, feet and all.
        case spin
        /// More than 0 flat and wide, less than 0 tall and thin. His feet stay on the ground.
        case squash
        /// The trunk over the feet: right, down, and tipped forward in degrees.
        case sway, crouch, lean
        /// The head on the trunk: right, down, and bowed in degrees.
        case headX, headY, nod
        /// Where he looks: the whole face moves a little.
        case lookX, lookY
        /// 1 open, 0 closed. Closed, `mood` bends the lids: 1 glad, -1 asleep.
        case eyes, mood
        case mouth, blush
        /// The mane: how high, blown to the right in degrees, and how alive.
        case flame, wind, fire
        case earLeft, earRight, tail
        /// Light around him.
        case glow
        /// Feet from where they stand: right and up. Far back, far front, near back, near front.
        case foot0X, foot1X, foot2X, foot3X, foot0Y, foot1Y, foot2Y, foot3Y
        /// 0 looking to the right, 1 to the left. In between he is seen from the front, as thin as paper.
        case turn
        /// 0 where he always stands, 1 twice as large, -0.5 half: to the glass, or far away.
        case near
    }

    public private(set) var values: [Double]

    /// Standing.
    public static let rest: BoarPose = {
        var pose = BoarPose(values: [Double](repeating: 0, count: Part.allCases.count))
        for part in [Part.eyes, .mood, .blush, .flame, .fire] { pose[part] = 1 }
        return pose
    }()

    public subscript(_ part: Part) -> Double {
        get { values[part.rawValue] }
        set { values[part.rawValue] = newValue }
    }

    public func foot(_ i: Int) -> CGVector {
        CGVector(dx: values[Part.foot0X.rawValue + i], dy: -values[Part.foot0Y.rawValue + i])
    }

    // MARK: where the parts are

    /// The ground, and the middle of the stage.
    public static let ground = 222.0
    public static let middle = 120.0
    static let neck = CGPoint(x: 126, y: 140)

    /// Feet and all. `reach` is how far he goes from the middle to be out of sight.
    public func root(reach: Double) -> CGAffineTransform {
        let wide = 1 + self[.squash] * 0.75, tall = 1 - self[.squash]
        return CGAffineTransform(translationX: self[.x] + self[.edge] * reach, y: -self[.y])
            .turned(self[.spin], around: CGPoint(x: 112, y: 140))
            .translatedBy(x: 112, y: 0).scaledBy(x: 1 - 2 * self[.turn], y: 1).translatedBy(x: -112, y: 0)
            .translatedBy(x: 104, y: Self.ground).scaledBy(x: wide, y: tall).translatedBy(x: -104, y: -Self.ground)
            .concatenating(depth(reach: reach))
    }

    /// Where he stands, larger or smaller. Close by, his feet are below the picture; far away, the ground is higher.
    public func depth(reach: Double) -> CGAffineTransform {
        let size = 1 + self[.near], x = 112 + self[.x] + self[.edge] * reach
        return CGAffineTransform(translationX: x, y: Self.ground + 46 * self[.near]).scaledBy(x: size, y: size).translatedBy(x: -x, y: -Self.ground)
    }

    /// On `root`.
    public var trunk: CGAffineTransform {
        CGAffineTransform(translationX: self[.sway], y: self[.crouch]).turned(self[.lean], around: CGPoint(x: 98, y: 172))
    }

    /// On `root`, too.
    public var head: CGAffineTransform {
        trunk.translatedBy(x: self[.headX], y: self[.headY]).turned(self[.nod], around: Self.neck)
    }

    /// A point of his head, on the stage.
    func onHead(_ point: CGPoint, reach: Double) -> CGPoint { point.applying(head.concatenating(root(reach: reach))) }
}

extension CGAffineTransform {
    public func turned(_ degrees: Double, around p: CGPoint) -> CGAffineTransform {
        translatedBy(x: p.x, y: p.y).rotated(by: degrees * .pi / 180).translatedBy(x: -p.x, y: -p.y)
    }
}
