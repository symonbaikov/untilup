import CoreGraphics
import Testing

@testable import Mascot

/// The things the eye would notice: a jerk, a hoof in the ground, an end that is not standing still.
struct StoryTests {
    /// Half the width of a phone, in his units, and out of sight.
    static let reach = 460.0

    @Test("there are a hundred of them, and more for medals")
    func hundred() { #expect(Story.allCases.count >= 100) }

    @Test("the medal comes after the blow, and before he is done", arguments: Story.allCases)
    func medal(story: Story) {
        #expect(story.isLoop || story.medalLands < story.length)
        guard let blow = story.blow else { return }
        #expect(blow.time + 0.4 < story.medalLands)
        #expect((blow.first ?? 0) < blow.time)
    }

    @Test("nothing jumps from one picture to the next", arguments: Story.allCases)
    func smooth(story: Story) {
        // Far finer than any screen, so that quick is not taken for jerky.
        let step = 1.0 / 2000, end = (story.isLoop ? story.length * 2 : story.length + 3)
        // He changes sides where nobody sees it, or is as small as a dot.
        func isAway(_ time: Double) -> Bool {
            let pose = story.frame(at: time, reach: Self.reach).pose
            return abs(pose[.edge]) > 0.99 || pose[.near] < -0.95
        }
        var before = points(story, 0), worst = (0.0, 0.0)
        for i in 1...Int(end / step) {
            let time = Double(i) * step, now = points(story, time)
            for (a, b) in zip(before, now) {
                let far = hypot(a.x - b.x, a.y - b.y)
                if far > worst.0, !isAway(time) { worst = (far, time) }
            }
            before = now
        }
        // 4500 units a second is across the whole phone in a fifth of one.
        #expect(worst.0 / step < 4500, "\(story) at \(worst.1)")
    }

    @Test("the face does not jump, either", arguments: Story.allCases)
    func face(story: Story) {
        let step = 1.0 / 2000, parts: [BoarPose.Part] = [.eyes, .mouth, .blush, .flame, .fire, .glow, .squash]
        var before = story.frame(at: 0, reach: Self.reach).pose
        for i in 1...Int((story.isLoop ? story.length * 2 : story.length + 3) / step) {
            let now = story.frame(at: Double(i) * step, reach: Self.reach).pose
            for part in parts { #expect(abs(now[part] - before[part]) / step < 30, "\(story) \(part) at \(Double(i) * step)") }
            before = now
        }
    }

    @Test("he ends standing where he can be seen", arguments: Story.allCases.filter { !$0.isLoop })
    func ends(story: Story) {
        let pose = story.frame(at: story.end, reach: Self.reach).pose
        for part in BoarPose.Part.allCases where part != .x && part != .fire {
            #expect(abs(pose[part] - BoarPose.rest[part]) < 0.02, "\(story) \(part) \(pose[part])")
        }
        #expect(abs(pose[.x]) < 40)
        #expect(pose[.fire] == 0)
    }

    @Test("no hoof is in the ground", arguments: Story.allCases)
    func ground(story: Story) {
        for i in 0..<Int((story.length + 1) * 240) {
            let pose = story.frame(at: Double(i) / 240, reach: Self.reach).pose
            for foot in 0..<4 { #expect(pose[.y] - pose.foot(foot).dy > -0.6, "\(story) at \(Double(i) / 240)") }
        }
    }

    @Test("the end of a round is its beginning")
    func round() {
        let a = Story.sleep.frame(at: 0, reach: Self.reach), b = Story.sleep.frame(at: Story.sleep.length - 0.0001, reach: Self.reach)
        for part in BoarPose.Part.allCases { #expect(abs(a.pose[part] - b.pose[part]) < 0.05, "\(part)") }
    }

    @Test("nothing takes longer than a little over four seconds, and a medal less than five. Only the rarest take longer", arguments: Story.allCases.filter { !$0.isLoop })
    func short(story: Story) { #expect(story.length <= (story == .globe ? 5.7 : [.peak, .road, .car, .elephant, .longneck, .whale].contains(story) ? 5.4 : story.blow == nil ? 4.2 : 4.9)) }

    @Test("the still picture has him in it, eyes and all", arguments: Story.allCases)
    func picture(story: Story) {
        let pose = story.picture().pose
        #expect(abs(pose[.edge]) < 0.01)
        #expect(pose[.y] < 130)
        // Turning round he is as thin as paper.
        #expect(abs(1 - 2 * pose[.turn]) > 0.9)
        #expect(pose[.near] > -0.5)
    }

    /// Of the head, the trunk and the feet.
    private func points(_ story: Story, _ time: Double) -> [CGPoint] {
        let pose = story.frame(at: time, reach: Self.reach).pose, root = pose.root(reach: Self.reach)
        var all = [CGPoint(x: 84, y: 110), CGPoint(x: 198, y: 110), CGPoint(x: 141, y: 60)].map { $0.applying(pose.head.concatenating(root)) }
        all += [CGPoint(x: 50, y: 150), CGPoint(x: 100, y: 200)].map { $0.applying(pose.trunk.concatenating(root)) }
        all += [84.0, 140, 60, 118].enumerated().map { i, x in
            CGPoint(x: x + pose.foot(i).dx, y: BoarPose.ground + pose.foot(i).dy).applying(root)
        }
        return all
    }
}
