import Core
import Foundation
import Testing
@testable import Storage

/// A break waits until it is answered. 9:40, 10:00, 10:20 and 10:40, work ends at 11:00; `slot` is 10:00, and 9:40 is over.
extension StorageTests {
    private func rung(_ now: Double = 5) throws -> UUID {
        guard case .ringing(let id, _) = try contact(slotAlarm(), after: now) else { throw CancellationError() }
        return id
    }

    private func grace() throws -> Date? { try store.openBreak()?.graceUntil }

    @Test func whileOneWaitsThereIsNoNext() throws {
        _ = try slotAlarm()
        try forgetTheFirst(-60)
        #expect(try day(-60).waiting == nil && day(-60).upcoming == [at(0), at(1200), at(2400)])
        // Nobody has looked. 10:20 passes as well.
        for now in [0, 30.0, 1100, 1300, 2500] {
            #expect(try day(now).waiting == slot && day(now).upcoming.isEmpty, "\(now)")
        }
        guard case .ringing(let id, _) = try store.arrive(now: at(1300), calendar: calendar) else { Issue.record("no break"); return }
        #expect(try store.record(id)?.scheduledAt == slot)
        #expect(try store.arrive(now: at(1310), calendar: calendar) == .alreadyHandled(breakID: id))
        #expect(try statuses() == ["missed", "ringing"])
        // What was due while it waited is no break: a full interval, and the rest from there.
        try finishSet(id, at: 1330)
        try repair(1331)
        #expect(try day(1331).upcoming == [at(2580)])
        #expect((try day(1331).slots, try day(1331).completed) == (3, 1))
    }

    /// The case of 1 January 2027: answered after eight minutes, in any order.
    @Test(arguments: [true, false]) func anAlarmForgottenMeanwhileIsAboutTheBreakThatWaits(isLookedFirst: Bool) throws {
        let (id, grace) = try ring()
        if isLookedFirst {
            _ = try store.missAbandonedBreaks(now: at(480), calendar: calendar)
            #expect(try store.record(id)?.graceUntil == nil)
        }
        guard case .ringing(let again, let next) = try contact(grace.id, after: 480) else { Issue.record("not heard"); return }
        #expect(again == id && next.at == at(570))
        #expect(try day(481).upcoming.isEmpty)
    }

    @Test func theNextAlarmDoesNotRingIntoTheSet() throws {
        let id = try rung()
        _ = try store.missAbandonedBreaks(now: at(500), calendar: calendar)
        // 10:17, three minutes before the next one.
        _ = try store.startMission(id, now: at(1020), calendar: calendar)
        #expect(try store.needsRepair(now: at(1021), calendar: calendar))
        try repair(1021)
        #expect(try ringDays()[620] == 127 & ~tuesday)
        // Left again: it still waits, and it alone.
        #expect(try day(1500).waiting == slot)
        try finishSet(id, at: 1520)
        try repair(1521)
        #expect(try day(1521).upcoming == [at(2760)])
    }

    @Test func oneThatRangBeforeMidnightLivesOn() throws {
        _ = try slotAlarm()
        try change(at: -7200) { $0.startMinute = 1400; $0.endMinute = 1440 }  // 23:20 and 23:40
        let late = at(Double(1420 - 600) * 60)
        try store.recordMissedSlots(rings: false, now: late, calendar: calendar)
        #expect(try store.summary(now: late.addingTimeInterval(1500), calendar: calendar).waiting == late)  // 0:05
        try store.recordMissedSlots(now: late.addingTimeInterval(1500), calendar: calendar)
        #expect(try statuses().last == "missed" && statuses().count == 1)
        try store.recordMissedSlots(now: late.addingTimeInterval(3601), calendar: calendar)
        #expect(try statuses() == ["missed", "missed"])
        #expect(try store.summary(now: late.addingTimeInterval(3601), calendar: calendar).waiting == nil)
    }

    /// 9:40 is done, 10:00 rings and is ignored for good: the two after it were never due.
    @Test(arguments: [true, false]) func ignoredUntilMidnightOneIsMissed(isHeard: Bool) throws {
        _ = try slotAlarm()
        try finish([580])
        if isHeard { _ = try contact(slotAlarmAgain(600), after: 5) }
        _ = try store.missAbandonedBreaks(now: at(50400), calendar: calendar)
        for _ in 0..<2 { try store.recordMissedSlots(now: at(50400), calendar: calendar) }
        #expect(try statuses() == ["completed", "missed"])
        // Half of them were done, so the day counts.
        #expect(try day(50400).streak.current == 1)
        #expect(try day(50400).upcoming.count == 4)
    }

