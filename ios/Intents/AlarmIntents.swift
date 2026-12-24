import AppIntents
import Foundation

struct StopAlarmIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Stop the break alarm"
    static let isDiscoverable = false

    @Parameter(title: "Alarm") var alarmID: String

    init() {}
    init(alarmID: UUID) { self.alarmID = alarmID.uuidString }

    @MainActor func perform() async throws -> some IntentResult {
        EventLog.add("StopAlarmIntent runs")
        if let id = UUID(uuidString: alarmID) {
            try await AppModel.shared().contact(id, via: "stop")
        }
        return .result()
    }
}

struct OpenMissionIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Open the break"
    static let isDiscoverable = false
    static let openAppWhenRun = true

    @Parameter(title: "Alarm") var alarmID: String

    init() {}
    init(alarmID: UUID) { self.alarmID = alarmID.uuidString }

    @MainActor func perform() async throws -> some IntentResult {
        EventLog.add("OpenMissionIntent runs")
        if let id = UUID(uuidString: alarmID) {
            let model = try AppModel.shared()
            model.service.stopRinging(id)
            try await model.contact(id, via: "open")
        }
        return .result()
    }
}
