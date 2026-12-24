import Foundation

/// Is the phone in front of the person? From the side the shoulders are nearly on top
/// of each other: narrow next to the arms and torso, or one hides the other.
/// Only produces a hint. Counting does not depend on it.
enum Placement {
    static let minConfidence = 0.3
    /// Shoulder width as a share of what the arms and torso suggest. About 1 head-on.
    static let minFrontal = 0.45

    static func isFromTheSide(_ frame: PoseFrame) -> Bool {
        frontal(frame).map { $0 < minFrontal } ?? false
    }

    /// nil when there are no shoulders to judge by.
    static func frontal(_ frame: PoseFrame) -> Double? {
        func joint(_ name: JointName) -> Joint? {
            frame[name].flatMap { $0.confidence >= minConfidence ? $0 : nil }
        }
        func length(_ a: Joint, _ b: Joint) -> Double { hypot(a.x - b.x, a.y - b.y) }

        let left = joint(.leftShoulder), right = joint(.rightShoulder)
        guard let left, let right else { return left == nil && right == nil ? nil : 0 }
        var expected: [Double] = []
        for (shoulder, elbow, wrist, hip) in [
            (left, joint(.leftElbow), joint(.leftWrist), joint(.leftHip)),
            (right, joint(.rightElbow), joint(.rightWrist), joint(.rightHip)),
        ] {
            if let hip { expected.append(length(shoulder, hip) / 1.4) }
            if let elbow, let wrist {
                expected.append((length(shoulder, elbow) + length(elbow, wrist)) / 1.6)
            }
        }
        guard let body = expected.max(), body > 0 else { return 1 }
        return length(left, right) / body
    }
}
