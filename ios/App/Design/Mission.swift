import Core
import SwiftUI

extension Exercise {
    var title: LocalizedStringKey {
        switch self {
        case .squats: "Squats"
        case .pushups: "Push-ups"
        }
    }
}

extension View {
    /// Over the live camera, so it always carries its own scrim.
    fileprivate func cameraPanel(radius: CGFloat) -> some View {
        foregroundStyle(CameraColor.text)
            .panel(CameraColor.scrim.opacity(CameraColor.scrimAlpha), radius: radius)
    }
}

struct MissionPanel: View {
    struct Row {
        let exercise: Exercise
        let done: Int
        let target: Int
        /// Marked when there are two: the one the camera sees.
        var isCounting = false
    }

    let rows: [Row]
    let graceSeconds: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            ForEach(rows, id: \.exercise) { MissionRow(row: $0) }
            // Not announced: a value that changes every second would never stop talking.
            Text("Alarm returns in \(graceSeconds) s without a rep")
                .type(.bodySm).monospacedDigit().foregroundStyle(CameraColor.textMuted)
            ProgressTrack(
                done: graceSeconds, total: Int(Grace.seconds), color: CameraColor.textMuted,
                track: CameraColor.textMuted.opacity(0.3)
            )
            .accessibilityHidden(true)
        }
        .cameraPanel(radius: Radius.lg)
    }
}

private struct MissionRow: View {
    let row: MissionPanel.Row
    @Environment(\.dynamicTypeSize) private var textSize

    private var name: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(row.exercise.title).type(row.isCounting ? .bodyStrong : .body)
            if row.isCounting { Text("Counting now").type(.bodySm).foregroundStyle(CameraColor.track) }
        }
    }
    private var count: some View {
        Text("\(row.done) of \(row.target)").type(.number, control: true).monospacedDigit()
    }

    var body: some View {
        VStack(spacing: Space.xxs) {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    name
                    count
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack {
                    name
                    Spacer()
                    count
                }
            }
            ProgressTrack(
                done: row.done, total: row.target, color: CameraColor.track,
                track: CameraColor.textMuted.opacity(0.3)
            )
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .onChange(of: row.done) { _, done in
            AccessibilityNotification.Announcement(String(localized: "\(done) of \(row.target)")).post()
        }
    }
}

extension Exercise {
    /// Said before the set starts, on the alarm screen.
    var placement: LocalizedStringResource {
        switch self {
        case .squats: "Stand the phone in front of you, not to the side. All of you should be in view."
        case .pushups: "Stand the phone on the floor in front of your head, not to the side."
        }
    }
}

/// Between two exercises, over the camera.
struct PlacementHint: View {
    let exercise: Exercise

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text("Next: \(Text(exercise.title))").type(.bodyStrong)
            Text(exercise.placement).type(.bodySm)
        }
        .cameraPanel(radius: Radius.md)
        .accessibilityElement(children: .combine)
        .onAppear {
            AccessibilityNotification.Announcement(String(localized: exercise.placement)).post()
        }
    }
}

/// Instead of the camera's advice: one tap a rep.
struct HandCounter: View {
    let exercises: [Exercise]
    var hidesStreaks = false
    let onRep: (Exercise) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("You are counting").type(.bodyStrong)
            Text(hidesStreaks
                ? "Tap after every rep. These reps finish the break and count for your day, but not for all-time reps and rep medals."
                : "Tap after every rep. These reps finish the break and count for your day, but not for the rep streak, all-time reps and rep medals.")
                .type(.bodySm)
        }
        .cameraPanel(radius: Radius.md)
        .accessibilityElement(children: .combine)
        ForEach(exercises, id: \.self) { exercise in
            AppButton(exercise == .squats ? "Squat done" : "Push-up done", fill: true) { onRep(exercise) }
        }
    }
}

enum CameraProblem: Hashable {
    case noPermission, noCamera, stopped, lowLight
    case pose(Guidance)

    var message: LocalizedStringResource? {
        switch self {
        case .noPermission: "Camera access is off. Allow it to count reps."
        case .noCamera: "The camera did not start. Close other apps that use it and try again."
        case .stopped: "The camera stopped. A call or another app may be using it."
        case .lowLight: "Too dark to count. Turn on a light."
        case .pose(.good): nil
        case .pose(.showShoulders): "I can't see you. Turn the phone until your head and shoulders show."
        case .pose(.showLegs): "I can't see your legs. Turn the phone or step back until your feet show."
        case .pose(.standStill): "Stand still for a second."
        case .pose(.getDown): "Get into the push-up position."
        case .pose(.moveBack): "Too close. Move the phone further away."
        case .pose(.faceCamera): "Put the phone straight in front of you. I need both shoulders to count."
        }
    }

