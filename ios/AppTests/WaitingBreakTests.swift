import Core
import Foundation
import GRDB
import Storage
import Testing
@testable import Breaks

/// One after the other: each has a time zone of its own.
@Suite(.serialized) enum InOrder {}

/// What happened on a phone on 1 January 2027: the break of 16:00 rang, and the alarm came back after 90 s. At 16:08 the
/// user pressed "Open", and saw 11 minutes until the next break.
extension InOrder { @MainActor @Suite struct WaitingBreakTests {
    let store: BreakStore
    let ringer = Ringer()
    let model: AppModel
    /// Eight minutes ago, on a whole minute.
    let due: Date
    var alarm: UUID!

    init() async throws {
        // Noon wherever this runs, so that the day is long enough on both sides.
        NSTimeZone.default = TimeZone(secondsFromGMT: (12 - Int(Date.now.timeIntervalSince1970) / 3600 % 24) * 3600)!
        store = try BreakStore(DatabaseQueue())
        let service = AlarmService(store: store, backend: ringer)
        let calendar = Calendar.current
        due = Date(timeIntervalSince1970: (Date.now.timeIntervalSince1970 / 60).rounded(.down) * 60 - 480)
        let start = calendar.component(.hour, from: due) * 60 + calendar.component(.minute, from: due)
        let schedule = Schedule(workDays: .everyDay, startMinute: start, endMinute: start + 120, interval: 20)
        for slot in try store.save(schedule, system: [], now: due.addingTimeInterval(-3600)).add {
            ringer.set[slot.id] = .weekly(minute: slot.minute, days: Set(1...7))
            if slot.minute == start { alarm = slot.id }
        }
        model = AppModel(store: store, service: service, calendar: NoMeetings(), steps: NoSteps())
    }

    /// Somebody stops it after 25 s and does not come, so it returns and rings on.
    private func stopAndStayAway() throws -> UUID {
        guard case .ringing(_, let grace) = try store.recordContact(alarmID: alarm, now: due.addingTimeInterval(25)) else { throw CancellationError() }
        ringer.set[grace.id] = .once(grace.at)
        ringer.loud = [grace.id]
        return grace.id
    }

    private func isOnScreen(_ line: Int = #line) {
        #expect(model.current?.scheduledAt == due, "line \(line)")
        #expect(model.step == .alarm, "line \(line)")
        #expect(model.today.upcoming.isEmpty, "a countdown while a break waits, line \(line)")
    }

    @Test func theAppLooksBeforeTheButtonIsHeard() async throws {
        let returned = try stopAndStayAway()
        // The button stops the alarm first.
        ringer.stop(returned)
        await model.activate()
        try await model.contact(returned, via: "open")
        isOnScreen()
    }

    @Test func theButtonIsHeardFirst() async throws {
        let returned = try stopAndStayAway()
        ringer.stop(returned)
        try await model.contact(returned, via: "open")
        await model.activate()
        isOnScreen()
    }

    @Test func theTimerOfTheScreenWakesUpFirst() async throws {
        let returned = try stopAndStayAway()
        await model.reconcile()
        try await model.contact(returned, via: "open")
        isOnScreen()
    }

    @Test func nobodyHearsTheButton() async throws {
        _ = try stopAndStayAway()
        ringer.loud = []
        await model.activate()
        isOnScreen()
    }

    /// It rang, and nothing was touched until the icon of the app.
    @Test func theIconLeadsToTheBreakToo() async throws {
        await model.activate()
        isOnScreen()
    }
} }
