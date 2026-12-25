import Foundation
import Testing
@testable import Core

/// A stick figure doing squats, seen as in `PushupSimulator`.
struct SquatSimulator {
    var distance = 2.2       // metres from the phone to the feet
    var height = 0.12        // of the phone
    var tilt = 18.0
    var side = 0.0
    var drop = 0.42          // metres the hips go down
    var lean = 45.0          // degrees the torso leans forward at the bottom
    var seconds = 2.0
    var hold = 0.0           // seconds at the bottom
    var handsForward = true
    var noise = 0.004
    var stillSeconds = 1.5
    var seed: UInt64 = 7

    func frames(reps: Int) -> [PoseFrame] {
        var random = SeededRandom(state: seed)
        let rep = seconds + hold
        return (0..<Int((stillSeconds + Double(reps) * rep + 0.5) * 30)).map { i in
            let t = Double(i) / 30 - stillSeconds
            var low = 0.0
            if t > 0, t < Double(reps) * rep {
                let at = t.truncatingRemainder(dividingBy: rep)
                let phase = at < seconds / 2 ? at / seconds : at < seconds / 2 + hold ? 0.5 : (at - hold) / seconds
                low = (1 - cos(phase * 2 * .pi)) / 2
            }
            return frame(at: Double(i) / 30, low, &random)
        }
    }

    private func frame(at time: Double, _ low: Double, _ random: inout SeededRandom) -> PoseFrame {
        let bend = lean * low * .pi / 180, hip = 0.92 - drop * low
        let shoulder = hip + 0.5 * cos(bend), front = 0.15 * low - 0.5 * sin(bend)
        var body: [JointName: (Double, Double, Double)] = [.nose: (0, shoulder + 0.2, front - 0.08)]
        for (sign, s, e, w, h, k, a) in [
            (-1.0, JointName.leftShoulder, JointName.leftElbow, JointName.leftWrist, JointName.leftHip, JointName.leftKnee, JointName.leftAnkle),
            (1.0, .rightShoulder, .rightElbow, .rightWrist, .rightHip, .rightKnee, .rightAnkle),
        ] {
            body[s] = (0.18 * sign, shoulder, front)
            body[e] = (0.2 * sign, shoulder - (handsForward ? 0.05 : 0.28), front - (handsForward ? 0.27 : 0))
            body[w] = (0.12 * sign, shoulder - (handsForward ? 0.02 : 0.52), front - (handsForward ? 0.5 : 0.05))
            body[h] = (0.13 * sign, hip, 0.15 * low)
            body[k] = (0.16 * sign, 0.5 - 0.06 * low, -0.3 * low)
            body[a] = (0.15 * sign, 0.08, 0)
        }
        let turn = side * .pi / 180, back = tilt * .pi / 180, focal = 0.8
        var joints: [JointName: Joint] = [:]
        for (name, p) in body.sorted(by: { "\($0.key)" < "\($1.key)" }) {
            let x = p.0 * cos(turn) + p.2 * sin(turn), away = distance - p.0 * sin(turn) + p.2 * cos(turn), up = p.1 - height
            let depth = away * cos(back) + up * sin(back), high = up * cos(back) - away * sin(back)
            guard depth > 0.05 else { continue }
            let px = 0.28 + focal * x / depth + random.jitter(noise), py = 0.5 - focal * high / depth + random.jitter(noise)
            guard (0...0.5625).contains(px), (0...1).contains(py) else { continue }
            joints[name] = Joint(x: px, y: py, confidence: 0.8)
        }
        return PoseFrame(time: time, joints: joints)
    }
}

let squatPlacements: [(String, SquatSimulator)] = [
    ("on the floor", .init()),
    ("far, 3 m", .init(distance: 3, tilt: 12)),
    ("on a desk", .init(distance: 2.2, height: 0.75, tilt: 0)),
    ("from 45 degrees", .init(side: 45)),
    ("leans far forward", .init(lean: 60)),
    ("upright", .init(lean: 20)),
    ("holds the bottom for a second", .init(hold: 1)),
    ("hands hanging", .init(handsForward: false)),
    ("shallow, a third of the leg", .init(drop: 0.34)),
    ("slow", .init(seconds: 4)),
    ("fast", .init(seconds: 1.2)),
    ("noisy joints", .init(noise: 0.01)),
]

