import Mascot
import SwiftUI

/// The very first screen: what the app does, before it asks for anything.
struct WelcomeView: View {
    let model: AppModel
    @State private var goesOn = false

    var body: some View {
        ScrollView {
            VStack(spacing: Space.lg) {
                // From edge to edge: he runs in.
                BoarStage(story: .dash, side: Size.boar)
                    .padding(.horizontal, -Space.lg)
                Text("An alarm for your breaks").type(.title).accessibilityAddTraits(.isHeader)
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: Space.md) {
                    row("alarm", "It rings when it is time to get up.")
                    row("calendar", "In a meeting? Say so, and it waits. Or let it read your calendar, in Settings.")
                    row("figure.walk", "Move a little, and it is quiet: squats, push-ups or a short walk.")
                }
                .panel()
                Text("No account. The camera only counts. Nothing is recorded, and nothing leaves this phone.")
                    .type(.bodySm).foregroundStyle(AppColor.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Space.lg)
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
        .screenStyle()
        .navigationDestination(isPresented: $goesOn) { ScheduleView(model: model) }
    }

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
