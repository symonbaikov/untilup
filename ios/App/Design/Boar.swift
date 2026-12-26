// The drawing of the boar is not under the GPL: see ARTWORK.md.
import Mascot
import SwiftUI

/// The boar, from simple shapes, every part on its own so that it can move, and the things he plays with.
/// How he moves is in the package `Mascot`. See components.md, "The boar".
struct Boar: View {
    var pose = BoarPose.rest
    var props: [Prop] = []
    /// Seconds, for the flicker of the flames.
    var time = 0.0
    /// Points from his hooves to the top of his mane. nil: as large as the space.
    var side: CGFloat?
    /// Points of room below him, for what goes deeper than his shadow.
    var under: CGFloat = 0

    /// He is drawn on a square of so many units, looking to the right.
    static let square: CGFloat = 240
    /// Below the hooves, for the shadow.
    static let sole: CGFloat = 12

    /// How far from the middle he is out of sight, in his own units.
    static func reach(width: CGFloat, side: CGFloat) -> Double { width / 2 / (side / square) + 135 }

    var body: some View {
        Canvas { context, size in
            let scale = (side ?? min(size.width, size.height)) / Self.square
            context.translateBy(x: size.width / 2, y: size.height - under - Self.sole * scale)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -BoarPose.middle, y: -BoarPose.ground)
            for prop in props where prop.isBehind { context.draw(prop) }
            draw(context, reach: Self.reach(width: size.width, side: scale * Self.square))
            for prop in props where !prop.isBehind { context.draw(prop) }
        }
        .accessibilityHidden(true)
    }

    private func draw(_ canvas: GraphicsContext, reach: Double) {
        var stage = canvas
        if pose[.near] != 0 { stage.concatenate(pose.depth(reach: reach)) }
        let height = max(0, pose[.y]), x = pose[.x] + pose[.edge] * reach
        let shadow = 108 * (1 - min(0.55, height / 260)) * (1 + pose[.squash] * 0.5)
        stage.fill(
            Path(ellipseIn: CGRect(x: 100 + x - shadow / 2 - 6, y: BoarPose.ground - 5, width: shadow + 12, height: 10)),
            with: .color(BoarColor.shadow.opacity(0.22 * (1 - min(0.8, height / 200)))))

        if pose[.glow] > 0.01 { glow(stage, at: CGPoint(x: 116 + x, y: 112 - pose[.y])) }
        var c = canvas
        c.concatenate(pose.root(reach: reach))
        var trunk = c
        trunk.concatenate(pose.trunk)
        tail(trunk)
        backFlame(trunk)
        c.drawLayer { l in
            leg(l, 0, x: 84, far: true)
            leg(l, 1, x: 140, far: true)
            var t = l
            t.concatenate(pose.trunk)
            body(t)
            leg(l, 2, x: 60, far: false)
            leg(l, 3, x: 118, far: false)
            // The head throws a shadow, on him only.
            l.blendMode = .sourceAtop
            l.translateBy(x: -4, y: 8)
            l.concatenate(pose.head)
            coat(l, BoarColor.shade.opacity(0.5))
        }
        var h = c
        h.concatenate(pose.head)
        head(h)
    }

    private static let skull = Path(ellipseIn: CGRect(x: 84, y: 64, width: 114, height: 98))

    // MARK: parts

    /// The hip goes with the trunk, the hoof stays where it stands: the leg bends in between.
    private func leg(_ c: GraphicsContext, _ i: Int, x: CGFloat, far: Bool) {
        let ground = BoarPose.ground - (far ? 5 : 0), step = pose.foot(i)
        let hip = CGPoint(x: x, y: 176), moved = hip.applying(pose.trunk)
        let give = CGVector(dx: moved.x - hip.x, dy: moved.y - hip.y)
        func bend(_ p: CGPoint) -> CGPoint {
            let u = min(1, max(0, (p.y - 172) / (ground - 10 - 172))), k = u * u * (3 - 2 * u)
            return CGPoint(x: p.x + give.dx * (1 - k) + step.dx * k, y: p.y + give.dy * (1 - k) + step.dy * k)
        }

        // Off the ground the hoof hangs after the leg.
        var h = c
        h.translateBy(x: step.dx, y: step.dy)
        h.turn(-step.dy * step.dx * 0.07 - step.dy * 0.5, around: CGPoint(x: x, y: ground - 12))
        var hoof = Path()
        hoof.move(to: CGPoint(x: x - 10, y: ground - 14))
        hoof.addLine(to: CGPoint(x: x + 10, y: ground - 14))
        hoof.addQuadCurve(to: CGPoint(x: x + 12, y: ground), control: CGPoint(x: x + 14, y: ground - 5))
        hoof.addLine(to: CGPoint(x: x + 2.5, y: ground))
        hoof.addLine(to: CGPoint(x: x + 1, y: ground - 7))
        hoof.addLine(to: CGPoint(x: x - 0.5, y: ground))
        hoof.addLine(to: CGPoint(x: x - 12, y: ground))
        hoof.addQuadCurve(to: CGPoint(x: x - 10, y: ground - 14), control: CGPoint(x: x - 14, y: ground - 5))
        h.fill(hoof, with: .color(BoarColor.hoof))

        var limb = Path()
        limb.move(to: bend(CGPoint(x: x - 18, y: 180)))
        limb.addCurve(
            to: bend(CGPoint(x: x + 18, y: 180)), control1: bend(CGPoint(x: x - 20, y: 158)), control2: bend(CGPoint(x: x + 20, y: 158)))
        limb.addCurve(
            to: bend(CGPoint(x: x + 14, y: ground - 7)), control1: bend(CGPoint(x: x + 13, y: 190)), control2: bend(CGPoint(x: x + 9, y: ground - 18)))
        // The hair hangs over the hoof.
        limb.addQuadCurve(to: bend(CGPoint(x: x + 7, y: ground - 11)), control: bend(CGPoint(x: x + 9, y: ground - 7)))
        limb.addQuadCurve(to: bend(CGPoint(x: x + 1, y: ground - 5)), control: bend(CGPoint(x: x + 5, y: ground - 6)))
        limb.addQuadCurve(to: bend(CGPoint(x: x - 5, y: ground - 11)), control: bend(CGPoint(x: x - 4, y: ground - 6)))
        limb.addQuadCurve(to: bend(CGPoint(x: x - 14, y: ground - 7)), control: bend(CGPoint(x: x - 8, y: ground - 6)))
        limb.addCurve(
            to: bend(CGPoint(x: x - 18, y: 180)), control1: bend(CGPoint(x: x - 9, y: ground - 18)), control2: bend(CGPoint(x: x - 13, y: 190)))
        c.fill(limb, with: .color(far ? BoarColor.shade : BoarColor.fur))
    }

    /// Light around him. It ends before the ground does.
    private func glow(_ c: GraphicsContext, at middle: CGPoint) {
        var l = c
        l.translateBy(x: middle.x, y: middle.y)
        l.scaleBy(x: 1.4, y: 1)
        l.fill(
            Path(ellipseIn: CGRect(x: -122, y: -122, width: 244, height: 244)),
            with: .radialGradient(
                Gradient(colors: [BoarColor.glow.opacity(0.85 * pose[.glow]), BoarColor.glow.opacity(0.3 * pose[.glow]), BoarColor.glow.opacity(0)]),
                center: .zero, startRadius: 30, endRadius: 122))
    }

    /// Three colours, one inside the other. Each tongue: where it grows, its length, width, lean and curl, and it
    /// flickers in its own time. `root` is hidden behind him.
    private func fire(_ c: GraphicsContext, root: CGFloat, seed: Int, _ tongues: [(CGPoint, CGFloat, CGFloat, Double, CGFloat)]) {
        let high = pose[.flame]
        for (part, color) in [(1.0, BoarColor.flame), (0.74, BoarColor.ember), (0.46, BoarColor.glow)] {
            for (i, (p, length, width, lean, bend)) in tongues.enumerated() {
                let n = Double(i + seed) * 1.9, late = (1 - part) * 0.9
                let licks = 1 + pose[.fire] * (0.075 * sin(time * 8.3 + n - late) + 0.045 * sin(time * 13.7 + n * 2.3 - late))
                let sways = pose[.fire] * (3.2 * sin(time * 5.9 + n * 1.4 - late) + 1.5 * sin(time * 11.1 + n - late))
                // The wind takes the tips more than the roots, and never folds them over.
                let blown = pose[.wind] * (lean < -45 && pose[.wind] < 0 ? 0.45 : 0.8)
                c.tongue(
                    at: p, length: length * high * part * licks + root, width: width * (0.25 + 0.75 * part) * (0.7 + 0.3 * min(1, high)),
                    lean: lean + sways + blown, bend: (bend + sways * 0.9 - pose[.wind] * 0.25) * part, with: color)
            }
        }
    }

    private func tail(_ c: GraphicsContext) {
        var c = c
        c.turn(pose[.tail], around: CGPoint(x: 46, y: 156))
        fire(c, root: 12, seed: 0, [(CGPoint(x: 54, y: 161), 40, 24, -74, 16)])
    }

    private func backFlame(_ c: GraphicsContext) {
        fire(c, root: 14, seed: 1, [
            (CGPoint(x: 60, y: 146), 36, 28, -58, 12), (CGPoint(x: 72, y: 135), 46, 32, -50, 14), (CGPoint(x: 91, y: 127), 48, 34, -46, 15),
        ])
    }

    private func body(_ c: GraphicsContext) {
        let trunk = Path(ellipseIn: CGRect(x: 43, y: 121, width: 110, height: 79))
        // Tufts along the back, laid back.
        for (x, y, length, lean) in [(77.0, 141.0, 33.0, -50.0), (66, 150, 29, -64), (59, 160, 25, -78), (56, 171, 24, -92)] {
            c.tongue(at: CGPoint(x: x, y: y), length: length, width: 27, lean: lean, bend: -5, with: BoarColor.fur)
        }
        c.fill(trunk, with: .color(BoarColor.fur))
        // The belly between the legs, and its fringe.
        var inside = c
        inside.clip(to: trunk)
        inside.fill(Path(ellipseIn: CGRect(x: 58, y: 183, width: 62, height: 34)), with: .color(BoarColor.cream))
        for (x, length) in [(78.0, 15.0), (90, 18), (102, 15)] {
            c.tongue(at: CGPoint(x: x, y: 192), length: length, width: 19, lean: 180, bend: 2, with: BoarColor.cream)
        }
        locks(c, [(70, 143, -114), (59, 153, -120)])
    }

    /// Lighter hair on the coat, laid back.
    private func locks(_ c: GraphicsContext, _ at: [(CGFloat, CGFloat, Double)]) {
        for (x, y, lean) in at { c.fill(.lock(at: CGPoint(x: x, y: y), length: 17, width: 6, lean: lean), with: .color(BoarColor.light)) }
    }

    private func head(_ c: GraphicsContext) {
        // The flame on the head, behind it, blown back.
        fire(c, root: 20, seed: 4, [
            (CGPoint(x: 109, y: 91), 38, 32, -54, 14), (CGPoint(x: 122, y: 83), 49, 37, -40, 17), (CGPoint(x: 140, y: 79), 52, 40, -22, 17),
            (CGPoint(x: 157, y: 81), 37, 32, -4, 12),
        ])
        ear(c, at: CGPoint(x: 107, y: 91), lean: -60 - pose[.earLeft], side: -1)
        ear(c, at: CGPoint(x: 175, y: 89), lean: 57 + pose[.earRight], side: 1)

        coat(c, BoarColor.fur)
        locks(c, [(104, 138, -134), (113, 152, -148)])
        // The face turns with his look: what is nearer moves more.
        let look = CGVector(dx: pose[.lookX], dy: pose[.lookY]), red = pose[.blush]
        for x in [104.0, 190.5] {
            let w = 15 * (0.8 + 0.2 * red), high = 9.5 * (0.8 + 0.2 * red)
            c.fill(
                Path(ellipseIn: CGRect(x: x - w / 2 + look.dx * 0.6, y: 128.75 - high / 2 + look.dy * 0.6, width: w, height: high)),
                with: .color(BoarColor.blush))
        }
        var face = c
        face.translateBy(x: look.dx * 0.8, y: look.dy * 0.7)
        face.fill(Self.muzzle, with: .color(BoarColor.cream))
        // A lock of the flame falls on the forehead. A little over the edge, or a line of fur shows between the two.
        var brow = c
        brow.clip(to: Self.skull.offsetBy(dx: 0, dy: -0.8))
        for (part, color) in [(1.0, BoarColor.flame), (0.72, BoarColor.ember), (0.42, BoarColor.glow)] {
            let sways = pose[.fire] * 2.5 * sin(time * 5.1 - (1 - part)) + pose[.wind] * 0.3, long = 0.75 + 0.25 * min(1.4, pose[.flame])
            brow.tongue(at: CGPoint(x: 132, y: 58), length: 36 * part * long, width: 22 * part, lean: 196 - sways, bend: 9 * part, with: color)
            brow.tongue(at: CGPoint(x: 152, y: 58), length: 31 * part * long, width: 20 * part, lean: 168 - sways, bend: 8 * part, with: color)
        }

        eye(c, at: CGPoint(x: 117 + look.dx, y: 108 + look.dy))
        eye(c, at: CGPoint(x: 179 + look.dx, y: 106 + look.dy))

        // Mouth, then tusks, then the snout over both.
        face.translateBy(x: look.dx * 0.25, y: look.dy * 0.2)
        mouth(face)
        for (x, lean) in [(131.0, -24.0), (171.0, 24.0)] {
            let tusk = Path.tongue(at: CGPoint(x: x, y: 154), length: 15, width: 9, lean: lean, bend: lean > 0 ? -3 : 3)
            face.fill(tusk, with: .color(BoarColor.tusk))
            face.stroke(tusk, with: .color(BoarColor.shade), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
        }
        face.translateBy(x: look.dx * 0.35, y: look.dy * 0.3)
        face.fill(Path(ellipseIn: CGRect(x: 129, y: 115, width: 44, height: 31)), with: .color(BoarColor.snout))
        face.fill(Path(ellipseIn: CGRect(x: 137, y: 118, width: 20, height: 6)), with: .color(BoarColor.tusk.opacity(0.35)))
        for x in [143.0, 159.0] {
            face.fill(Path(ellipseIn: CGRect(x: x - 3, y: 126, width: 6, height: 10)), with: .color(BoarColor.ink))
        }
    }

    private func mouth(_ c: GraphicsContext) {
        let from = CGPoint(x: 132, y: 152), to = CGPoint(x: 170, y: 152), open = pose[.mouth]
        var smile = Path()
        smile.move(to: from)
        smile.addQuadCurve(to: to, control: CGPoint(x: 151, y: 166 - 5 * open))
        if open > 0.02 {
            var gap = smile
            gap.addCurve(to: from, control1: CGPoint(x: 167, y: 162 + 15 * open), control2: CGPoint(x: 135, y: 162 + 15 * open))
            c.fill(gap, with: .color(BoarColor.ink))
            var tongue = c
            tongue.clip(to: gap)
            tongue.fill(Path(ellipseIn: CGRect(x: 139, y: 163 + 3 * open, width: 24, height: 18)), with: .color(BoarColor.blush))
            c.stroke(gap, with: .color(BoarColor.ink), style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
        }
        c.stroke(smile, with: .color(BoarColor.ink), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
    }

    /// The cream part of the face with its beard, the same on both sides of 151.
    private static let muzzle: Path = {
        var all = Path(ellipseIn: CGRect(x: 114, y: 116, width: 74, height: 49))
        for (dx, length, lean) in [(-21.0, 21.0, 194.0), (-11, 27, 187), (0, 30, 180), (11, 27, 173), (21, 21, 166)] {
            all = all.union(.tongue(at: CGPoint(x: 151 + dx, y: 149), length: length, width: 23, lean: lean, bend: 0))
        }
        return all
    }()

    /// The head in one colour: the skull, and whiskers on both cheeks, the same on both sides of 141.
    private static let shape: Path = {
        var all = skull
        for (dx, y, length, lean) in [(41.0, 113.0, 26.0, 106.0), (39, 125, 30, 119), (32, 137, 32, 134), (23, 145, 30, 150)] {
            all = all.union(.tongue(at: CGPoint(x: 141 - dx, y: y), length: length, width: 28, lean: -lean, bend: -5))
            // The lowest on the far side would only peep out under the beard.
            guard dx > 23 else { continue }
            all = all.union(.tongue(at: CGPoint(x: 141 + dx, y: y), length: length, width: 28, lean: lean, bend: 5))
        }
        return all
    }()

    private func coat(_ c: GraphicsContext, _ color: Color) { c.fill(Self.shape, with: .color(color)) }

    private func ear(_ c: GraphicsContext, at p: CGPoint, lean: Double, side: CGFloat) {
        c.tongue(at: p, length: 57, width: 38, lean: lean, bend: 7 * side, with: BoarColor.fur)
        c.tongue(at: p, length: 45, width: 23, lean: lean, bend: 5 * side, with: BoarColor.shade)
    }

    private func eye(_ c: GraphicsContext, at p: CGPoint) {
        let open = pose[.eyes]
        guard open > 0.25 else {
            // Glad they bend up, asleep down.
            var lid = Path()
            let bend = pose[.mood] * 7 * (1 - max(0, open) / 0.25)
            lid.move(to: CGPoint(x: p.x - 10, y: p.y + 3 + bend * 0.45))
            lid.addQuadCurve(to: CGPoint(x: p.x + 10, y: p.y + 3 + bend * 0.45), control: CGPoint(x: p.x, y: p.y + 3 - bend * 1.5))
            c.stroke(lid, with: .color(BoarColor.ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            return
        }
        let h = 27 * open, wide = 21 + 2 * (1 - open)
        c.fill(Path(ellipseIn: CGRect(x: p.x - wide / 2, y: p.y - h / 2 + 3 * (1 - open), width: wide, height: h)), with: .color(BoarColor.ink))
        guard open > 0.45 else { return }
        c.fill(Path(ellipseIn: CGRect(x: p.x - 1, y: p.y - h * 0.36 + 3 * (1 - open), width: 8.5, height: 8.5 * open)), with: .color(BoarColor.tusk))
        c.fill(Path(ellipseIn: CGRect(x: p.x - 6, y: p.y + h * 0.14 + 3 * (1 - open), width: 4.5, height: 4.5 * open)), with: .color(BoarColor.tusk))
    }
}

extension GraphicsContext {
    mutating func turn(_ degrees: Double, around p: CGPoint) {
        translateBy(x: p.x, y: p.y)
        rotate(by: .degrees(degrees))
        translateBy(x: -p.x, y: -p.y)
    }

    func tongue(at root: CGPoint, length: CGFloat, width: CGFloat, lean: Double, bend: CGFloat, with color: Color) {
        fill(.tongue(at: root, length: length, width: width, lean: lean, bend: bend), with: .color(color))
    }
}

extension Path {
    /// A tongue of flame, an ear, a tusk: wide at the root, pointed at the tip. `lean` 0 is straight up.
    static func tongue(at root: CGPoint, length: CGFloat, width: CGFloat, lean: Double, bend: CGFloat) -> Path {
        let w = width / 2
        var p = Path()
        p.move(to: CGPoint(x: -w, y: 0))
        p.addCurve(to: CGPoint(x: bend, y: -length), control1: CGPoint(x: -w * 1.25, y: -length * 0.45), control2: CGPoint(x: bend - w * 0.25, y: -length * 0.7))
        p.addCurve(to: CGPoint(x: w, y: 0), control1: CGPoint(x: bend + w * 0.5, y: -length * 0.7), control2: CGPoint(x: w * 1.25, y: -length * 0.45))
        p.addQuadCurve(to: CGPoint(x: -w, y: 0), control: CGPoint(x: 0, y: w * 0.8))
        p.closeSubpath()
        return p.applying(CGAffineTransform(translationX: root.x, y: root.y).rotated(by: lean * .pi / 180))
    }

    /// A lock of hair, pointed at both ends.
    static func lock(at root: CGPoint, length: CGFloat, width: CGFloat, lean: Double) -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: 0, y: -length), control: CGPoint(x: -width * 1.3, y: -length * 0.5))
        p.addQuadCurve(to: .zero, control: CGPoint(x: width * 0.7, y: -length * 0.45))
        p.closeSubpath()
        return p.applying(CGAffineTransform(translationX: root.x, y: root.y).rotated(by: lean * .pi / 180))
    }
}
