import Core
import Foundation
import Testing
@testable import Storage

extension StorageTests {
    /// Events in seconds from 10:00, known at `now`.
    func sync(_ events: [(Double, Double)], at now: Double) throws {
        try forgetTheFirst(now)
        try store.syncEvents(
            events.map { DateInterval(start: at($0.0), end: at($0.1)) }, now: at(now), calendar: calendar)
        try repair(now)
    }

    @Test func aBreakInAnEventWaitsForItsEnd() throws {
        _ = try slotAlarm()
        // 10:00 to 10:30. The one that begins with the event is in it.
        try sync([(0, 1800)], at: -3600)
        #expect(try ringDays() == [580: 127, 600: 127 & ~tuesday, 620: 127 & ~tuesday, 640: 127])
        #expect(try day(-3500).upcoming == [at(-1200), at(1800), at(2400)])
        #expect(try day(-3500).hold == nil)
        #expect(try day(60).hold == Hold(until: at(1800), hasBreak: true, isFromCalendar: true))
        guard case .ringing = try contact(dueAlarm(), after: 1805) else { Issue.record("no break"); return }
    }

    @Test func readingTheCalendarAgainChangesNothing() throws {
        _ = try slotAlarm()
        for now in [-3600.0, -3000, 300, 600] {
            try sync([(0, 1800)], at: now)
            #expect(try value("SELECT count(*) FROM holds") == 1)
            #expect(try day(now + 1).upcoming.contains(at(1800)))
        }
        let alarm = try dueAlarm()
        try sync([(0, 1800)], at: 700)
        #expect(try dueAlarm() == alarm)
    }

    @Test func eventsThatTouchAreOneAndSeparateOnesAreNot() throws {
        _ = try slotAlarm()
        try sync([(-60, 900), (900, 1500)], at: -3600)
        #expect(try day(-3500).upcoming == [at(-1200), at(1500), at(2400)])
        try sync([(-60, 300), (1140, 1500)], at: -3000)
        #expect(try day(-2900).upcoming == [at(-1200), at(300), at(1500), at(2400)])
    }

    @Test func aDeletedEventGivesTheBreaksBack() throws {
        _ = try slotAlarm()
        let before = try day(-3600)
        try sync([(0, 1800)], at: -3600)
        try sync([], at: -3500)
        #expect(try day(-3600) == before)
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
    }

    /// Cancelled while it runs: the break that was held comes in a minute or two.
    @Test func anEventDeletedWhileItRunsIsOverSoon() throws {
        _ = try slotAlarm()
        try sync([(-60, 1800)], at: -3600)
        try sync([], at: 310)
        #expect(try day(311).upcoming.first == at(420))
        #expect(try day(311).upcoming == [at(420), at(1200), at(2400)])
    }

    @Test func anEventThatGetsLongerMovesTheBreak() throws {
        _ = try slotAlarm()
        try sync([(-60, 900)], at: -3600)
        try sync([(-60, 2700)], at: 310)
        #expect(try day(311).upcoming == [at(2700)])
        #expect(try value("SELECT count(*) FROM breaks WHERE status = 'scheduled'") == 1)
    }

    /// Added at 10:05 for 9:55 to 10:30: the alarm at 10:00 rang.
    @Test func anEventLearnedOfTooLateHoldsOnlyTheRest() throws {
        let ten = try slotAlarm()
        guard case .ringing(let id, _) = try contact(ten, after: 5) else { Issue.record("no break"); return }
        try finishSet(id, at: 60)
        try sync([(-300, 1800)], at: 300)
        #expect(try day(301).upcoming == [at(1800), at(2400)])
        #expect(try day(301).completed == 1)
    }

    @Test func anEventTheUserEndedDoesNotComeBack() throws {
        _ = try slotAlarm()
        try sync([(-60, 1800)], at: -3600)
        try forgetTheFirst(0)
        let grace = try #require(try store.endHold(now: at(700), calendar: calendar))
        try sync([(-60, 1800)], at: 701)
        #expect(try day(702).hold == nil)
        #expect(try store.openBreak()?.scheduledAt == at(700))
        guard case .ringing(let id, _) = try contact(grace.id, after: 800) else { Issue.record("no break"); return }
        try finishSet(id, at: 805)
        // A later one does count.
        try sync([(-60, 1800), (2300, 3300)], at: 810)
        #expect(try day(811).upcoming == [at(2040), at(3300)])
    }

    @Test func theUsersOwnHoldAndAnEventAreOne() throws {
        _ = try slotAlarm()
        try sync([(600, 2700)], at: -3600)
        _ = try hold(30, at: -290)  // to 10:26, the event to 10:45
        #expect(try day(-280).hold?.until == at(2700))
        #expect(try day(-280).upcoming == [at(2700)])
    }

    /// Done before the meeting: nothing waits for its end.
    @Test func theBreakAfterAMeetingCanBeDoneBeforeIt() throws {
        _ = try slotAlarm()
        try sync([(-60, 1800)], at: -1000)
        let id = try begin(-890)
        try repair(-889)
        #expect(try store.record(id)?.scheduledAt == at(1800))
        _ = try store.skipOpenBreaks(now: at(-880), calendar: calendar)
        try repair(-879)
        #expect(try day(-878).upcoming.first == at(1800))
        try finishSet(begin(-870), at: -800)
        try repair(-799)
        #expect(try day(-798).upcoming == [at(2400)])
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'due'") == 0)
    }

    /// Monday's meeting is planned on Friday, and next Tuesday is left alone.
    @Test func eventsOfTheComingWeekAreHeld() throws {
        _ = try slotAlarm()
        let monday = Double(6 * 86400)
        try sync([(monday - 60, monday + 1800)], at: 3600)
        #expect(try ringDays()[600] == 127 & ~1)
        #expect(try proof(monday - 1500).next == at(monday - 1200))
        #expect(try day(3700).slots == 4)
        try store.recordMissedSlots(rings: false, now: at(monday - 60), calendar: calendar)  // 9:40
        guard case .ringing(let id, _) = try contact(dueAlarm(), after: monday + 1805)
        else { Issue.record("no break"); return }
        #expect(try store.record(id)?.scheduledAt == at(monday + 1800))
        try repair(monday + 1900)
        #expect(try ringDays()[600] == 127)
    }

    @Test func outsideWorkingHoursNothingIsDue() throws {
        _ = try slotAlarm()
        try sync([(7200, 9000)], at: -3600)
        #expect(try value("SELECT count(*) FROM breaks") == 0)
        #expect(try day(7300).hold == nil)
    }

    /// F: a week full of meetings, read on every open and every alarm.
    @Test func aBusyWeekStaysFast() throws {
        let hours = Schedule(workDays: .everyDay, startMinute: 560, endMinute: 1080, interval: 20)
        _ = try store.save(hours, system: [], now: at(-3600), calendar: calendar)
        var events: [(Double, Double)] = []
        for hour in 0..<(7 * 24) where hour % 24 < 8 {
            let end = Double(hour) * 3600
            events.append((end - 1800, end))
        }
        let time = try ContinuousClock().measure { try sync(events, at: -3600) }
        let read = try ContinuousClock().measure { _ = try day(-3500) }
        print("BUSY WEEK sync \(time) summary \(read)")
        #expect(time < .seconds(1))
        #expect(try value("SELECT count(*) FROM breaks WHERE status = 'scheduled'") == 56)
    }
}
