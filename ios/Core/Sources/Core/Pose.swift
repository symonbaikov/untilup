import Foundation

public enum JointName: String, CaseIterable, Codable, Sendable {
    case leftShoulder, rightShoulder, leftElbow, rightElbow, leftWrist, rightWrist
    case nose
    case leftHip, rightHip, leftKnee, rightKnee, leftAnkle, rightAnkle
}

/// Position in units of image height, so x and y have the same scale.
/// Origin top left, y grows downwards. Already mirrored by the source.
public struct Joint: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var confidence: Double

    public init(x: Double, y: Double, confidence: Double) {
        self.x = x
        self.y = y
        self.confidence = confidence
    }
}

/// Codable so a sequence of frames can be recorded and replayed in tests.
/// Joints only, never an image.
public struct PoseFrame: Codable, Sendable {
    public var time: Double
    public var joints: [String: Joint]
    /// How far the picture is from the brightness the camera aims for, in EV. nil when not known.
    public var light: Double?

    public init(time: Double, joints: [JointName: Joint], light: Double? = nil) {
        self.time = time
        self.light = light
        self.joints = Dictionary(uniqueKeysWithValues: joints.map { ($0.key.rawValue, $0.value) })
    }

    public subscript(name: JointName) -> Joint? { joints[name.rawValue] }
}

/// Anything that yields poses: the camera, or a recording.
public protocol PoseSource: Sendable {
    /// Ask for this before `start`, so no frame is lost.
    func frames() -> AsyncStream<PoseFrame>
    func start() async throws
    func stop()
}