    @Test func ofADayWithoutTheAppOneIsMissed() throws {
        _ = try slotAlarm()
        try store.recordMissedSlots(now: at(3 * 86400 - 36000), calendar: calendar)  // midnight, three days later
        #expect(try statuses() == ["missed", "missed", "missed"])
        #expect(try value("SELECT count(DISTINCT local_date) FROM breaks") == 3)
        try repair(3 * 86400 - 36000)
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
    }

    // MARK: Postponed

    @Test func aBreakThatIsOnCanBePutOff() throws {
        let id = try rung()
        _ = try store.startMission(id, now: at(20), calendar: calendar)
        _ = try store.saveReps(id, .squats, done: 4, now: at(40), calendar: calendar)
        #expect(try store.outlastsWork(minutes: 30, now: at(60), calendar: calendar) == nil)
        #expect(try hold(30, at: 60) == Hold(until: at(1860), hasBreak: true, isFromCalendar: false))
        #expect(try store.openBreak() == nil)
        #expect(try day(61).waiting == nil && day(61).upcoming == [at(1860)])  // 10:40 would come too soon after it
        // Nothing is left of its alarm, and 10:20 is silent.
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'grace'") == 0)
        #expect(try ringDays()[620] == 127 & ~tuesday)
        guard case .ringing(let again, _) = try contact(dueAlarm(), after: 1865) else { Issue.record("no break"); return }
        #expect(again == id)
        #expect(try store.record(id)?.scheduledAt == at(1860) && store.record(id)?.squatsDone == 4)
        try finishSet(id, at: 1900)
        try repair(1901)
        // A full interval after it again.
        #expect(try day(1901).upcoming == [at(3120)])
        #expect(try statuses() == ["missed", "completed", "scheduled"])
    }

    @Test func itCanBePutOffAgainAndAgain() throws {
        let id = try rung()
        _ = try hold(30, at: 30)
        guard case .ringing = try contact(dueAlarm(), after: 1865) else { Issue.record("no break"); return }
        #expect(try store.useMeetingPass(id, now: at(1866), calendar: calendar) != nil)  // a pass is still there to be had
        #expect(try day(1867).hold == nil)
    }

    /// 10:05, work ends at 11:00, 90 minutes go until 11:35.
    @Test func putOffPastTheEndOfWorkItHasToBeWanted() throws {
        let id = try rung()
        let question = try #require(try store.outlastsWork(minutes: 90, now: at(300), calendar: calendar))
        #expect(question.until == at(5700) && question.work == at(3600))
        // Not without a word.
        #expect(try store.beginHold(minutes: 90, now: at(300), calendar: calendar) == nil)
        #expect(try store.openBreak()?.id == id)
        let hold = try store.beginHold(minutes: 90, afterWork: true, now: at(300), calendar: calendar)
        #expect(hold == Hold(until: at(5700), hasBreak: true, isFromCalendar: false))
        try repair(301)
        #expect(try store.workEnd(for: id, calendar: calendar) == nil)
        // It rings, returns, and counts: one of two.
        guard case .ringing(id, _) = try contact(dueAlarm(), after: 5705) else { Issue.record("no break"); return }
        #expect(try store.renewGrace(id, now: at(5710), calendar: calendar) != nil)
        try finishSet(id, at: 5750)
        let day = try day(5751)
        #expect((day.slots, day.completed, day.streak.current) == (2, 1, 1))
        #expect(day.upcoming.isEmpty && day.isFinished)
    }

