import Core
import SwiftUI

/// A walk. The phone counts the steps, also while the app is closed.
struct WalkView: View {
    let model: AppModel
    let record: BreakRecord
    /// Or when somebody last came to this screen.
    @State private var lastStep = Date.now
    @AccessibilityFocusState private var titleFocused: Bool
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var textSize

    /// A minute is what the walk takes. Who is being counted does not need the way out.
    private func offersHand(at now: Date) -> Bool {
        now.timeIntervalSince(record.startedAt ?? now) >= 60 && now.timeIntervalSince(lastStep) >= 20
    }

    private var isRefused: Bool { model.stepAccess == .denied }
    private var refusal: some View { StepsCard(model: model).multilineTextAlignment(.leading) }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                Text("Take a walk").type(.title).accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                // Large text pushes what comes last out of view.
                if isRefused, textSize.isAccessibilitySize { refusal }
                VStack(spacing: Space.xs) {
                    Text(verbatim: "\(record.stepsDone)").type(.display).monospacedDigit()
                    Text("of \(record.stepsTarget) steps").type(.body)
                    ProgressTrack(done: record.stepsDone, total: record.stepsTarget, color: AppColor.success)
                        .accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
                GraceText(until: record.graceUntil) { "Alarm returns in \($0) s without a step" }
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
                if isRefused {
                    if !textSize.isAccessibilitySize { refusal }
                } else {
                    Text("Keep the phone on you and this screen open. The steps show up a few seconds late.")
                        .type(.body)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(Space.lg)
            .padding(.top, Space.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Space.md) {
                TimelineView(.periodic(from: .now, by: 1)) { time in
                    if offersHand(at: time.date) {
                        AppButton("I have walked", fill: true) { model.finishWalkByHand() }
                    }
                }
                BreakExits(model: model, record: record)
            }
            .padding(Space.lg)
            .background(AppColor.bg)
        }
        .screenStyle()
        .onAppear { titleFocused = true }
        .onChange(of: record.stepsDone) { before, now in
            lastStep = .now
            // Not every update: it would never stop talking.
            guard now / 25 > before / 25 else { return }
            AccessibilityNotification.Announcement(String(localized: "\(now) of \(record.stepsTarget) steps")).post()
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            lastStep = .now
            await model.countSteps()
        }
    }
}
