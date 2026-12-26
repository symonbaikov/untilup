import CoreGraphics
import Foundation

/// He does the last push-ups along with whoever does them. Not a story: how low he is comes from the person, and when it ends, too.
public enum Support {
    /// Then he stands with his feet apart, and goes down and up with the person.
    public static let arrives = 0.6
    /// Then he is out of sight.
    public static let leaves = 0.55

    /// `time` since he came, `low` from 0 at the top to 1 at the bottom, `leaving` since he goes, `strain` how hard it is, up to 1.
    public static func frame(
        at time: Double, low: Double, strain: Double, leaving: Double? = nil, reach: Double, mane: Double = 1
    ) -> (pose: BoarPose, props: [Prop]) {
        var pose = come.pose(at: time, reach: reach, calm: 1)
        let ready = ramp(time, arrives - 0.1, arrives + 0.25) * (1 - ramp(leaving ?? 0, 0, 0.15))
        let low = min(1, max(0, low)), strain = strain * ready
        // As in his own push-ups.
        pose[.crouch] += (-9 + 26 * low) * ready
        pose[.lean] += (-3 + 8 * low) * ready
        pose[.nod] += (2 - 7 * low - 5 * strain) * ready
        // With all his might, eyes shut.
        let shiver = strain * sin(2 * .pi * 13 * time)
        pose[.sway] += 1.7 * shiver
        pose[.headX] += 1.5 * strain * sin(2 * .pi * 13 * time + 1.9)
        pose[.eyes] = min(pose[.eyes], max(0, 1 - 1.5 * strain))
        pose[.mood] = min(pose[.mood], 1 - 1.75 * strain)
        pose[.blush] += 0.9 * strain
        pose[.flame] += 0.3 * strain
        for (i, x) in [(0, -22.0), (1, 24), (2, -24), (3, 26)] { pose[.footX(i)] += x * ready }
        if let leaving {
            let away = go.pose(at: leaving, reach: reach, calm: 1)
            for part in BoarPose.Part.allCases { pose[part] += away[part] - BoarPose.rest[part] }
        }
        pose[.flame] *= mane

        // Drops, one after the other, while it is hard.
        let beat = 0.55, first = max(0, Int((time - 0.8) / beat) - 1)
        let props = strain < 0.35 ? [] : (first..<first + 3).flatMap { i in
            burst(
                .drop, 1, at: arrives + beat * Double(i), from: pose.onHead(CGPoint(x: i % 2 == 0 ? 88 : 190, y: 92), reach: reach), now: time,
                speed: 90, up: 1.3, lasts: 0.5, side: i % 2 == 0 ? -1 : 1, salt: i)
        }
        return (pose, props)
    }

    /// For whoever wants no movement.
    public static func picture(mane: Double = 1) -> (pose: BoarPose, props: [Prop]) { frame(at: 3, low: 0.5, strain: 0, reach: 400, mane: mane) }

    private static let come: Script = {
        var s = Script(length: 3600, still: 3)
        Story.arrive(&s, by: 0.48)
        return s
    }()

    private static let go: Script = {
        var s = Script(length: leaves, still: 0)
        s.move(.edge, [(0, 0), (0.18, 0.12), (leaves, 1.05)], flying: true)
        s.gallop(0.05, leaves + 0.3)
        return s
    }()
}
