import Core
import SwiftUI

/// The ways out of a break without finishing it, from the alarm and from the set.
struct BreakExits: View {
    let model: AppModel
    let record: BreakRecord
    var onCamera = false
    /// Work is over, and this is the last one.
    var isOver = false
    @State private var asksToStop = false
    @State private var asksHowLong = false

    var body: some View {
        // Changes when the break's own time comes: from then on, leaving is a skip.
        TimelineView(.explicit([record.scheduledAt])) { _ in
            let early = record.isEarly(at: .now)
            VStack(spacing: onCamera ? Space.sm : Space.md) {
                if model.passesLeft > 0, !early {
                    AppButton(
                        "Can't right now (\(model.passesLeft) left)", kind: onCamera ? .onCamera : .secondary,
                        fill: true
                    ) { model.useMeetingPass() }
                }
                // In front of the camera there is no time to think about when.
                if !early, !onCamera, !isOver, !record.isExtra, model.alarmAccess == .granted {
                    AppButton("Postpone…", kind: .secondary, fill: true) { asksHowLong = true }
                        .holdDialog(model, isPresented: $asksHowLong, postpones: true)
                }
                if isOver {
                    AppButton("End the day", kind: .text, fill: true) { Task { await model.endDay() } }
                } else {
                    AppButton(early ? "Not now" : "Stop and skip", kind: onCamera ? .onCamera : .text, fill: true) {
                        if record.isEarly(at: .now) { model.skip() } else { asksToStop = true }
                    }
                }
            }
        }
        .stopDialog(isPresented: $asksToStop) { model.skip() }
    }
}
