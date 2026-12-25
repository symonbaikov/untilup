import Core
import SwiftUI

/// Permissions. After the first schedule: says why before the phone asks.
struct PermissionsView: View {
    let model: AppModel
    let schedule: Schedule
    @State private var saving = false

    private var moves: Set<Move> { schedule.moves }

    /// Those that count may be refused, but they have to be answered now and not when an alarm rings.
    private var isReady: Bool {
        model.alarmAccess == .granted && !(moves.contains(.walk) && model.stepAccess == .needed)
            && !(moves != [.walk] && model.cameraAccess == .needed)
    }

    var body: some View {
        Page(title: moves.contains(.walk) && moves != [.walk] ? "Three permissions" : "Two permissions") {
            PermissionCards(model: model, moves: moves)
            AppButton("Set my alarms", fill: true, loading: saving) {
                saving = true
                Task {
                    await model.setUp(schedule)
                    saving = false
                }
            }
            .disabled(!isReady)
        }
    }
}

/// Also in Settings.
struct PermissionCards: View {
    let model: AppModel
    let moves: Set<Move>
    @Environment(\.openURL) private var openURL

    var body: some View {
        PermissionCard(
            icon: "alarm", title: "Alarms",
            why: model.alarmAccess == .denied
                ? "Alarms are off, so no break can ring. Turn them on in Settings."
                : "Needed to ring on time, even in silent mode.",
            status: model.alarmAccess
        ) { openURL.ask(model.alarmAccess) { await model.askForAlarms() } }
        if moves.contains(.walk) { StepsCard(model: model) }
        if moves != [.walk] {
            PermissionCard(
                icon: "camera", title: "Camera",
                why: model.cameraAccess == .denied
                    ? "The camera is off, so you have to count your reps yourself."
                    : "Counts your reps. Video stays on this phone.",
                status: model.cameraAccess
            ) { openURL.ask(model.cameraAccess) { await model.askForCamera() } }
        }
        Text("Keep this app visible and unlocked. If you hide it or lock it with Face ID, the phone keeps its alarms silent.")
            .type(.bodySm).foregroundStyle(AppColor.textMuted)
    }
}

/// Also during a walk, when the phone may not count.
struct StepsCard: View {
    let model: AppModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        PermissionCard(
            icon: "figure.walk", title: "Motion & Fitness",
            why: model.stepAccess == .denied
                ? "Step counting is off, so you have to say yourself when you have walked."
                : "Counts your steps. They stay on this phone.",
            status: model.stepAccess
        ) { openURL.ask(model.stepAccess) { await model.askForSteps() } }
    }
}

extension OpenURLAction {
    /// The phone shows its question only once. After that the way is through Settings.
    @MainActor fileprivate func ask(_ status: PermissionCard.Status, _ question: @escaping () async -> Void) {
        if status == .denied {
            self(URL(string: UIApplication.openSettingsURLString)!)
        } else {
            Task { await question() }
        }
    }
}
