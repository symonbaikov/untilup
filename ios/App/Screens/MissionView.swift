import Core
import Mascot
import QuartzCore
import SwiftUI

/// The set. The camera counts. The set survives leaving the app: reps are saved as they come.
struct MissionView: View {
    let model: AppModel
    let record: BreakRecord
    @State private var source: (any PoseSource)?
    @State private var frame: PoseFrame?
    @State private var counter: SetCounter?
    /// Reps this counter did not count: from before it started, or by hand.
    @State private var earlier: [Exercise: Int] = [:]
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
    @State private var effort = Effort()
    /// The last push-ups were hard, with the boar or without him.
    @State private var gotHard = false
    /// The boar helps once in a break, when the last push-ups get hard.
    @State private var visit: SupportCard.Visit?
    @State private var hasHelped = false
    @State private var lastRep = Date.now
    @State private var sound = SetSound()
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

    /// With reps to go. Of two, the user does first what they like.
    private func left(_ record: BreakRecord) -> [Exercise] {
        record.exercises.filter { record.done($0) < record.target($0) }
    }

    /// Between two exercises the phone has to move: say where, instead of "I can't see you".
    private var movesTo: Exercise? {
        guard
            record.exercises.count > 1, left(record).count == 1, let next = left(record).first,
            record.done(next) == 0 || (counter?.doing ?? next) != next,
            [.pose(.showShoulders), .pose(.showLegs), .pose(.getDown)].contains(problem)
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
                if let visit, !byHand {
                    SupportCard(
                        visit: visit, isLast: record.target(.pushups) - record.done(.pushups) == 1,
                        low: counter?.pushup?.depth ?? 0, strain: effort.isHard ? 1 : counter?.pushup?.isDown == true ? 0.4 : 0, mane: model.mane)
                        .transition(.opacity)
                }
                BreakExits(model: model, record: record, onCamera: true)
            }
            .padding(Space.md)
            .animation(.easeOut(duration: Motion.base), value: visit == nil)
        }
        .onDisappear { [sound] in Task { await sound.stop() } }
        .task(id: visit) { await seeOff() }
        .task(id: attempt) { await watch() }
        .task(id: scenePhase) { await noticeStalls() }
    }

    private var counts: some View {
        TimelineView(.periodic(from: .now, by: 1)) { time in
            MissionPanel(
                rows: record.exercises.map {
                    .init(
                        exercise: $0, done: record.done($0), target: record.target($0),
                        isCounting: record.exercises.count > 1 && !byHand && $0 == counter?.doing && left(record).contains($0))
                },
                graceSeconds: record.graceUntil.secondsLeft(at: time.date))
        }
    }

    @ViewBuilder private var advice: some View {
        if byHand {
            HandCounter(exercises: left(record), hidesStreaks: model.hidesStreaks) {
                model.count($0, done: record.done($0) + 1, byHand: true)
            }
            if failure == nil, !stalled {
                AppButton("Let the camera count", kind: .onCamera, fill: true) {
                    // From what is done by now. The counter went on watching, so nobody has
                    // to stand still again.
                    for exercise in record.exercises { earlier[exercise] = record.done(exercise) - (counter?.reps(exercise) ?? 0) }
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
        effort = Effort()
        visit = nil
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
        guard let record = model.current, !left(record).isEmpty else { return }
        var next = counter ?? SetCounter(record.exercises)
        if counter == nil { for exercise in record.exercises { earlier[exercise] = record.done(exercise) } }
        let before = next
        next.add(frame, left: left(record))
        counter = next
        let pushup = next.pushup, wasHard = effort.isHard, rises = effort.rises.count
        effort.add(
            at: frame.time, reps: next.reps(.pushups), isDown: pushup?.isDown ?? false, risingSince: pushup?.risingSince,
            isSeen: pushup != nil && next.guidance == .good)
        if effort.rises.count > rises {
            EventLog.add("push-up \(next.reps(.pushups)): up in \(effort.rises.last!.formatted(.number.precision(.fractionLength(2)))) s, rested \(effort.rests.last?.formatted(.number.precision(.fractionLength(2))) ?? "-") s")
        }
        if effort.isHard, !wasHard { EventLog.add("hard in push-up \(next.reps(.pushups) + 1)") }
        guard !byHand else { return }
        if effort.isHard, problem == .pose(.good), Effort.isNearTheEnd(done: record.done(.pushups), of: record.target(.pushups)) {
            gotHard = true
            help()
        }
        // More of one that is done already are not needed, and do not put off the alarm.
        for exercise in left(record) where next.reps(exercise) > before.reps(exercise) {
            waitingSince = .now
            offersHand = false
            let done = earlier[exercise, default: 0] + next.reps(exercise)
            if exercise == .pushups, visit != nil {
                lastRep = .now
                // With the last one the end screen has the word.
                if done < record.target(exercise) { play("set-oink") } else { visit?.leaves = CACurrentMediaTime() }
            }
            // Only when this camera saw all of them.
            let isWhole = next.reps(.pushups) >= record.target(.pushups)
            model.count(exercise, done: done, inSpite: gotHard, seconds: isWhole ? effort.seconds : nil)
        }
    }

    /// Only when it is really hard, only near the end, and never twice.
    private func help() {
        guard !hasHelped, !model.hidesBoar else { return }
        hasHelped = true
        lastRep = .now
        visit = .init(start: CACurrentMediaTime())
        play("set-help")
    }

    private func play(_ name: String) { Task { [sound] in await sound.play(name) } }

    /// He goes when the push-ups are done, or when nothing comes any more: he does not stand there and wait.
    private func seeOff() async {
        guard let visit else { return }
        if visit.leaves == nil {
            while lastRep.timeIntervalSinceNow > -8 {
                try? await Task.sleep(for: .seconds(0.5))
                if Task.isCancelled { return }
            }
            self.visit?.leaves = CACurrentMediaTime()
        } else {
            try? await Task.sleep(for: .seconds(Support.leaves))
            if !Task.isCancelled { self.visit = nil }
        }
    }
}
