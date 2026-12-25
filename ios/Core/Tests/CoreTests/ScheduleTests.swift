import Foundation
import Testing
@testable import Core

@Suite struct ScheduleTests {
    let monday = WorkDays(mask: 1)!

    func calendar(_ zone: String = "UTC") -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }

    func date(_ y: Int, _ m: Int, _ d: Int, _ calendar: Calendar, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }

    @Test func theFirstBreakIsAtTheStartAndNoneAtTheEnd() {
        let s = Schedule(workDays: .everyDay, startMinute: 540, endMinute: 660, interval: 30)
        #expect(s.slotMinutes == [540, 570, 600, 630])
    }

    @Test func aDayNoLongerThanOneIntervalHasOneBreak() {
        var s = Schedule(workDays: .everyDay, startMinute: 540, endMinute: 585, interval: 45)
        #expect(s.slotMinutes == [540])
        s.endMinute = 586
        #expect(s.slotMinutes == [540, 585])
        for end in [540, 100] {
            s.endMinute = end
            #expect(!s.hasBreaks)
            #expect(s.slotMinutes.isEmpty)
        }
    }

    @Test func onlyWorkDaysHaveSlots() {
        let c = calendar()
        let s = Schedule(workDays: monday, startMinute: 540, endMinute: 660, interval: 60)
        #expect(s.slots(on: date(2026, 12, 21, c), calendar: c) == [date(2026, 12, 21, c, hour: 9), date(2026, 12, 21, c, hour: 10)])
        #expect(s.slots(on: date(2026, 12, 22, c), calendar: c).isEmpty)
    }

    /// Berlin 2026-03-29: 02:00 to 03:00 does not exist. 2026-10-25: it happens twice.
    @Test func clockChangesKeepSlotsInOrderAndUnique() {
        let c = calendar("Europe/Berlin")
        let s = Schedule(workDays: .everyDay, startMinute: 60, endMinute: 300, interval: 20)
        for day in [date(2026, 3, 29, c), date(2026, 10, 25, c)] {
            let slots = s.slots(on: day, calendar: c)
            #expect(!slots.isEmpty)
            #expect(zip(slots, slots.dropFirst()).allSatisfy { $0 < $1 })
            #expect(slots.allSatisfy { c.isDate($0, inSameDayAs: day) })
        }
        #expect(s.slots(on: date(2026, 10, 25, c), calendar: c).count == s.slotMinutes.count)
    }
}
