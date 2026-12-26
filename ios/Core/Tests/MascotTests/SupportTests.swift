import CoreGraphics
import Testing

@testable import Mascot

/// He does push-ups along: how low he is comes from outside, so it is made up here.
struct SupportTests {
    private let reach = 460.0
    /// Comes, three push-ups that get harder, and goes at 6.5.
    private func frame(at time: Double) -> (pose: BoarPose, props: [Prop]) {
        let low = time < 1 ? 0 : (1 - cos((time - 1) / 1.8 * 2 * .pi)) / 2, strain = min(1, max(0, (time - 2) / 2))
        return Support.frame(at: time, low: time > 6.4 ? 0 : low, strain: strain, leaving: time > 6.5 ? time - 6.5 : nil, reach: reach)
    }

    @Test("nothing jumps, comes in from the left, goes out to the right")
    func smooth() {
        #expect(frame(at: 0).pose[.edge] == -1)
        #expect(frame(at: 6.5 + Support.leaves).pose[.edge] > 1)
        #expect(abs(frame(at: 3).pose[.edge]) < 0.01)
        let step = 1.0 / 2000, feet = [30.0, 90, 150, 200].map { CGPoint(x: $0, y: 210) }
        func points(_ pose: BoarPose) -> [CGPoint] { feet.map { $0.applying(pose.trunk.concatenating(pose.root(reach: reach))) } }
        var last = points(frame(at: 0).pose)
        for i in 1...Int((6.5 + Support.leaves) / step) {
            let time = Double(i) * step, now = points(frame(at: time).pose)
            for (a, b) in zip(last, now) { #expect(hypot(a.x - b.x, a.y - b.y) / step < 4500, "at \(time)") }
            last = now
        }
    }

    @Test("no hoof in the ground, and the face stays a face")
    func ground() {
        for i in 0..<Int(7.05 * 240) {
            let pose = frame(at: Double(i) / 240).pose
            for foot in 0..<4 { #expect(pose[.y] - pose.foot(foot).dy > -0.6, "at \(Double(i) / 240)") }
            #expect(pose[.eyes] >= 0 && pose[.eyes] <= 1 && pose[.crouch] < 18)
        }
    }

    @Test("he goes down as far as the person, and sweats only when it is hard")
    func along() {
        let top = Support.frame(at: 3, low: 0, strain: 0, reach: reach), low = Support.frame(at: 3, low: 1, strain: 0, reach: reach)
        #expect(low.pose[.crouch] - top.pose[.crouch] > 20)
        #expect(low.props.isEmpty)
        #expect((0..<60).contains { !Support.frame(at: 3 + Double($0) / 60, low: 0.5, strain: 1, reach: reach).props.isEmpty })
    }
}
