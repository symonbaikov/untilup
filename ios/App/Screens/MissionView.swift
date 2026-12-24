import Core
import SwiftUI

/// The set. The camera counts. The set survives leaving the app: reps are saved as they come.
struct MissionView: View {
    let model: AppModel
    let record: BreakRecord
    @State private var source: (any PoseSource)?
    @State private var frame: PoseFrame?
    @State private var counter: RepCounter?
    /// Reps this counter did not count: from before it started, or by hand.
    @State private var earlier = 0
    @State private var failure: CameraProblem?
    /// Counts starts of the camera.
    @State private var attempt = 0
    /// nil until the camera runs.
    @State private var lastFrame: Date?
    @State private var stalled = false
    @State private var light = LightMeter()
    /// Since when the camera runs without counting anything.
    @State private var waitingSince: Date?
    @State private var offersHand = false
    /// The user counts, the camera only shows.
    @State private var byHand = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var textSize

    private var problem: CameraProblem {
        if let failure { return failure }
        if stalled { return .stopped }
        let guidance = counter?.guidance ?? .good
        // In the dark nobody is seen, and turning the phone would not help.
        if light.isDark, [.showShoulders, .showLegs].contains(guidance) { return .lowLight }
        return .pose(guidance)
    }

    /// Between two exercises the phone has to move: say where, instead of "I can't see you".
    private var movesTo: Exercise? {
        guard
            let next = record.current, next != record.exercises.first, record.done(next) == 0,
            [.pose(.showShoulders), .pose(.getDown)].contains(problem)
        else { return nil }
        return next
    }

    var body: some View {
        ZStack {
            CameraColor.scrim
            if let camera = source as? CameraPoseSource { CameraPreview(session: camera.session) }
            SkeletonOverlay(frame: frame, tracking: !byHand && problem == .pose(.good))
        }
        .ignoresSafeArea()
        .overlay {
            VStack(spacing: Space.sm) {
                // Scrolls only when very large text does not fit.
                ScrollView {
                    VStack(spacing: Space.sm) {
                        // Large text pushes the second one out of view.
                        if textSize.isAccessibilitySize { advice }
                        counts
                        if !textSize.isAccessibilitySize { advice }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                BreakExits(model: model, record: record, onCamera: true)
            }
            .padding(Space.md)
        }
        .task(id: attempt) { await watch() }
        .task(id: scenePhase) { await noticeStalls() }
    }

    private var counts: some View {
        TimelineView(.periodic(from: .now, by: 1)) { time in
            MissionPanel(
                rows: record.exercises.map {
                    .init(exercise: $0, done: record.done($0), target: record.target($0))
                },
                graceSeconds: record.graceUntil.secondsLeft(at: time.date))
        }
    }

    @ViewBuilder private var advice: some View {
        if byHand, let exercise = record.current {
            HandCounter(exercise: exercise, hidesStreaks: model.hidesStreaks) {
                model.count(exercise, done: record.done(exercise) + 1, byHand: true)
            }
            if failure == nil, !stalled {
                AppButton("Let the camera count", kind: .onCamera, fill: true) {
                    // From what is done by now. The counter went on watching, so nobody has
                    // to stand still again.
                    earlier = record.done(exercise) - (counter?.reps ?? 0)
                    byHand = false
                    offersHand = false
                    waitingSince = .now
                }
            }
        } else {
            cameraAdvice
            if offersHand || failure != nil || stalled {
                AppButton("Count it myself", kind: .onCamera, fill: true) { byHand = true }
            }
        }
    }

    @ViewBuilder private var cameraAdvice: some View {
        if let next = movesTo {
            PlacementHint(exercise: next)
        } else {
            CameraGuidance(problem: problem)
        }
        if failure == .noPermission {
            AppButton("Open Settings", kind: .onCamera, fill: true) {
                openURL(URL(string: UIApplication.openSettingsURLString)!)
            }
        }
        if failure == .noCamera || stalled {
            AppButton("Try again", kind: .onCamera, fill: true) { attempt += 1 }
        }
    }

    private func watch() async {
        failure = nil
        stalled = false
        counter = nil
        lastFrame = nil
        light = LightMeter()
        let source = model.makePoseSource()
        self.source = source
        let frames = source.frames()
        defer { source.stop() }
        do { try await source.start() } catch {
            EventLog.add("camera: \(error)")
            failure = error as? CameraPoseSource.Failure == .denied ? .noPermission : .noCamera
            return
        }
        lastFrame = .now
        waitingSince = .now
        for await next in frames {
            lastFrame = .now
            stalled = false
            frame = next
            let wasDark = light.isDark
            light.add(next)
            if light.isDark != wasDark { EventLog.add("light \(next.light ?? 0) EV, dark: \(light.isDark)") }
            add(next)
        }
    }

    /// A call or another app can take the camera. The system gives it back by itself.
    private func noticeStalls() async {
        guard scenePhase == .active else { return }
        // Coming back to the app, the camera needs a moment.
        if lastFrame != nil { lastFrame = .now }
        if waitingSince != nil { waitingSince = .now }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            if let lastFrame, lastFrame.timeIntervalSinceNow < -3 {
                stalled = true
                frame = nil
            }
            if let waitingSince, waitingSince.timeIntervalSinceNow < -20 { offersHand = true }
        }
    }

    private func add(_ frame: PoseFrame) {
        guard let exercise = model.current?.current else { return }
        if counter?.exercise != exercise {
            counter = RepCounter(exercise)
            earlier = model.current?.done(exercise) ?? 0
        }
        let before = counter?.reps ?? 0
        counter?.add(frame)
        guard let reps = counter?.reps, reps > before, !byHand else { return }
        waitingSince = .now
        offersHand = false
        model.count(exercise, done: earlier + reps)
    }
}
