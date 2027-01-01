import Core
import Foundation
import Testing
@testable import Storage

/// Breaks that take turns, and the user's own number of reps.
extension StorageTests {
    /// 9:40, 10:00, 10:20 and 10:40, saved at 8:00.
    func takeTurns(_ turns: Set<Move> = Set(Move.allCases)) throws {
        var s = schedule
        s.startMinute = 580
        s.mission = .turns
        s.squatReps = 20
        s.pushupReps = 5
        s.turns = turns
        _ = try store.save(s, system: store.registeredAlarmIDs(), now: at(-7200), calendar: calendar)
    }

    func alarm(_ minute: Int) throws -> UUID {
        try #require(UUID(uuidString: value("SELECT id FROM alarm_registrations WHERE minute_of_day = \(minute)") ?? ""))
    }

    /// What each break of the day asked for, in the order of their times.
    func asked() throws -> [String] {
        try store.db.read {
            try String.fetchAll($0, sql: """
                SELECT CASE WHEN steps_target > 0 THEN 'walk' WHEN squats_target > 0 THEN 'squats' ELSE 'pushups' END
                FROM breaks WHERE status <> 'scheduled' ORDER BY scheduled_at
                """)
        }
    }

    func finish(_ id: UUID, at seconds: Double) throws {
        let plan = try #require(try store.record(id))
        if plan.isWalk {
            _ = try store.saveSteps(id, steps: 100, now: at(seconds), calendar: calendar)
        }
        for exercise in plan.exercises {
            _ = try store.saveReps(id, exercise, done: plan.target(exercise), now: at(seconds), calendar: calendar)
        }
        #expect(try store.record(id)?.status == .completed)
    }

    @Test func theScheduleRemembersRepsAndTurns() throws {
        var s = schedule
        s.squatReps = 15
        s.pushupReps = 5
        s.turns = [.pushups, .walk]
        _ = try store.save(s, system: [])
        #expect(try store.schedule() == s)
        // And when it is changed, not only the first time.
        s.mission = .turns
        s.squatReps = 20
        s.pushupReps = 15
        s.turns = [.squats, .walk]
        _ = try store.save(s, system: store.registeredAlarmIDs())
        #expect(try store.schedule() == s)
        #expect(rejects("UPDATE schedule SET turns = 4"))
        #expect(rejects("UPDATE schedule SET squat_reps = 7"))
    }

    @Test func aBreakAsksForTheChosenNumber() throws {
        var s = schedule
        s.mission = .both
        s.squatReps = 20
        s.pushupReps = 5
        _ = try store.save(s, system: [], now: at(-7200), calendar: calendar)
        guard case .ringing(let id, _) = try contact(alarm(600), after: 0) else { Issue.record("no break"); return }
        _ = try store.saveReps(id, .squats, done: 10, now: at(20), calendar: calendar)
        _ = try store.saveReps(id, .pushups, done: 9, now: at(40), calendar: calendar)
        #expect(try store.record(id)?.pushupsDone == 5)
        #expect(try store.record(id)?.status == .mission)
        // Another number is for the next break, not for the one under way, and is no restart of the day.
        s.squatReps = 5
        _ = try store.save(s, system: store.registeredAlarmIDs(), now: at(50), calendar: calendar)
        #expect(try store.record(id)?.squatsTarget == 20)
        #expect(try value("SELECT count(*) FROM day_restarts") == 0)
        _ = try store.saveReps(id, .squats, done: 20, now: at(60), calendar: calendar)
        #expect(try store.record(id)?.status == .completed)
        #expect(try day(61).next == BreakPlan(squats: 5, pushups: 5))
    }

    @Test func breaksTakeTurnsWhateverBecomesOfThem() throws {
        try takeTurns()
        #expect(try day(-7000).next == BreakPlan(squats: 20))
        // 9:40 is missed. At 10:00 it is the turn of the push-ups.
        guard case .ringing(let second, _) = try contact(alarm(600), after: 2) else { Issue.record("no break"); return }
        #expect(try store.record(second)?.pushupsTarget == 5)
        try finish(second, at: 30)
        // 10:20 begins early, and is given back: it stays the turn of the walk.
        for _ in 0..<2 {
            let early = try #require(try store.beginEarly(now: at(300), calendar: calendar))
            #expect(try store.record(early.breakID)?.isWalk == true)
            _ = try store.skipOpenBreaks(now: at(310), calendar: calendar)
        }
        let third = try #require(try store.beginEarly(now: at(400), calendar: calendar))
        try finish(third.breakID, at: 500)
        // 10:40 is skipped.
        guard case .ringing = try contact(alarm(640), after: 2402) else { Issue.record("no break"); return }
        _ = try store.skipOpenBreaks(now: at(2410), calendar: calendar)
        // And an extra one.
        let extra = try #require(try store.beginEarly(now: at(2500), calendar: calendar))
        try finish(extra.breakID, at: 2560)
        #expect(try asked() == ["squats", "pushups", "walk", "squats", "pushups"])
        #expect(try day(2600).next == .walk)
    }

    @Test func aHeldBreakGetsItsTurnWhenItComes() throws {
        try takeTurns([.squats, .walk])
        guard case .ringing(let first, _) = try contact(alarm(580), after: -1200) else { Issue.record("no break"); return }
        try finish(first, at: -1140)
        // In a meeting from 10:15 to 10:35, known at 9:45. Planned as a walk, but the walk comes at 10:00.
        try sync([(900, 2100)], at: -900)
        let due = try dueAlarm()
        #expect(try value("SELECT steps_target FROM breaks WHERE status = 'scheduled'") == 100)
        guard case .ringing(let second, _) = try contact(alarm(600), after: 0) else { Issue.record("no break"); return }
        try finish(second, at: 60)
        // A repair keeps it and its alarm, though its turn is another one by now.
        try repair(70)
        #expect(try dueAlarm() == due)
        #expect(try !store.needsRepair(now: at(80), calendar: calendar))
        guard case .ringing(let id, _) = try contact(due, after: 2101) else { Issue.record("no break"); return }
        #expect(try store.record(id)?.squatsTarget == 20)
        try finish(id, at: 2130)
        #expect(try asked() == ["squats", "walk", "squats"])
    }

    @Test func anotherNumberReachesAHeldBreak() throws {
        try takeTurns([.squats, .pushups])
        try sync([(900, 2100)], at: -7100)
        var s = try #require(try store.schedule())
        s.mission = .squats
        s.squatReps = 5
        _ = try store.save(s, system: store.registeredAlarmIDs(), now: at(-7000), calendar: calendar)
        #expect(try value("SELECT squats_target FROM breaks WHERE status = 'scheduled'") == 5)
        #expect(try value("SELECT count(*) FROM breaks WHERE status = 'scheduled'") == 1)
    }

    /// A walk that takes its turn must count from the answer to its alarm, like any other.
    @Test func stepsCountFromTheAnswerAlsoInTurns() throws {
        try takeTurns([.squats, .walk])
        guard case .ringing(let walk, _) = try contact(alarm(600), after: 3) else { Issue.record("no break"); return }
        #expect(try store.record(walk)?.isWalk == true)
        #expect(try store.record(walk)?.startedAt == at(3))
    }
}
