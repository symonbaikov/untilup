import Core
import Foundation
import Testing

struct GlanceTests {
    /// Tuesday, 2026-12-22, midnight in Greenwich.
    let midnight = Date(timeIntervalSince1970: 1_797_897_600)

    func at(_ hour: Double, day: Double = 0) -> Date { midnight.addingTimeInterval(day * 86400 + hour * 3600) }

    /// Breaks at 10, 11 and 12, written at 9 on the first day. One was done early. The third day is free.
    func glance() -> Glance {
        var glance = Glance(
            days: [
                .init(start: at(0), breaks: [at(10), at(11), at(12)], slots: 4, completed: 1),
                .init(start: at(0, day: 1), breaks: [at(10, day: 1)], slots: 1),
                .init(start: at(0, day: 2), breaks: [], slots: 0),
                .init(start: at(0, day: 3), breaks: [at(10, day: 3)], slots: 1),
            ], ends: at(0, day: 4), zone: "GMT")
        glance.streak = 5
        glance.streakHolds = at(0, day: 1)
        return glance
    }

    @Test func aDayFromBreakToBreak() {
        let g = glance()
        #expect(g.look(at: at(9)).what == .next(at(10)))
        #expect(g.look(at: at(9)).completed == 1)
        #expect(g.look(at: at(9)).slots == 4)
        #expect(g.look(at: at(10)).what == .now)
        #expect(g.look(at: at(10).addingTimeInterval(299)).what == .now)
        #expect(g.look(at: at(10).addingTimeInterval(300)).what == .next(at(11)))
        #expect(g.look(at: at(12.5)).what == .over(counts: false, next: at(10, day: 1)))
    }

    @Test func theNextDayStartsAnewAndTheStreakIsNotGuessed() {
        let g = glance(), night = g.look(at: at(0.5, day: 1))
        #expect(night.what == .next(at(10, day: 1)))
        #expect(night.completed == 0 && night.slots == 1)
        #expect(g.look(at: at(23.9)).streak == 5)
        #expect(night.streak == nil)
        #expect(g.look(at: at(9, day: 2)).what == .dayOff(next: at(10, day: 3)))
        #expect(g.look(at: at(11, day: 3)).what == .over(counts: false, next: nil))
        #expect(g.look(at: at(0, day: 4)).what == .unknown)
        #expect(g.look(at: at(0, day: 4)).streak == nil)
    }

    @Test func onlyTheDayItWasWrittenCounts() {
        var g = glance()
        g.isDone = true
        #expect(g.look(at: at(13)).what == .over(counts: true, next: at(10, day: 1)))
        #expect(g.look(at: at(13, day: 1)).what == .over(counts: false, next: at(10, day: 3)))
    }

    @Test func noTimeIsPromisedThatWillNotRing() {
        var g = glance()
        g.rings = false
        #expect(g.looks(from: at(9), limit: 30).allSatisfy { $0.what == .silent })
        g.isOff = true
        #expect(g.looks(from: at(9), limit: 30).allSatisfy { $0.what == .timeOff })
    }

    @Test func aPauseEndsWithItsBreak() {
        var g = glance()
        g.days[0].breaks = [at(10.5), at(11)]
        g.quiet = at(10.5)
        #expect(g.look(at: at(9.5)).what == .quiet(until: at(10.5)))
        #expect(g.look(at: at(10.5)).what == .now)
        #expect(g.look(at: at(10.75)).what == .next(at(11)))
    }

    @Test func aBreakUnderWay() {
        var g = glance()
        g.open = at(9.1)
        #expect(g.look(at: at(9)).what == .now)
        #expect(g.look(at: at(9.1)).what == .next(at(10)))
    }

