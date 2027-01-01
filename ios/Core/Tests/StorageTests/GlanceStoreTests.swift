import Core
import Foundation
import Storage
import Testing

/// What the store writes down for the widget. Tuesday, breaks at 9:40, 10:00, 10:20 and 10:40, every day.
extension StorageTests {
    func glance(_ seconds: Double) throws -> Glance { try #require(try store.glance(now: at(seconds), calendar: calendar)) }

    @Test func theWidgetKnowsAWeekOfBreaks() throws {
        #expect(try store.glance(now: at(0), calendar: calendar) == nil)
        _ = try slotAlarm()
        try forgetTheFirst(-300)
        let g = try glance(-300)
        #expect(g.days.count == 8)
        #expect(g.days[0].breaks == [at(0), at(1200), at(2400)])
        #expect(g.days[1].breaks == [at(86400 - 1200), at(86400), at(86400 + 1200), at(86400 + 2400)])
        #expect(g.days.dropFirst().allSatisfy { $0.slots == 4 && $0.completed == 0 })
        #expect(g.days[0].slots == (try day(-300).slots))
        #expect(g.ends == calendar.date(byAdding: .day, value: 8, to: g.days[0].start))
        #expect(!g.isOff && g.open == nil && g.quiet == nil && !g.hidesBoar && g.streak == 0)
    }

    @Test func theWidgetFollowsABreak() throws {
        _ = try slotAlarm()
        let id = try begin(-300)  // 10:00, done early
        #expect(try glance(-290).look(at: at(-290)).what == .now)
        try finishSet(id, at: -200)
        try repair(-200)
        let g = try glance(-200)
        #expect(g.look(at: at(-200)).what == .next(at(1200)))
        #expect(g.days[0].completed == 1)
        #expect(g.open == nil)
    }

    @Test func theWidgetIsQuietInAHold() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        #expect(try glance(-280).look(at: at(-280)).what == .quiet(until: at(1560)))
        #expect(try glance(-280).look(at: at(1560)).what == .now)
    }

    @Test func theStreakHoldsUntilADayCouldEndIt() throws {
        _ = try slotAlarm()
        let tomorrow = calendar.startOfDay(for: at(86400))
        // Nothing done yet: the day can still be missed.
        #expect(try glance(-300).streakHolds == tomorrow)
        for (start, end) in [(-300.0, -200.0), (1000, 1100)] { try finishSet(begin(start), at: end) }
        let g = try glance(1200)
        #expect(g.isDone && g.streak == 1)
        #expect(g.streakHolds == calendar.date(byAdding: .day, value: 1, to: tomorrow))
        try store.setHidesStreaks(true)
        #expect(try glance(1200).streak == nil)
    }

    @Test func theWidgetKnowsOfTimeOff() throws {
        _ = try slotAlarm()
        var off = schedule
        off.enabled = false
        _ = try store.save(off, system: [], now: at(100), calendar: calendar)
        let g = try glance(200)
        #expect(g.isOff && g.days.allSatisfy(\.breaks.isEmpty))
        #expect(g.look(at: at(200)).what == .timeOff)
    }

    @Test func theWidgetShowsTheSameRepsAsTheApp() throws {
        _ = try slotAlarm()
        #expect(try glance(-300).work == Glance.Work(past: [0, 0, 0, 0, 0, 0], inSteps: false))
        try finishSet(begin(-300), at: -200)
        let day = try day(-200), g = try glance(-200)
        #expect(g.work?.today == day.squats + day.pushups)
        #expect(g.work?.squats == 10)
        // The next morning it is a day of the past.
        #expect(try glance(86400).work?.past == [0, 0, 0, 0, 0, 10])
        #expect(try glance(86400).work?.today == 0)
        #expect(try glance(86400 * 8).work?.past.contains(10) == false)
    }
}
