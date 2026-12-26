import Mascot
import SwiftUI

/// The very first screen: what the app does, before it asks for anything.
struct WelcomeView: View {
    let model: AppModel
    @State private var goesOn = false
    @State private var picks = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                // From edge to edge: he runs in. His leaps reach up beside the button, so that the last lines are seen, too.
                BoarStage(story: .dash, side: Size.boar, headroom: 0, over: Space.xxl)
                    .padding(.horizontal, -Space.lg)
                Text("An alarm for your breaks").type(.title).accessibilityAddTraits(.isHeader)
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: Space.md) {
                    row("alarm", "It rings when it is time to get up.")
                    row("calendar", "In a meeting? Say so, and it waits.")
                    row("figure.walk", "Move a little, and it is quiet: squats, push-ups or a short walk.")
                }
                .panel()
                PrivacyPanel()
                // The bar does not grow with the text.
                if typeSize.isAccessibilitySize { restore.buttonStyle(AppButtonStyle(kind: .secondary, fill: true)) }
            }
            .padding([.horizontal, .bottom], Space.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        #if DEBUG
        .defaultScrollAnchor(Demo.scrollAnchor)
        #endif
        .safeAreaInset(edge: .bottom) {
            AppButton("Get started", fill: true) { goesOn = true }
                .padding(Space.lg)
                .background(AppColor.bg)
        }
        // For few. At the top it takes nothing from the text, and is seen in every language.
        .toolbar {
            if !typeSize.isAccessibilitySize { ToolbarItem(placement: .topBarTrailing) { restore } }
        }
        .screenStyle()
        // With a schedule from the copy the app goes on to Today, which asks for the alarms.
        .restoresHistory(isPresented: $picks, model: model)
        .navigationDestination(isPresented: $goesOn) { ScheduleView(model: model) }
    }

    private var restore: some View { Button("Restore from a copy") { picks = true } }

    private func row(_ icon: String, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
            RowIcon(name: icon).foregroundStyle(AppColor.accentInk)
            Text(text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Once, after the first setup. A real break, begun early: so the first alarm is not the first time.
struct PracticeView: View {
    let model: AppModel
    @State private var starting = false

    var body: some View {
        Page(title: "Your alarms are set") {
            Text("Want to try a break now? Then you know what to do when it rings. If you stop halfway, nothing is lost.")
            AppButton("Try a break", fill: true, loading: starting) {
                starting = true
                Task { await model.practise() }
            }
            AppButton("Later", kind: .text, fill: true) { model.leavePractice() }
                .disabled(starting)
        }
    }
}
