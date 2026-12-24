import Testing
@testable import Core

@Suite struct PlacementTests {
    /// How the hint changed, without repeats.
    func hints(_ exercise: Exercise, _ frames: [PoseFrame]) -> [Guidance] {
        var counter = RepCounter(exercise)
        var seen: [Guidance] = []
        for frame in frames {
            counter.add(frame)
            if seen.last != counter.guidance { seen.append(counter.guidance) }
        }
        return seen
    }

    @Test(arguments: [0.0, 15, 30, 45], [0.8, 1.2, 1.9])
    func quietFromTheFrontAndAtAnAngle(side: Double, distance: Double) {
        let frames = PushupSimulator(distance: distance, side: side).frames(reps: 5)
        #expect(!hints(.pushups, frames).contains(.faceCamera))
    }

    @Test(arguments: [75.0, 90], [1.2, 1.9])
    func asksToFaceThePhoneFromTheSide(side: Double, distance: Double) {
        #expect(hints(.pushups, PushupSimulator(distance: distance, side: side).frames(reps: 5)).last == .faceCamera)
    }

    @Test func asksWhenOneShoulderIsHidden() {
        let frames = PushupSimulator(hidden: [.leftShoulder]).frames(reps: 3)
        #expect(hints(.pushups, frames).last == .faceCamera)
    }

    @Test func hiddenArmsAreFine() {
        #expect(hints(.pushups, PushupSimulator(hidden: arms).frames(reps: 3)).last == .good)
    }

    @Test func aShortLossDoesNotFlashAMessage() {
        let frames = PushupSimulator().frames(reps: 4).map { frame in
            (3.0...3.5).contains(frame.time) ? PoseFrame(time: frame.time, joints: [:]) : frame
        }
        #expect(hints(.pushups, frames) == [.showShoulders, .good])
    }

    @Test func leavingTheFrameIsSaidAndClearsOnReturn() {
        let frames = PushupSimulator().frames(reps: 5).map { frame in
            (3.0...6.0).contains(frame.time) ? PoseFrame(time: frame.time, joints: [:]) : frame
        }
        #expect(hints(.pushups, frames) == [.showShoulders, .good, .showShoulders, .good])
    }

    /// Someone standing, `turn` of the shoulder and hip width visible.
    func standing(turn: Double, legs: Bool = true) -> [PoseFrame] {
        (0..<60).map { i in
            func j(_ x: Double, _ y: Double) -> Joint { Joint(x: 0.28 + x * turn, y: y, confidence: 0.9) }
            var joints: [JointName: Joint] = [
                .leftShoulder: j(-0.07, 0.25), .rightShoulder: j(0.07, 0.25),
                .leftHip: j(-0.045, 0.48), .rightHip: j(0.045, 0.48),
            ]
            if legs {
                joints[.leftAnkle] = j(-0.05, 0.85)
                joints[.rightAnkle] = j(0.05, 0.85)
            }
            return PoseFrame(time: Double(i) / 30, joints: joints)
        }
    }

    @Test func squatsUseTheSameCheck() {
        #expect(hints(.squats, standing(turn: 1)).last == .good)
        #expect(hints(.squats, standing(turn: 0.1)).last == .faceCamera)
        #expect(hints(.squats, standing(turn: 1, legs: false)).last == .showLegs)
        // Both wrong: turning comes first, stepping back would not help.
        #expect(hints(.squats, standing(turn: 0.1, legs: false)).last == .faceCamera)
    }
}
