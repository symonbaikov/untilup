import AlarmKit
import Core
import Foundation
import SwiftUI

/// Why an alarm rings. Only the words on the alert differ.
enum Ring {
    case slot, again, due, test

    var title: LocalizedStringResource {
        switch self {
        case .slot: "Break time. Up you get."
        case .due: "The wait is over. Up you get."
        case .again: "Still here. Up you get."
        case .test: "Test alarm. This is how a break rings."
        }
    }
}

/// AlarmKit, or a stand-in: the simulator refuses alarms without asking.
@MainActor
protocol AlarmBackend {
    var authorization: AlarmManager.AuthorizationState { get }
    func authorize() async throws -> AlarmManager.AuthorizationState
    func alarms() throws -> [(id: UUID, isRinging: Bool)]
    func schedule(_ id: UUID, at schedule: Alarm.Schedule, _ ring: Ring, _ sound: AlarmSound) async throws
    /// Silences it if it rings, and forgets it.
    func cancel(_ id: UUID)
    /// Silences it. A weekly alarm stays for next time.
    func stop(_ id: UUID)
    /// The language of the alarms that are set. They keep the words they were set with.
    var language: String? { get nonmutating set }
    /// The name of the sound they were set with. nil: the system's.
    var sound: String? { get nonmutating set }
}

extension AlarmBackend {
    /// The one the app speaks now.
    static var spoken: String? { Bundle.main.preferredLocalizations.first }
}

/// The only code that talks to AlarmKit.
struct SystemAlarms: AlarmBackend {
    /// Apple's shared instance, not marked Sendable in the iOS 27.3 SDK.
    private nonisolated(unsafe) let manager = AlarmManager.shared

    var language: String? {
        get { UserDefaults.standard.string(forKey: "alarmLanguage") }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: "alarmLanguage") }
    }

    var sound: String? {
        get { UserDefaults.standard.string(forKey: "alarmSound") }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: "alarmSound") }
    }

    var authorization: AlarmManager.AuthorizationState { manager.authorizationState }

    func authorize() async throws -> AlarmManager.AuthorizationState {
        try await manager.requestAuthorization()
    }

    func alarms() throws -> [(id: UUID, isRinging: Bool)] {
        try manager.alarms.map { ($0.id, $0.state == .alerting) }
    }

    func cancel(_ id: UUID) {
        try? manager.stop(id: id)
        try? manager.cancel(id: id)
    }

    func stop(_ id: UUID) {
        do { try manager.stop(id: id) } catch { EventLog.add("stop failed: \(error)") }
    }

    func schedule(_ id: UUID, at schedule: Alarm.Schedule, _ ring: Ring, _ sound: AlarmSound) async throws {
        let title = ring.title
        let open = AlarmButton(text: "Open", textColor: AlarmColor.onTint, systemImageName: "figure.walk")
        let alert: AlarmPresentation.Alert
        if #available(iOS 26.1, *) {
            alert = .init(title: title, secondaryButton: open, secondaryButtonBehavior: .custom)
        } else {
            alert = .init(
                title: title,
                stopButton: .init(text: "Stop", textColor: .white, systemImageName: "stop.fill"),
                secondaryButton: open, secondaryButtonBehavior: .custom)
        }
        _ = try await manager.schedule(
            id: id,
            configuration: .alarm(
                schedule: schedule,
                attributes: AlarmAttributes(
                    presentation: AlarmPresentation(alert: alert),
                    metadata: BreakAlarmMetadata(isRepeatRing: ring == .again),
                    tintColor: AlarmColor.tint),
                stopIntent: StopAlarmIntent(alarmID: id),
                secondaryIntent: OpenMissionIntent(alarmID: id),
                sound: sound.alert))
    }
}
