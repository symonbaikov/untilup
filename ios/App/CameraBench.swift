#if DEBUG
import AVFoundation
import Core
import SwiftUI

/// Debug bench: live count and frame rate. Nothing is kept.
struct CameraBench: View {
    @State private var counter: RepCounter
    @State private var source = CameraPoseSource()
    @State private var frame: PoseFrame?
    @State private var fps = 0.0
    @State private var error: String?

    init(_ exercise: Exercise) { _counter = State(initialValue: RepCounter(exercise)) }

    var body: some View {
        ZStack(alignment: .bottom) {
            CameraPreview(session: source.session).ignoresSafeArea()
            JointDots(frame: frame).ignoresSafeArea()
            VStack {
                if let error { Text(error) }
                Text("\(counter.reps)").font(.largeTitle.bold()).accessibilityLabel("\(counter.reps) reps")
                Text(hint).multilineTextAlignment(.center)
                ProgressView(value: min(counter.depth, 1)).accessibilityLabel("Depth")
                Text("depth \(counter.depth, format: .number.precision(.fractionLength(2))), \(Int(fps)) fps, light \(frame?.light ?? 0, format: .number.precision(.fractionLength(1)))")
                Button("Start again") { counter = RepCounter(counter.exercise) }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: 16))
            .padding()
        }
        .task {
            UIApplication.shared.isIdleTimerDisabled = true
            defer {
                UIApplication.shared.isIdleTimerDisabled = false
                source.stop()
            }
            let frames = source.frames()
            do { try await source.start() } catch {
                self.error = error.localizedDescription
                return
            }
            for await next in frames {
                if let last = frame?.time, next.time > last {
                    fps += 0.1 * (1 / (next.time - last) - fps)
                }
                frame = next
                counter.add(next)
            }
        }
    }

    private var hint: LocalizedStringResource {
        if frame == nil { return counter.exercise.placement }
        return CameraProblem.pose(counter.guidance).message ?? (counter.isDown ? "Now go up" : "Go down")
    }
}

/// Same aspect-fill mapping as the preview layer, for a 9:16 frame.
private struct JointDots: View {
    let frame: PoseFrame?

    var body: some View {
        Canvas { context, size in
            guard let frame else { return }
            let height = max(size.height, size.width * 16 / 9)
            let left = (size.width - height * 9 / 16) / 2
            let top = (size.height - height) / 2
            for joint in frame.joints.values where joint.confidence >= 0.3 {
                let dot = CGRect(
                    x: left + joint.x * height - 5, y: top + joint.y * height - 5, width: 10, height: 10)
                context.fill(Path(ellipseIn: dot), with: .color(AppColor.accent))
            }
        }
        .accessibilityHidden(true)
    }
}
#endif
