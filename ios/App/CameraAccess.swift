import AVFoundation

/// Permission for the camera. In demo mode a pretend answer, so no system prompt appears.
@MainActor
enum CameraAccess {
    static var status: PermissionCard.Status {
        #if DEBUG
        if let demo = Demo.current { return demo.camera }
        #endif
        return switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .granted
        case .notDetermined: .needed
        default: .denied
        }
    }

    static func ask() async {
        #if DEBUG
        if Demo.current != nil { return Demo.cameraWasAsked = true }
        #endif
        _ = await AVCaptureDevice.requestAccess(for: .video)
    }
}
