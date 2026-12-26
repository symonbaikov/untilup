import Foundation
@testable import Core

/// A stick figure doing push-ups, seen by a phone on the floor through a pinhole
/// camera. Checks geometry (distance, tilt, viewing angle, hidden arms). It is not
/// evidence about how well Vision finds the joints.
struct PushupSimulator {
    var distance = 1.2       // metres from the phone to the hands
    var tilt = 15.0          // degrees the phone leans back
    var side = 0.0           // degrees around the person; 0 = head-on, 90 = from the side
    var descent = 0.33       // metres the shoulders go down
    var seconds = 2.0        // per rep
    var hidden: Set<JointName> = []
    /// Joints lost while the body is in the lower half of the rep.
    var hiddenLow: Set<JointName> = []
    var noise = 0.004
    var stillSeconds = 0.0
    var onKnees = false
    var seed: UInt64 = 7
    /// Knees and ankles are seen behind the body.
    var feet = false

    func frames(reps: Int) -> [PoseFrame] {
        var random = SeededRandom(state: seed)
        let still = Int(stillSeconds * 30)
        let moving = Int(Double(reps) * seconds * 30)
        return (0..<(still + moving + 15)).map { i in
            let t = Double(min(max(i - still, 0), moving)) / 30 / seconds
            let low = (1 - cos(t * 2 * .pi)) / 2
            return frame(at: Double(i) / 30, low: low, &random)
        }
    }

    /// How low at each frame, 0 to 1.
    func frames(lows: [Double]) -> [PoseFrame] {
        var random = SeededRandom(state: seed)
        return lows.enumerated().map { frame(at: Double($0) / 30, low: $1, &random) }
    }

    private func frame(at time: Double, low: Double, _ random: inout SeededRandom) -> PoseFrame {
        let h = 0.56 - descent * low
        let out = max(0, 0.29 * 0.29 - h * h / 4).squareRoot() * 0.7
        let hipHeight = onKnees ? h * 0.75 + 0.05 : h * 0.6 + 0.08
        // x across the body, y up, z from the hands towards the feet
        var body: [JointName: (Double, Double, Double)] = [.nose: (0, h + 0.02, -0.18)]
        for (sign, shoulder, elbow, wrist, hip) in [
            (-1.0, JointName.leftShoulder, JointName.leftElbow, JointName.leftWrist, JointName.leftHip),
            (1.0, .rightShoulder, .rightElbow, .rightWrist, .rightHip),
        ] {
            body[shoulder] = (0.18 * sign, h, 0)
            body[elbow] = ((0.18 + out) * sign, h / 2, out)
            body[wrist] = (0.2 * sign, 0.03, 0)
            body[hip] = (0.13 * sign, hipHeight, 0.5)
            if feet {
                body[sign < 0 ? .leftKnee : .rightKnee] = (0.12 * sign, onKnees ? 0.05 : hipHeight * 0.6 + 0.03, 0.9)
                body[sign < 0 ? .leftAnkle : .rightAnkle] = (0.1 * sign, 0.08, 1.3)
            }
        }
        let turn = side * .pi / 180, lean = tilt * .pi / 180, focal = 0.8
        var joints: [JointName: Joint] = [:]
        // Sorted: dictionary order changes between runs, and with it who gets which noise.
        for (name, p) in body.sorted(by: { "\($0.key)" < "\($1.key)" })
        where !hidden.contains(name) && !(low > 0.5 && hiddenLow.contains(name)) {
            let x = p.0 * cos(turn) + p.2 * sin(turn)
            let away = distance - p.0 * sin(turn) + p.2 * cos(turn)
            let up = p.1 - 0.12
            let depth = away * cos(lean) + up * sin(lean)
            let height = up * cos(lean) - away * sin(lean)
            guard depth > 0.05 else { continue }
            let px = 0.28 + focal * x / depth + random.jitter(noise)
            let py = 0.5 - focal * height / depth + random.jitter(noise)
            guard (0...0.5625).contains(px), (0...1).contains(py) else { continue }
            joints[name] = Joint(x: px, y: py, confidence: 0.8)
        }
        return PoseFrame(time: time, joints: joints)
    }
}

struct SeededRandom {
    var state: UInt64
    mutating func jitter(_ size: Double) -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return (Double(state >> 33) / Double(1 << 31) * 2 - 1) * size
    }
}

let wrists: Set<JointName> = [.leftWrist, .rightWrist]
let arms: Set<JointName> = wrists.union([.leftElbow, .rightElbow])

/// Ten full reps each, in placements a real person might use.
let pushupPlacements: [(String, PushupSimulator)] = [
    ("ideal, still first", .init(stillSeconds: 1)),
    ("no pause first", .init()),
    ("close, 0.8 m", .init(distance: 0.8, stillSeconds: 1)),
    ("far, 2 m", .init(distance: 2, stillSeconds: 1)),
    ("phone upright", .init(tilt: 0, stillSeconds: 1)),
    ("phone leaning 30", .init(distance: 1, tilt: 30, stillSeconds: 1)),
    ("from 45 degrees", .init(distance: 1.6, side: 45, stillSeconds: 1)),
    ("from the side", .init(distance: 1.9, side: 90, stillSeconds: 1)),
    ("wrists never seen", .init(hidden: wrists, stillSeconds: 1)),
    ("one arm hidden", .init(hidden: [.leftElbow, .leftWrist], stillSeconds: 1)),
    ("arms lost at the bottom", .init(hiddenLow: arms, stillSeconds: 1)),
    ("fast, 1 s", .init(seconds: 1, stillSeconds: 1)),
    ("slow, 4 s", .init(seconds: 4, stillSeconds: 1)),
    ("on the knees", .init(stillSeconds: 1, onKnees: true)),
    ("noisy joints", .init(noise: 0.012, stillSeconds: 1)),
]
