import Core
import Foundation
import Testing
@testable import Storage

/// An alarm that begins to ring while the app is open. The break comes up, and the alarm rings on.
extension StorageTests {
    @Test func theTimeUntilItReturnsBeginsWhenTheAlarmIsStopped() throws {
        let alarm = try slotAlarm()
        guard case .ringing(let id, let first) = try contact(alarm, after: 1) else { throw CancellationError() }
        // Half a minute later the user presses stop on the banner.
        #expect(try contact(alarm, after: 31) == .alreadyHandled(breakID: id))
        let grace = try #require(try store.renewGrace(id, now: at(31), calendar: calendar))
        #expect(grace.at == at(31 + Grace.seconds) && grace.stale == [first.id])
        let record = try #require(try store.record(id))
        #expect(record.graceUntil == grace.at && record.status == .ringing)
        // It was one alarm, answered once.
        #expect(try value("SELECT ring_count FROM breaks WHERE id = '\(id.uuidString)'") == 1)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'grace'") == 1)
    }

    @Test func aSetThatHasBegunKeepsItsOwnTime() throws {
        let alarm = try slotAlarm()
        guard case .ringing(let id, _) = try contact(alarm, after: 1) else { throw CancellationError() }
        _ = try store.startMission(id, now: at(5), calendar: calendar)
        #expect(try store.renewGrace(id, now: at(6), calendar: calendar) == nil)
        _ = try store.skipOpenBreaks(now: at(7), calendar: calendar)
        #expect(try store.renewGrace(id, now: at(8), calendar: calendar) == nil)
    }

    @Test func onlyTheAlarmOfABreakBringsOneUp() throws {
        let alarm = try slotAlarm()
        let test = try store.startTest(now: at(0))
        guard case .ringing(_, let grace) = try contact(alarm, after: 1) else { throw CancellationError() }
        #expect(try store.isForBreak(alarmID: alarm))
        #expect(try !store.isForBreak(alarmID: test.id))
        #expect(try !store.isForBreak(alarmID: grace.id))
        #expect(try !store.isForBreak(alarmID: UUID()))
    }
}