    /// From Today, before the break is there.
    @Test func aHoldPastTheEndOfWorkCanKeepItsBreakToo() throws {
        _ = try slotAlarm()
        try forgetTheFirst(-290)
        #expect(try store.outlastsWork(minutes: 90, now: at(-290), calendar: calendar)?.until == at(5160))
        let hold = try store.beginHold(minutes: 90, afterWork: true, now: at(-290), calendar: calendar)
        #expect(hold == Hold(until: at(5160), hasBreak: true, isFromCalendar: false))
        try repair(-289)
        #expect(try day(-289).upcoming == [at(5160)])
        // Nothing is asked when no break is left anyway.
        try finishSet(try #require(try contact(dueAlarm(), after: 5165).breakID), at: 5200)
        #expect(try store.outlastsWork(minutes: 90, now: at(5300), calendar: calendar) == nil)
    }

    /// Half an hour goes until 10:55, but a meeting until 12:00 begins in it.
    @Test func aMeetingThatGoesOnFromTheHoldIsAskedAboutToo() throws {
        let id = try rung()
        try sync([(1200, 7200)], at: 10)
        let question = try #require(try store.outlastsWork(minutes: 30, now: at(60), calendar: calendar))
        #expect(question.until == at(7200))
        #expect(try store.beginHold(minutes: 30, now: at(60), calendar: calendar) == nil)
        #expect(try store.beginHold(minutes: 30, afterWork: true, now: at(60), calendar: calendar)?.until == at(7200))
        #expect(try store.record(id)?.status == .scheduled || day(61).upcoming == [at(7200)])
    }

    @Test func skippingInsteadEndsTheDay() throws {
        let id = try rung()
        #expect(try !store.endDay(now: at(300), calendar: calendar).isEmpty)
        try repair(301)
        #expect(try store.record(id)?.status == .skipped)
        let day = try day(301)
        #expect(day.upcoming.isEmpty && day.waiting == nil && day.slots == 2)
        #expect(try store.proof(system: store.registeredAlarmIDs(), now: at(301), calendar: calendar).next == at(86400 - 1200))
        try store.recordMissedSlots(rings: false, now: at(9000), calendar: calendar)
        #expect(try statuses() == ["missed", "skipped"])
    }

    // MARK: After work, and in a meeting

    @Test func afterWorkItWaitsWithoutASound() throws {
        let id = try rung()
        #expect(try store.workEnd(for: id, calendar: calendar) == at(3600))
        _ = try store.missAbandonedBreaks(now: at(3000), calendar: calendar)
        guard case .quiet(id, _) = try store.arrive(now: at(3700), calendar: calendar) else { Issue.record("it rings"); return }
        #expect(try grace() == nil && day(3701).waiting == slot)
        #expect(try store.renewGrace(id, now: at(3702), calendar: calendar) == nil)
        // A set under way is called back like any other.
        #expect(try store.startMission(id, now: at(3710), calendar: calendar) != nil)
        try finishSet(id, at: 3750)
        #expect(try day(3751).completed == 1)
    }

    @Test func theLastOneCanBeLeftToo() throws {
        let id = try rung()
        _ = try store.endDay(now: at(3700), calendar: calendar)
        #expect(try store.record(id)?.status == .skipped)
        #expect(try day(3701).waiting == nil && day(3701).slots == 2)
    }

    @Test func inAMeetingItWaitsWithoutASoundAndRingsAtItsEnd() throws {
        let id = try rung()
        try sync([(300, 1800)], at: 100)
        #expect(try day(101).waiting == slot)
        guard case .quiet = try store.arrive(now: at(400), calendar: calendar) else { Issue.record("it rings"); return }
        #expect(try ringDays()[620] == 127 & ~tuesday)
        // 10:20 was held, so one is due at 10:30, and that reminds of this one.
        guard case .ringing(id, _) = try contact(dueAlarm(), after: 1805) else { Issue.record("no break"); return }
        try finishSet(id, at: 1830)
        #expect(try statuses() == ["missed", "completed", "scheduled"])
        #expect(try day(1831).upcoming == [at(3060)])
    }

    /// The app says so, and does not keep quiet about a break that is gone.
    @Test func aMeetingLongerThanWorkSaysThatNoBreakComes() throws {
        _ = try slotAlarm()
        try sync([(-60, 5400)], at: -300)
        #expect(try day(0).hold == Hold(until: at(5400), hasBreak: false, isFromCalendar: true, outlastsWork: true))
        // One that keeps none and takes none changes nothing.
        try sync([(100, 200)], at: 50)
        #expect(try day(150).hold?.outlastsWork != true)
    }

    @Test func withoutAlarmsNothingWaits() throws {
        _ = try slotAlarm()
        try store.recordMissedSlots(rings: false, now: at(301), calendar: calendar)
        #expect(try statuses() == ["missed", "missed"] && day(302).waiting == nil)
        // Also in the minutes before it is recorded.
        let soon = try store.summary(rings: false, now: at(1250), calendar: calendar)
        #expect(soon.waiting == nil && soon.upcoming == [at(2400)])
        #expect(try day(302).upcoming == [at(1200), at(2400)])
    }

    @Test func aChangeOfHoursLeavesTheOneThatWaits() throws {
        _ = try slotAlarm()
        try forgetTheFirst(0)
        try change(at: 1300) { $0.interval = 30 }
        #expect(try store.openBreak()?.scheduledAt == slot)
        #expect(try statuses() == ["missed", "ringing"])
    }

    @Test func theWidgetSaysThatItWaitsUntilWorkIsOver() throws {
        _ = try slotAlarm()
        try forgetTheFirst(-60)
        // Written before it rang, and nobody has looked since.
        let before = try #require(try store.glance(now: at(-60), calendar: calendar))
        for now in [0.0, 400, 1300, 3000] { #expect(before.look(at: at(now)).what == .now, "\(now)") }
        #expect(before.look(at: at(3700)).what != .now)
        let after = try #require(try store.glance(now: at(1300), calendar: calendar))
        #expect(after.look(at: at(1300)).what == .now && after.look(at: at(3000)).what == .now)
    }
}

extension ContactResult {
    fileprivate var breakID: UUID? { if case .ringing(let id, _) = self { id } else { nil } }
}