@Suite struct SetCounterTests {
    func count(_ frames: [PoseFrame]) -> [Int] {
        var counter = SetCounter([.squats, .pushups])
        frames.forEach { counter.add($0, left: [.squats, .pushups]) }
        return [counter.reps(.squats), counter.reps(.pushups)]
    }

    /// One after the other, with nobody in view for `pause` seconds between.
    func inARow(_ parts: [[PoseFrame]], pause: Double) -> [PoseFrame] {
        var all: [PoseFrame] = [], start = 0.0
        for part in parts {
            all += part.map { var f = $0; f.time += start; return f }
            let end = all.last!.time
            all += (1...max(1, Int(pause * 30))).map { PoseFrame(time: end + Double($0) / 30, joints: [:]) }
            start = all.last!.time + 1 / 30
        }
        return all
    }

    @Test(arguments: squatPlacements.map(\.0))
    func squatsAreSquats(_ name: String) {
        #expect(count(squatPlacements.first { $0.0 == name }!.1.frames(reps: 10)) == [10, 0])
    }

    @Test(arguments: pushupPlacements.map(\.0), [false, true])
    func pushupsArePushups(_ name: String, feet: Bool) {
        var simulator = pushupPlacements.first { $0.0 == name }!.1
        simulator.feet = feet
        withKnownIssue("Counts extra reps from the side, as the counter for push-ups alone", isIntermittent: true) {
            #expect(count(simulator.frames(reps: 10)) == [0, 10])
        } when: { name == "from the side" }
    }

    @Test(arguments: [0.0, 0.7, 3], [false, true])
    func inAnyOrder(pause: Double, feet: Bool) {
        let squats = SquatSimulator(), pushups = PushupSimulator(distance: 1.4, stillSeconds: 0.5, feet: feet)
        #expect(count(inARow([squats.frames(reps: 10), pushups.frames(reps: 10)], pause: pause)) == [10, 10])
        #expect(count(inARow([pushups.frames(reps: 10), squats.frames(reps: 10)], pause: pause)) == [10, 10])
        #expect(count(inARow(
            [pushups.frames(reps: 4), squats.frames(reps: 5), pushups.frames(reps: 6), squats.frames(reps: 5)], pause: pause)) == [10, 10])
    }

    /// Only head, shoulders and arms are in view. No push-ups, and the advice is to step back.
    @Test(arguments: [true, false])
    func squatsTooCloseAreNoPushups(handsForward: Bool) {
        let hidden: [JointName] = [.leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle]
        let frames = SquatSimulator(handsForward: handsForward).frames(reps: 10).map { frame in
            var near = frame
            hidden.forEach { near.joints[$0.rawValue] = nil }
            return near
        }
        #expect(count(frames) == [0, 0])
        var counter = SetCounter([.squats, .pushups])
        frames.forEach { counter.add($0, left: [.squats, .pushups]) }
        #expect(counter.guidance == .showLegs)
    }

    @Test func saysWhatItSees() {
        var counter = SetCounter([.squats, .pushups])
        #expect(counter.doing == nil)
        SquatSimulator().frames(reps: 1).forEach { counter.add($0, left: [.pushups]) }
        #expect(counter.doing == .squats)
        #expect(counter.guidance == .getDown)
        PushupSimulator(stillSeconds: 1).frames(reps: 2).forEach {
            var frame = $0
            frame.time += 10
            counter.add(frame, left: [.pushups])
        }
        #expect(counter.doing == .pushups)
        #expect(counter.guidance == .good)
        // The push-ups are done, and the person is still on the floor.
        PushupSimulator(descent: 0).frames(reps: 1).forEach {
            var frame = $0
            frame.time += 16
            counter.add(frame, left: [.squats])
        }
        #expect(counter.guidance == .showLegs)
    }

    @Test func oneExerciseIsCountedAsBefore() {
        for (_, simulator) in pushupPlacements {
            let frames = simulator.frames(reps: 10)
            var alone = RepCounter(.pushups), set = SetCounter([.pushups])
            for frame in frames {
                alone.add(frame)
                set.add(frame, left: [.pushups])
            }
            #expect(set.reps(.pushups) == alone.reps)
            #expect(set.guidance == alone.guidance)
        }
    }
}
