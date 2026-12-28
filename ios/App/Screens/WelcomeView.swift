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
                    IconRow("alarm", "It rings when it is time to get up.")
                    IconRow("calendar", "In a meeting or at lunch? Say so, and it waits.")
                    IconRow("figure.walk", "Move a little, and it is quiet: squats, push-ups or a short walk.")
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
}

/// What the calendar is for, right before the phone asks. One button, and it leads to that question: Apple wants no other way out.
/// Whoever says no there goes on without it.
struct CalendarView: View {
    let model: AppModel
    @State private var asking = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                // With a history from another phone he may have been hidden there.
                if !model.hidesBoar {
                    BoarStage(story: .meeting, mane: model.mane, side: typeSize.isAccessibilitySize ? Size.boarSmall : Size.boar, over: Space.xl)
                        .padding(.horizontal, -Space.lg)
                }
                Text("Breaks can wait for your meetings").type(.title).accessibilityAddTraits(.isHeader)
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: Space.md) {
                    IconRow("calendar", "A break in the middle of a meeting rings when it is over.")
                    IconRow("briefcase", "Work meetings count, too, once your work calendar is in the Calendar app of this iPhone.")
                    IconRow("lock", "Only the times are read, on this phone.")
                }
                .panel()
            }
            .padding([.horizontal, .bottom], Space.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        #if DEBUG
        .defaultScrollAnchor(Demo.scrollAnchor)
        #endif
        .safeAreaInset(edge: .bottom) {
            AppButton("Continue", fill: true, loading: asking) {
                asking = true
                Task {
                    await model.setWaitsForEvents(true)
                    asking = false
                }
            }
            .padding(Space.lg)
            .background(AppColor.bg)
        }
        .screenStyle()
    }
}

/// A line of the first pages, with its picture.
private struct IconRow: View {
    let icon: String
    let text: LocalizedStringKey

    init(_ icon: String, _ text: LocalizedStringKey) { (self.icon, self.text) = (icon, text) }

    var body: some View {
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