    var icon: String {
        switch self {
        case .noPermission, .noCamera, .stopped: "camera"
        case .lowLight: "lightbulb"
        case .pose(.standStill), .pose(.getDown), .pose(.good): "figure.stand"
        case .pose: "viewfinder"
        }
    }
}

/// Nothing to say, nothing shown.
struct CameraGuidance: View {
    let problem: CameraProblem
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if let message = problem.message {
            HStack(spacing: Space.sm) {
                // Large text needs the whole width.
                if !textSize.isAccessibilitySize { RowIcon(name: problem.icon) }
                Text(message)
            }
            .type(.body)
            .cameraPanel(radius: Radius.md)
            .accessibilityElement(children: .combine)
            .onChange(of: problem, initial: true) {
                AccessibilityNotification.Announcement(String(localized: message)).post()
            }
        }
    }
}

/// The end of a set is hard: the boar does it along, on the upper edge of a line of words.
struct SupportCard: View {
    struct Visit: Equatable {
        /// On the clock of the screen.
        let start: Double
        var leaves: Double?
    }

    let visit: Visit
    let isLast: Bool
    let low: Double
    let strain: Double
    let mane: Double
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 0) {
            // Large text needs the room.
            if !textSize.isAccessibilitySize {
                BoarSupport(low: low, strain: strain, mane: mane, start: visit.start, leaves: visit.leaves)
                    .padding(.horizontal, -Space.md)
                    .padding(.bottom, -Boar.sole * Size.boarSmall / Boar.square)
                    .zIndex(1)
            }
            Text(isLast ? "Last one. You've got this." : "Almost there. You've got this.")
                .type(.bodyStrong)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .cameraPanel(radius: Radius.md)
        }
    }
}

/// Lines up with an aspect-fill preview of the same 9:16 frame. Decorative:
/// `CameraGuidance` says the same in words.
struct SkeletonOverlay: View {
    let frame: PoseFrame?
    let tracking: Bool

    private static let bones: [(JointName, JointName)] = [
        (.leftShoulder, .rightShoulder), (.leftHip, .rightHip),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.leftShoulder, .leftHip), (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightShoulder, .rightHip), (.rightHip, .rightKnee), (.rightKnee, .rightAnkle),
    ]

    var body: some View {
        Canvas { context, size in
            guard let frame else { return }
            let height = max(size.height, size.width * 16 / 9)
            func point(_ name: JointName) -> CGPoint? {
                guard let joint = frame[name], joint.confidence >= 0.3 else { return nil }
                return CGPoint(
                    x: (size.width - height * 9 / 16) / 2 + joint.x * height,
                    y: (size.height - height) / 2 + joint.y * height)
            }
            var lines = Path(), dots = Path(), dotEdges = Path()
            for (a, b) in Self.bones {
                guard let a = point(a), let b = point(b) else { continue }
                lines.move(to: a)
                lines.addLine(to: b)
            }
            for name in JointName.allCases where name != .nose {
                guard let p = point(name) else { continue }
                dots.addEllipse(in: CGRect(origin: p, size: .zero).insetBy(dx: -Size.joint, dy: -Size.joint))
                let edge = Size.joint + Stroke.strong
                dotEdges.addEllipse(in: CGRect(origin: p, size: .zero).insetBy(dx: -edge, dy: -edge))
            }
            // A dark edge keeps the figure visible against a bright wall.
            let color = tracking ? CameraColor.track : CameraColor.textMuted.opacity(0.5)
            func line(_ width: CGFloat) -> StrokeStyle { StrokeStyle(lineWidth: width, lineCap: .round) }
            context.stroke(lines, with: .color(CameraColor.scrim), style: line(Size.bone + Stroke.strong * 2))
            context.fill(dotEdges, with: .color(CameraColor.scrim))
            context.stroke(lines, with: .color(color), style: line(Size.bone))
            context.fill(dots, with: .color(color))
        }
        .accessibilityHidden(true)
    }
}