    @Test func aLookForEveryChangeAndNoMore() {
        let looks = glance().looks(from: at(9), limit: 100), minutes = 1.0 / 12
        func around(_ hour: Double, _ day: Double) -> [Date] { [at(hour - minutes, day: day), at(hour, day: day), at(hour + minutes, day: day)] }
        let light = [at(17), at(21)]
        #expect(looks.map(\.date) == [at(9)] + around(10, 0) + around(11, 0) + around(12, 0) + light
            + [at(0, day: 1), at(5, day: 1)] + around(10, 1) + [11, 17, 21].map { at($0, day: 1) }
            + [0, 5, 11, 17, 21].map { at($0, day: 2) }
            + [at(0, day: 3), at(5, day: 3)] + around(10, 3) + [11, 17, 21].map { at($0, day: 3) } + [at(0, day: 4)])
        for (a, b) in zip(looks, looks.dropFirst()) {
            var same = b
            same.date = a.date
            #expect(same != a)
        }
        #expect(glance().looks(from: at(9), limit: 4).count == 4)
    }

    /// Breaks closer together than one rings do not end each other.
    @Test func ringingOverlaps() {
        var g = glance()
        g.days[0].breaks = [at(10), at(10).addingTimeInterval(180)]
        #expect(g.look(at: at(10).addingTimeInterval(320)).what == .now)
        #expect(g.looks(from: at(9), limit: 4).map(\.date) == [at(9), at(10).addingTimeInterval(-300), at(10), at(10).addingTimeInterval(480)])
    }

    @Test func alarmsGoByTheClockOnTheWall() {
        let tokyo = glance().moved(to: TimeZone(identifier: "Asia/Tokyo")!)
        #expect(tokyo.days[0].breaks[0] == at(1))
        #expect(tokyo.look(at: at(0)).what == .next(at(1)))
        #expect(glance().moved(to: TimeZone(identifier: "GMT")!) == glance())
    }

    @Test func itIsReadAsItWasWritten() throws {
        var g = glance()
        g.quiet = at(9.5)
        #expect(try JSONDecoder().decode(Glance.self, from: JSONEncoder().encode(g)) == g)
    }

    @Test func theFirstVersionIsStillRead() throws {
        var old = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(glance())) as? [String: Any])
        old["work"] = nil
        let g = try JSONDecoder().decode(Glance.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(g == glance())
        #expect(g.look(at: at(9)).week == [])
        #expect(g.look(at: at(9)).work.today == 0)
    }

    @Test func theWeekMovesOnWithTheDays() {
        var g = glance()
        g.work = Glance.Work(past: [1, 2, 3, 4, 5, 6], inSteps: false)
        (g.work!.squats, g.work!.pushups, g.work!.steps) = (10, 5, 300)
        #expect(g.look(at: at(9)).week == [1, 2, 3, 4, 5, 6, 15])
        #expect(g.look(at: at(9)).work.today == 15)
        // Nobody has moved yet on a day nobody has seen.
        #expect(g.look(at: at(0, day: 2)).week == [3, 4, 5, 6, 15, 0, 0])
        #expect(g.look(at: at(0, day: 2)).work.today == 0)
        g.work!.inSteps = true
        #expect(g.look(at: at(9)).week.last == 300)
        g.isOff = true
        #expect(g.look(at: at(9)).week.count == 7)
    }

    @Test func aPictureForEveryBreak() {
        var g = glance()
        let turns = [at(9), at(10.5), at(11.5)].map { g.look(at: $0).turn }
        #expect(turns == [turns[0], turns[0] + 1, turns[0] + 2])
        // What the app writes after the first break: that one is no longer in the list.
        g.days[0].breaks.removeFirst()
        #expect(g.look(at: at(10.5)).turn == turns[1])
        #expect(g.look(at: at(1, day: 1)).turn != turns[0])
        #expect(!g.look(at: at(10.9)).isSoon && g.look(at: at(10.95)).isSoon)
        #expect([4, 5, 11, 17, 21].map { g.look(at: at($0)).part } == [.night, .morning, .day, .evening, .night])
    }
}
