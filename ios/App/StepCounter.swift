import CoreMotion
import Foundation

/// Steps as the phone counts them, or a stand-in: the simulator has none.
@MainActor
protocol StepCounter {
    var access: PermissionCard.Status { get }
    func ask() async
    /// All steps in this time, also from while the app was closed. nil when there was no
    /// answer within `seconds`, which does not mean no steps.
    func steps(in time: DateInterval, within seconds: Double) async -> Int?
    /// All steps since then, again and again. Ends when the phone does not count.
    func updates(since start: Date) -> AsyncStream<Int>
}

/// The only code that talks to the pedometer.
@MainActor
final class SystemSteps: StepCounter {
    private let pedometer = CMPedometer()

    var access: PermissionCard.Status {
        switch CMPedometer.authorizationStatus() {
        case .authorized: .granted
        case .notDetermined: CMPedometer.isStepCountingAvailable() ? .needed : .denied
        default: .denied
        }
    }

    /// There is no call that only asks. The first question about steps does.
    func ask() async {
        let (answers, answered) = AsyncStream.makeStream(of: Void.self)
        pedometer.queryPedometerData(from: .now.addingTimeInterval(-60), to: .now) { @Sendable _, error in
            if let error { EventLog.add("steps: \(error)") }
            answered.yield()
        }
        // In case the user answers and the pedometer does not.
        let watch = Task {
            while !Task.isCancelled, access == .needed { try? await Task.sleep(for: .seconds(0.5)) }
            answered.yield()
        }
        defer { watch.cancel() }
        for await _ in answers { return }
    }

    func steps(in time: DateInterval, within seconds: Double) async -> Int? {
        let (answers, first) = AsyncStream.makeStream(of: Int?.self)
        pedometer.queryPedometerData(from: time.start, to: time.end) { @Sendable data, error in
            if let error { EventLog.add("steps: \(error)") }
            first.yield(data?.numberOfSteps.intValue)
        }
        let limit = Task {
            try? await Task.sleep(for: .seconds(seconds))
            first.yield(nil)
        }
        defer { limit.cancel() }
        for await answer in answers { return answer }
        return nil
    }

    func updates(since start: Date) -> AsyncStream<Int> {
        AsyncStream { updates in
            // One for each stream, so that the end of an old one cannot stop the next. The
            // stream keeps it: updates end with the object that gives them.
            nonisolated(unsafe) let pedometer = CMPedometer()
            pedometer.startUpdates(from: start) { @Sendable data, error in
                if let data {
                    updates.yield(data.numberOfSteps.intValue)
                } else {
                    EventLog.add("steps: \(String(describing: error))")
                    updates.finish()
                }
            }
            updates.onTermination = { _ in pedometer.stopUpdates() }
        }
    }
}
