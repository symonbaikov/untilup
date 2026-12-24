import Core
import Foundation
import Testing
@testable import Storage

extension StorageTests {
    /// 6 by the camera, 4 by hand: the break is done, only 6 are proven.
    @Test func repsCountedByHandFinishTheBreakButStayOutOfTotals() throws {
        let (id, _) = try ring()
        _ = try store.saveReps(id, .squats, done: 5, now: at(10), calendar: calendar)
        for rep in 6...9 {
            _ = try store.saveReps(id, .squats, done: rep, byHand: true, now: at(10 + Double(rep)), calendar: calendar)
        }
        // A repeated report adds nothing.
        _ = try store.saveReps(id, .squats, done: 9, byHand: true, now: at(21), calendar: calendar)
        guard case .completed = try store.saveReps(id, .squats, done: 10, now: at(22), calendar: calendar)
        else { Issue.record("not completed"); return }
        #expect(try store.record(id)?.byHand == 4)
        let day = try store.summary(now: at(30), calendar: calendar)
        #expect(day.reps == 10)
        #expect(day.completed == 1)
        let totals = try store.totals(now: at(30), calendar: calendar)
        #expect(totals.reps == 6)
        #expect(totals.repStreak == 6)
        // The day has all of them, a look back only those that are proven.
        let journal = try #require(totals.journal), today = journal[journal.today]
        #expect(today.breaks == 1 && today.squats == 10 && today.tally.completed == 1)
        #expect(journal.sum(journal.week).reps == 6)
    }

    @Test func aSetCountedByHandNeitherEndsNorFeedsTheRepStreak() throws {
        _ = try slotAlarm()
        try finish([580])
        guard case .ringing(let id, _) = try contact(slotAlarmAgain(600), after: 5)
        else { Issue.record("no alarm"); return }
        _ = try store.saveReps(id, .squats, done: 10, byHand: true, now: at(20), calendar: calendar)
        try finish([620])
        #expect(try store.totals(now: at(1300), calendar: calendar).repStreak == 20)
    }

    /// The weekly medals are about breaks, not reps, so counting by hand is enough for them.
    @Test func aWeekCountedByHandIsAWeek() throws {
        let day = Schedule(workDays: WorkDays(mask: tuesday)!, startMinute: 560, endMinute: 640, interval: 30)
        let alarms = try store.save(day, system: [], now: at(-7200), calendar: calendar).add
        for alarm in alarms {
            let now = at(Double(alarm.minute - 600) * 60)
            guard case .ringing(let id, _) = try store.recordContact(alarmID: alarm.id, now: now, calendar: calendar)
            else { Issue.record("no break"); return }
            _ = try store.saveReps(id, .squats, done: 10, byHand: true, now: now.addingTimeInterval(9), calendar: calendar)
        }
        #expect(try medals() == ["breaks_1", "perfect_week"])
    }

    @Test func noRepMedalForReachingTheNumberByHand() throws {
        _ = try store.save(schedule, system: [], now: at(-7200), calendar: calendar)
        for i in 0..<10 {
            let now = at(Double(i) * 60 - 7000)
            let id = try #require(try store.beginEarly(now: now, calendar: calendar)).breakID
            _ = try store.saveReps(id, .squats, done: 10, byHand: i == 0, now: now.addingTimeInterval(9), calendar: calendar)
        }
        #expect(try store.totals(now: at(-6000), calendar: calendar).reps == 90)
        #expect(try value("SELECT count(*) FROM medal_awards WHERE medal_code = 'reps_100'") == 0)
    }
}
