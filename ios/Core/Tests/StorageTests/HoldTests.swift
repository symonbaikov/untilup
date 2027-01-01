import Core
import Foundation
import Testing
@testable import Storage

/// 9:40, 10:00, 10:20 and 10:40; `slot` is 10:00.
extension StorageTests {
    func hold(_ minutes: Int, at seconds: Double) throws -> Hold? {
        try forgetTheFirst(seconds)
        let hold = try store.beginHold(minutes: minutes, now: at(seconds), calendar: calendar)
        try repair(seconds)
        return hold
    }

    func dueAlarm() throws -> UUID {
        try #require(UUID(uuidString: value("SELECT id FROM alarm_registrations WHERE kind = 'due'") ?? ""))
    }

    func finishSet(_ id: UUID, at seconds: Double) throws {
        _ = try store.saveReps(id, .squats, done: 10, now: at(seconds), calendar: calendar)
    }

    @Test func aHoldSilencesItsBreaksAndLeavesOneAtTheEnd() throws {
        _ = try slotAlarm()
        // 9:55:10 for 30 minutes: 10:00 and 10:20 are held, one is due at 10:26.
        let end = at(1560)
        #expect(try hold(30, at: -290) == Hold(until: end, hasBreak: true, isFromCalendar: false))
        #expect(try ringDays() == [580: 127, 600: 127 & ~tuesday, 620: 127 & ~tuesday, 640: 127])
        #expect(try day(-280).upcoming == [end, at(2400)])
        #expect(try day(-280).slots == 3)
        #expect(try !store.needsRepair(now: at(-280), calendar: calendar))
        #expect(try store.missingAlarms(system: store.registeredAlarmIDs(), now: at(-280), calendar: calendar) == 0)
        #expect(try store.missingAlarms(system: [], now: at(-280), calendar: calendar) == 5)
        #expect(try store.beginEarly(now: at(0), calendar: calendar) == nil)
        #expect(try store.beginHold(minutes: 90, now: at(0), calendar: calendar) == nil)

        // Nobody is told off for the held ones.
        try store.recordMissedSlots(rings: false, now: at(1500), calendar: calendar)
        #expect(try statuses() == ["missed", "scheduled"])  // 9:40, and the one to come
        guard case .ringing(let id, _) = try contact(dueAlarm(), after: 1565)
        else { Issue.record("no break"); return }
        #expect(try store.record(id)?.isEarly(at: at(1565)) == false)
        try finishSet(id, at: 1600)
        try repair(1601)
        #expect(try day(1601).slots == 3)
        #expect(try day(1601).completed == 1)
        #expect(try day(1601).hold == nil)
        // The next one a full interval later, so 10:40 does not ring.
        #expect(try day(1601).upcoming == [at(2820)])
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127 & ~tuesday])
    }

    @Test func aHoldWithoutABreakInItAsksForNothing() throws {
        _ = try slotAlarm()
        var hours = schedule
        hours.startMinute = 620
        hours.interval = 60  // only 10:20
        _ = try store.save(hours, system: store.registeredAlarmIDs(), now: at(-3000), calendar: calendar)
        #expect(try hold(30, at: -2400) == Hold(until: at(-600), hasBreak: false, isFromCalendar: false))
        #expect(try value("SELECT count(*) FROM breaks") == 0)
        #expect(try ringDays() == [620: 127])
        #expect(try store.endHold(now: at(-2000), calendar: calendar) == nil)
        #expect(try day(-1999).hold == nil)
    }

    @Test func theNextBreakIsNotRightAfterTheOneThatWaited() throws {
        _ = try slotAlarm()
        // Ends at 10:33. 10:40 is only seven minutes later.
        #expect(try hold(30, at: 180)?.until == at(1980))
        #expect(try day(181).upcoming == [at(1980)])
        #expect(try ringDays()[640] == 127 & ~tuesday)
    }

    @Test func aHoldThatEndsOnASlotRingsOnce() throws {
        _ = try slotAlarm()
        #expect(try hold(30, at: -600)?.until == at(1200))
        #expect(try day(-599).upcoming == [at(1200), at(2400)])
        #expect(try ringDays()[620] == 127 & ~tuesday)
    }

    @Test func endingEarlyBringsBackWhatWasNotHeldYet() throws {
        _ = try slotAlarm()
        try forgetTheFirst(-290)
        let before = try day(-290)
        _ = try hold(60, at: -290)
        #expect(try store.endHold(now: at(-100), calendar: calendar) == nil)
        try repair(-99)
        #expect(try day(-99) == before)
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
    }

    @Test func endingEarlyAfterAHeldBreakMakesItDueNow() throws {
        _ = try slotAlarm()
        _ = try hold(60, at: -290)
        let due = try dueAlarm()
        // 10:12. 10:20 would come eight minutes after it, so it is held too.
        let grace = try #require(try store.endHold(now: at(720), calendar: calendar))
        #expect(grace.stale == [due])
        let open = try #require(try store.openBreak())
        #expect(open.scheduledAt == at(720))
        #expect(!open.isEarly(at: at(720)))
        try finishSet(open.id, at: 760)
        try repair(761)
        // A full interval after it.
        #expect(try day(761).upcoming == [at(1980), at(3180)])
        #expect(try day(761).slots == 4)
    }

    @Test func aBreakThatWaitedForTheEndAndWasIgnoredWaitsOn() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        let alarm = try dueAlarm()
        try store.recordMissedSlots(now: at(1560 + 301), calendar: calendar)
        try repair(1560 + 301)
        #expect(try statuses() == ["missed", "scheduled"])
        #expect(try day(1560 + 302).waiting == at(1560))
        guard case .ringing = try contact(alarm, after: 1560 + 310) else { Issue.record("ignored"); return }
        #expect(try statuses() == ["missed", "ringing"])
    }

    @Test func aLostDueAlarmIsSetAgain() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        let old = try dueAlarm()
        let change = try store.repair(
            system: store.registeredAlarmIDs().subtracting([old]), now: at(-200), calendar: calendar)
        #expect(change.due.map(\.at) == [at(1560)])
        #expect(change.lost == 1)
        #expect(change.cancel == [old])
    }

    @Test func anotherExerciseReachesTheBreakThatWaits() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        try change(at: -200) { $0.mission = .pushups }
        guard case .ringing(let id, _) = try contact(dueAlarm(), after: 1565)
        else { Issue.record("no break"); return }
        #expect(try store.record(id)?.exercises == [.pushups])
    }

    @Test func timeOffDuringAHoldLeavesNothingToRing() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        try change(at: -200) { $0.enabled = false }
        #expect(try store.registeredAlarmIDs().isEmpty)
        #expect(try day(-199).hold == nil || day(-199).hold?.hasBreak == false)
        try change(at: -100) { $0.enabled = true }
        #expect(try day(-99).upcoming == [at(1560), at(2400)])
    }

    @Test func noHoldWhenNothingCouldRing() throws {
        #expect(try store.beginHold(minutes: 30, now: slot, calendar: calendar) == nil)
        _ = try slotAlarm()
        try store.recordMissedSlots(rings: false, now: at(3000), calendar: calendar)
        #expect(try store.beginHold(minutes: 30, now: at(3000), calendar: calendar) == nil)
        try change(at: 3010) { $0.enabled = false }
        #expect(try store.beginHold(minutes: 30, now: at(3020), calendar: calendar) == nil)
    }

    /// The held alarm was not taken away in time.
    @Test func aHeldAlarmThatRingsAnywayAsksForNothing() throws {
        let alarm = try slotAlarm()
        _ = try store.beginHold(minutes: 30, now: at(-290), calendar: calendar)
        #expect(try contact(alarm, after: 5) == .ignored)
        #expect(try store.openBreak() == nil)
    }

    @Test func aDayWithAHoldCanFinishAndCount() throws {
        _ = try slotAlarm()
        try finish([580])
        #expect(try hold(60, at: -290)?.until == at(3360))
        #expect(try !day(-200).isFinished)
        guard case .ringing(let id, _) = try contact(dueAlarm(), after: 3365)
        else { Issue.record("no break"); return }
        try finishSet(id, at: 3400)
        let done = try day(3401)
        #expect(done.isFinished)
        #expect((done.slots, done.completed, done.streak.current) == (2, 2, 1))
    }

    /// 9:55 to 11:25, and work ends at 11:00.
    @Test func nothingRingsAfterWork() throws {
        _ = try slotAlarm()
        try finish([580])
        #expect(try hold(90, at: -290) == Hold(until: at(5160), hasBreak: false, isFromCalendar: false, outlastsWork: true))
        #expect(try day(-200).upcoming.isEmpty)
        try repair(5200)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'due'") == 0)
        try store.recordMissedSlots(rings: false, now: at(9000), calendar: calendar)
        #expect(try statuses() == ["completed"])
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
    }

    /// The same, but the meeting is over at 10:30.
    @Test func aMeetingThatDidNotOutlastWorkStillOwesItsBreak() throws {
        _ = try slotAlarm()
        _ = try hold(90, at: -290)
        _ = try #require(try store.endHold(now: at(1800), calendar: calendar))
        #expect(try store.openBreak()?.scheduledAt == at(1800))
        _ = try store.skipOpenBreaks(now: at(1810), calendar: calendar)
        try store.recordMissedSlots(rings: false, now: at(1850), calendar: calendar)
        // 9:40, the one that waited, and the next a full interval after it.
        #expect(try statuses() == ["missed", "skipped", "scheduled"])
        #expect(try day(1851).upcoming == [at(3060)])
        _ = try hold(90, at: 1900)
        // After work nothing is owed either.
        #expect(try store.endHold(now: at(3700), calendar: calendar) == nil)
    }

    /// 10:00 done at 10:05 moves the rest to 10:25 and 10:45. Then a hold past the end of work: no break waits for
    /// its end, so only the alarms of those two tell that something has to be done.
    @Test func aHoldTakesAwayTheAlarmsOfBreaksThatMoved() throws {
        guard case .ringing(let id, _) = try contact(slotAlarm(), after: 5) else { Issue.record("no break"); return }
        try finishSet(id, at: 300)
        try repair(301)
        let system = try store.registeredAlarmIDs(), moved = try store.movedAlarmIDs()
        #expect(try !store.needsRepair(system: system, now: at(302), calendar: calendar))
        #expect(moved.count == 2)

        #expect(try store.beginHold(minutes: 90, now: at(360), calendar: calendar) == Hold(until: at(5760), hasBreak: false, isFromCalendar: false, outlastsWork: true))
        #expect(try store.needsRepair(system: system, now: at(361), calendar: calendar))
        let change = try store.repair(system: system, now: at(361), calendar: calendar)
        #expect(moved.isSubset(of: change.cancel))
        #expect(try !store.needsRepair(system: system.subtracting(change.cancel), now: at(362), calendar: calendar))
    }
}
