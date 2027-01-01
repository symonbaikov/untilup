import Core
import Foundation
import Testing
@testable import Storage

/// After a late break the next one comes a full interval later. 9:40, 10:00, 10:20 and 10:40, work ends at 11:00;
/// `slot` is 10:00.
extension StorageTests {
    private func late(_ alarm: UUID, answered: Double, done: Double) throws -> [UUID] {
        guard case .ringing(let id, _) = try contact(alarm, after: answered) else { Issue.record("no break"); return [] }
        guard case .completed(let cancel) = try store.saveReps(id, .squats, done: 10, now: at(done), calendar: calendar)
        else { Issue.record("not done"); return [] }
        return cancel
    }

    @Test func aLateBreakMovesTheRestOfTheDay() throws {
        // Rang at 10:00, answered at 10:05, done at 10:06.
        _ = try late(slotAlarm(), answered: 300, done: 360)
        #expect(try day(361).upcoming == [at(1560), at(2760)])  // 10:26 and 10:46
        #expect(try day(361).slots == 4)
        #expect(try store.needsRepair(now: at(361), calendar: calendar))
        let change = try repair(361)
        #expect(change.due.map(\.at) == [at(1560), at(2760)])
        // Nobody waited for a meeting: the alarm says what it always says.
        #expect(change.due.map(\.isMoved) == [true, true])
        // Today neither 10:20 nor 10:40, next week both.
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127 & ~tuesday, 640: 127 & ~tuesday])
        #expect(try !store.needsRepair(now: at(362), calendar: calendar))
        // The next one, on time: the times stay.
        _ = try late(dueAlarm(), answered: 1570, done: 1600)
        try repair(1601)
        #expect(try day(1601).upcoming == [at(2760)])
        try store.recordMissedSlots(rings: false, now: at(3600), calendar: calendar)
        #expect(try statuses() == ["missed", "completed", "completed", "missed"])
        // Tomorrow is a day like any other.
        try repair(4000)
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
        #expect(try day(86400 - 7200).upcoming == [580, 600, 620, 640].map { at(86400 + Double($0 - 600) * 60) })
    }

    @Test func twoMinutesAreNotLate() throws {
        _ = try late(slotAlarm(), answered: 60, done: 120)
        #expect(try day(121).upcoming == [at(1200), at(2400)])
        #expect(try !store.needsRepair(now: at(121), calendar: calendar))
    }

    @Test func lateAgainMovesAgainAndWhatNoLongerFitsIsNotMissed() throws {
        _ = try late(slotAlarm(), answered: 300, done: 360)
        try repair(361)
        let last = try #require(try UUID(uuidString: value("SELECT id FROM alarm_registrations WHERE kind = 'due' ORDER BY fire_at DESC") ?? ""))
        // 10:26, done at 10:41: the next would be at 11:01, after work.
        let cancel = try late(dueAlarm(), answered: 2300, done: 2460)
        #expect(cancel.contains(last), "the alarm for 10:46 is still set")
        try repair(2461)
        #expect(try day(2461).upcoming.isEmpty)
        #expect(try day(2461).slots == 3)
        try store.recordMissedSlots(rings: false, now: at(9000), calendar: calendar)
        #expect(try statuses() == ["missed", "completed", "completed"])
    }

    @Test func aSkippedOneMovesTheRestToo() throws {
        guard case .ringing = try contact(slotAlarm(), after: 300) else { Issue.record("no break"); return }
        _ = try store.skipOpenBreaks(now: at(360), calendar: calendar)
        #expect(try day(361).upcoming == [at(1560), at(2760)])
    }

    @Test func aPassMovesTheRestToo() throws {
        guard case .ringing(let id, _) = try contact(slotAlarm(), after: 300) else { Issue.record("no break"); return }
        #expect(try store.useMeetingPass(id, now: at(360), calendar: calendar) != nil)
        #expect(try day(361).upcoming == [at(1560), at(2760)])
    }

    @Test func anExtraOneMovesNothing() throws {
        _ = try slotAlarm()
        try store.recordMissedSlots(rings: false, now: at(3600), calendar: calendar)
        let extra = try begin(3700)
        try finishSet(extra, at: 4200)
        #expect(try value("SELECT count(*) FROM shifts") == 0)
    }

    /// The steps of the 10:00 walk are read at 10:25. When it was done nobody knows, and what was due since then is no break.
    @Test func stepsReadLongAfterwardsMoveTheRest() throws {
        var walk = schedule
        walk.mission = .walk
        _ = try store.save(walk, system: [], now: at(-7200), calendar: calendar)
        guard case .ringing(let id, _) = try contact(slotAlarmAgain(600), after: 5) else { Issue.record("no break"); return }
        _ = try store.saveSteps(id, steps: 100, now: at(1500), calendar: calendar)
        #expect(try day(1501).upcoming == [at(2700)])
        try store.recordMissedSlots(rings: false, now: at(1501), calendar: calendar)
        #expect(try statuses() == ["missed", "completed", "scheduled"])
    }

    @Test func otherHoursAndTimeOffBeginAnew() throws {
        _ = try late(slotAlarm(), answered: 300, done: 360)
        try repair(361)
        // Another number of reps leaves the times alone.
        try change(at: 400) { $0.squatReps = 5 }
        #expect(try day(401).upcoming == [at(1560), at(2760)])
        try change(at: 500) { $0.enabled = false }
        #expect(try day(501).upcoming.isEmpty)
        #expect(try value("SELECT count(*) FROM alarm_registrations") == 0)
        try change(at: 600) { $0.enabled = true }
        #expect(try day(601).upcoming == [at(1200), at(2400)])
    }

    /// 10:26 and 10:46 wait for a meeting from 10:20 to 10:50 as others do.
    @Test func aMeetingHoldsMovedBreaksToo() throws {
        _ = try late(slotAlarm(), answered: 300, done: 360)
        try sync([(1200, 3000)], at: 361)
        try repair(362)
        #expect(try day(363).upcoming == [at(3000)])
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'due'") == 1)
        try store.recordMissedSlots(rings: false, now: at(2990), calendar: calendar)
        #expect(try statuses() == ["missed", "completed", "scheduled"])
    }

    @Test func aMovedBreakCanBeTakenEarlyAndGivenBack() throws {
        _ = try late(slotAlarm(), answered: 300, done: 360)
        try repair(361)
        let id = try begin(1000)
        #expect(try store.record(id)?.scheduledAt == at(1560))
        _ = try store.skipOpenBreaks(now: at(1010), calendar: calendar)
        try repair(1011)
        #expect(try day(1012).upcoming == [at(1560), at(2760)])
        #expect(try store.missingAlarms(system: store.registeredAlarmIDs(), now: at(1012), calendar: calendar) == 0)
    }
}
