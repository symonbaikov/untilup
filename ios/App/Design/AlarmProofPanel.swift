import Storage
import SwiftUI

/// Reasons to trust the alarms, and a way to hear one.
struct AlarmProofPanel: View {
    let proof: AlarmProof
    /// nil while alarms are not allowed.
    var onTest: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Will it ring?").type(.titleSm).accessibilityAddTraits(.isHeader)
            fact("Next alarm", proof.next.map(Self.time) ?? Text("None set"))
            fact(
                "Last one you answered",
                proof.lastAnswer.map { proof.lastWasTest ? Text("\(Self.time($0)), a test") : Self.time($0) }
                    ?? Text("None yet"))
            TimelineView(.periodic(from: .now, by: 1)) { now in
                VStack(alignment: .leading, spacing: Space.sm) {
                    if let test = proof.test { status(test, now: now.date) }
                    if let onTest, (proof.test ?? .distantPast) < now.date {
                        AppButton("Ring in one minute", kind: .secondary, action: onTest)
                    }
                }
            }
        }
        .panel()
    }

    private func fact(_ name: LocalizedStringKey, _ value: Text) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).type(.bodySm).foregroundStyle(AppColor.textMuted)
            value.type(.bodyStrong)
        }
        .accessibilityElement(children: .combine)
    }

    private static func time(_ date: Date) -> Text {
        Text(date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }

    @ViewBuilder private func status(_ test: Date, now: Date) -> some View {
        let time = test.formatted(date: .omitted, time: .shortened)
        if test > now {
            Text("A test alarm rings at \(time). Lock the phone and wait. It asks for no exercise.").type(.bodySm)
        } else if now.timeIntervalSince(test) > 60 {
            Text("Nobody answered the test alarm of \(time). If you heard nothing, check the permissions below.")
                .type(.bodySm)
        } else {
            Text("It should be ringing now.").type(.bodySm)
        }
    }
}
