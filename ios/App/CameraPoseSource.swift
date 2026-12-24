@preconcurrency import AVFoundation
import Core
import Vision

/// Front camera -> Vision -> joints. Frames are analysed and dropped, never saved.
final class CameraPoseSource: NSObject, PoseSource, AVCaptureVideoDataOutputSampleBufferDelegate,
    @unchecked Sendable
{
    enum Failure: LocalizedError {
        case denied, noCamera
        var errorDescription: String? {
            switch self {
            case .denied: "Camera access is off. Turn it on in Settings."
            case .noCamera: "No front camera here. Use a real iPhone."
            }
        }
    }

    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "pose")  // guards everything below
    private let request = VNDetectHumanBodyPoseRequest()
    private var continuation: AsyncStream<PoseFrame>.Continuation?
    private var camera: AVCaptureDevice?

    private static let names: [(JointName, VNHumanBodyPoseObservation.JointName)] = [
        (.nose, .nose),
        (.leftShoulder, .leftShoulder), (.rightShoulder, .rightShoulder),
        (.leftElbow, .leftElbow), (.rightElbow, .rightElbow),
        (.leftWrist, .leftWrist), (.rightWrist, .rightWrist),
        (.leftHip, .leftHip), (.rightHip, .rightHip),
        (.leftKnee, .leftKnee), (.rightKnee, .rightKnee),
        (.leftAnkle, .leftAnkle), (.rightAnkle, .rightAnkle),
    ]

    func start() async throws {
        guard await AVCaptureDevice.requestAccess(for: .video) else { throw Failure.denied }
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            queue.async { done.resume(with: Result { try self.configure() }) }
        }
    }

    func stop() {
        queue.async {
            self.session.stopRunning()
            self.continuation?.finish()
        }
    }

    func frames() -> AsyncStream<PoseFrame> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            queue.async { self.continuation = continuation }
        }
    }

    private func configure() throws {
        guard let camera = AVCaptureDevice.default(
            .builtInWideAngleCamera, for: .video, position: .front)
        else { throw Failure.noCamera }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .hd1280x720
        let input = try AVCaptureDeviceInput(device: camera)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        guard session.canAddInput(input), session.canAddOutput(output) else { throw Failure.noCamera }
        session.addInput(input)
        session.addOutput(output)
        // Upright and mirrored once, here. Nothing downstream mirrors again.
        if let connection = output.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
        }
        self.camera = camera
        queue.async { self.session.startRunning() }
    }

    func captureOutput(
        _ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection
    ) {
        guard let image = CMSampleBufferGetImageBuffer(buffer) else { return }
        let aspect = Double(CVPixelBufferGetWidth(image)) / Double(CVPixelBufferGetHeight(image))
        try? VNImageRequestHandler(cmSampleBuffer: buffer, orientation: .up).perform([request])
        var joints: [JointName: Core.Joint] = [:]
        if let points = try? request.results?.first?.recognizedPoints(.all) {
            for (ours, theirs) in Self.names {
                guard let p = points[theirs], p.confidence > 0 else { continue }
                joints[ours] = Core.Joint(
                    x: p.location.x * aspect, y: 1 - p.location.y, confidence: Double(p.confidence))
            }
        }
        continuation?.yield(PoseFrame(
            time: CMSampleBufferGetPresentationTimeStamp(buffer).seconds, joints: joints,
            light: camera.map { Double($0.exposureTargetOffset) }))
    }
}
