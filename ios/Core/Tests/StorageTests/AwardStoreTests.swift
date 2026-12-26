import Core
import Foundation
import GRDB
import Testing
@testable import Storage

/// 9:40, 10:00, 10:20 and 10:40; `slot` is 10:00.
extension StorageTests {
    func medals() throws -> Set<String> {
        try store.db.read { try String.fetchSet($0, sql: "SELECT medal_code FROM medal_awards") }
    }

    private func answer(_ alarm: UUID, after seconds: Double) throws -> UUID {
        guard case .ringing(let id, _) = try contact(alarm, after: seconds) else { throw CancellationError() }
        return id
    }

    @Test func aBreakHeldToTheEndIsAfterTheMeeting() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        try finishSet(answer(dueAlarm(), after: 1565), at: 1600)
        #expect(try medals() == ["breaks_1", "after_meeting"])
    }

    @Test func aMeetingEndedByHandCountsToo() throws {
        _ = try slotAlarm()
        _ = try hold(60, at: -290)
        _ = try store.endHold(now: at(720), calendar: calendar)
        try finishSet(#require(try store.openBreak()).id, at: 760)
        #expect(try medals().contains("after_meeting"))
    }

    @Test func aMeetingThatOutlastedWorkCountsToo() throws {
        _ = try slotAlarm()
        _ = try hold(90, at: -290)  // until 11:26, work ends at 11:00
        _ = try store.endHold(now: at(720), calendar: calendar)
        try finishSet(#require(try store.openBreak()).id, at: 760)
        #expect(try medals().contains("after_meeting"))
    }

    @Test func aMeetingThatMovedCountsAtItsNewEnd() throws {
        _ = try slotAlarm()
        try store.syncEvents([DateInterval(start: at(-60), end: at(600))], now: at(-600), calendar: calendar)
        try store.syncEvents([DateInterval(start: at(-60), end: at(900))], now: at(60), calendar: calendar)
        try repair(61)
        try finishSet(answer(dueAlarm(), after: 905), at: 940)
        #expect(try medals().contains("after_meeting"))
    }

    @Test func otherBreaksAreNotAfterAMeeting() throws {
        _ = try slotAlarm()
        // Nothing was held.
        _ = try hold(30, at: -7000)
        _ = try store.endHold(now: at(-6000), calendar: calendar)
        try finish([580])
        // The one due after a meeting still to come, done before it.
        try store.syncEvents([DateInterval(start: at(-60), end: at(600))], now: at(-1000), calendar: calendar)
        try finishSet(begin(-900), at: -800)
        // The next slot, after the meeting is over.
        try finish([640])
        #expect(try medals() == ["breaks_1"])
        #expect(try value("SELECT count(*) FROM breaks WHERE status = 'completed'") == 3)
    }

    @Test func earlyMeansBeforeItsTime() throws {
        func early() throws -> Int? {
            try store.totals(now: at(9000), calendar: calendar).goals.first { $0.award == .ahead }?.done
        }
        _ = try slotAlarm()
        try finishSet(begin(-300), at: -200)  // takes 10:00
        #expect(try early() == 1)
        try finishSet(begin(1190), at: 1230)  // takes 10:20 and is not done by then
        #expect(try early() == 1)
        try finish([640])
        #expect(try early() == 1)
        try finishSet(begin(8000), at: 8040)  // an extra one
        #expect(try early() == 1)
    }

    @Test func onlyABreakThatRangOnceIsOnTheFirstRing() throws {
        func first() throws -> Int? {
            let goals = try store.totals(now: at(9000), calendar: calendar).goals
            return goals.first { $0.award == .firstRing }?.done
        }
        // The medal before it is out of the way.
        _ = try slotAlarm()
        try store.db.write { try $0.execute(sql: "INSERT INTO medal_awards VALUES ('m', 'ahead', NULL, 1, 1, 1)") }
        try finishSet(begin(-1500), at: -1400)
        #expect(try first() == 0)
        let id = try answer(slotAlarmAgain(600), after: 0)
        let grace = try #require(UUID(uuidString: value("SELECT id FROM alarm_registrations WHERE kind = 'grace'") ?? ""))
        _ = try contact(grace, after: 91)
        try finishSet(id, at: 120)
        #expect(try first() == 0)
        try finishSet(answer(slotAlarmAgain(620), after: 1200), at: 1230)
        #expect(try first() == 1)
    }

    /// Seconds from the alarm to the start of the set: ten are enough, eleven are not.
    @Test(arguments: [(0.0, true), (10, true), (11, false)])
    func aSetBegunAtOnceIsLightning(seconds: Double, isQuick: Bool) throws {
        let id = try answer(slotAlarm(), after: 0)
        _ = try store.startMission(id, now: at(seconds))
        #expect(try !medals().contains("lightning"))  // not before it is done
        try finishSet(id, at: 60)
        #expect(try medals().contains("lightning") == isQuick)
    }

    /// Nothing rang for the first two, and a walk begins with the answer.
    @Test func onlyASetAfterItsAlarmIsLightning() throws {
        _ = try slotAlarm()
        for now in [-1.0, 8000] {
            let id = try begin(now)
            _ = try store.startMission(id, now: at(now + 1))
            try finishSet(id, at: now + 40)
        }
        var walks = schedule
        walks.mission = .walk
        _ = try store.save(walks, system: store.registeredAlarmIDs(), now: at(8100), calendar: calendar)
        guard case .ringing(let id, _) = try contact(slotAlarmAgain(600), after: 86400) else { throw CancellationError() }
        _ = try store.startMission(id, now: at(86402))
        _ = try store.finishWalkByHand(id, now: at(86500), calendar: calendar)
        #expect(try value("SELECT count(*) FROM breaks WHERE status = 'completed'") == 3)
        #expect(try !medals().contains("lightning"))
    }

    @Test func breaksCountedByHandAndSaidWalksCount() throws {
        _ = try slotAlarm()
        for i in 0..<9 {
            let now = -1490 + Double(i) * 60
            _ = try store.saveReps(begin(now), .squats, done: 10, byHand: true, now: at(now + 9), calendar: calendar)
        }
        #expect(try !medals().contains("breaks_10"))
        var walks = schedule
        walks.mission = .walk
        _ = try store.save(walks, system: store.registeredAlarmIDs(), now: at(8000), calendar: calendar)
        let id = try begin(8100)
        _ = try store.finishWalkByHand(id, now: at(8170), calendar: calendar)
        #expect(try store.awards(for: id, now: at(8171), calendar: calendar).map(\.award) == [.breaks(10)])
        #expect(try medals().isDisjoint(with: ["reps_100"]))
        #expect(try store.totals(now: at(8200), calendar: calendar).reps == 0)
    }

    /// In a break of both, only what the camera saw of the squats adds to the height.
    @Test func squatsCountedByHandAreKeptApart() throws {
        var both = schedule
        both.mission = .both
        _ = try store.save(both, system: [], now: at(-7200), calendar: calendar)
        let id = try begin(-1500)
        _ = try store.saveReps(id, .squats, done: 7, now: at(-1490), calendar: calendar)
        _ = try store.saveReps(id, .squats, done: 10, byHand: true, now: at(-1480), calendar: calendar)
        _ = try store.saveReps(id, .pushups, done: 10, byHand: true, now: at(-1470), calendar: calendar)
        let totals = try store.totals(now: at(-1400), calendar: calendar)
        #expect(totals.reps == 7)
        #expect(totals.goals.first { $0.award == .climb(.eiffelTower) }?.done == 7)
        #expect(totals.goals.first { $0.award == .reps(100) }?.done == 7)
    }

    /// Given once, however good the day gets, and the medal shows the best of it.
    @Test func aRecordDayIsOneMedalAndGrows() throws {
        for day in -6 ..< -1 {
            _ = try store.save(schedule, system: store.registeredAlarmIDs(), now: at(Double(day) * 86400 - 7200), calendar: calendar)
            try finishSet(begin(Double(day) * 86400 - 1500), at: Double(day) * 86400 - 1450)
        }
        var news: [Int] = []
        for i in 0..<4 {
            let now = -1500 + Double(i) * 60, id = try begin(now)
            try finishSet(id, at: now + 30)
            news.append(try store.awards(for: id, now: at(now + 31), calendar: calendar).count {
                if case .bestDay = $0.award { true } else { false }
            })
        }
        #expect(news == [0, 1, 0, 0])
        let records = try store.totals(now: at(0), calendar: calendar).awards.filter { $0.value != nil }
        #expect(records.map(\.value) == [4])
    }

    @Test func medalsAreNeverTakenBackAndUnknownOnesDoNoHarm() throws {
        _ = try slotAlarm()
        try finish([580])
        try store.db.write {
            try $0.execute(sql: "INSERT INTO medal_awards VALUES ('m', 'reps_10000', NULL, 1, 1, 1), ('n', 'from_later', NULL, 1, 1, 1)")
        }
        try store.giveAwards(now: at(5), calendar: calendar)
        #expect(try store.totals(now: at(6), calendar: calendar).awards.map(\.award) == [.breaks(1), .reps(10000)])
    }

    /// 25 came after 50 was given: with the day it was reached, and not as news.
    @Test func stepsAddedLaterAreGivenForThePast() throws {
        _ = try slotAlarm()
        for i in 0..<60 { try finishSet(begin(9000 + Double(i) * 60), at: 9030 + Double(i) * 60) }
        try store.db.write { try $0.execute(sql: "DELETE FROM medal_awards WHERE medal_code = 'breaks_25'") }
        try store.giveAwards(now: at(15000), calendar: calendar)
        let totals = try store.totals(now: at(15000), calendar: calendar)
        #expect(totals.awards.first { $0.award == .breaks(25) }?.at == at(9030 + 24 * 60))
        #expect(totals.awards.contains { $0.award == .breaks(50) })
        #expect(totals.goals.first { $0.award == .breaks(75) }?.done == 60)
        let next = try begin(15100)
        try finishSet(next, at: 15130)
        #expect(try store.awards(for: next, now: at(15131), calendar: calendar).allSatisfy { $0.award != .breaks(25) })
    }

    @Test func hidingStreaksIsRememberedWhenTheScheduleChanges() throws {
        _ = try slotAlarm()
        #expect(try !store.hidesStreaks())
        try store.setHidesStreaks(true)
        _ = try slotAlarm()
        #expect(try store.hidesStreaks())
    }

    @Test func hidingTheBoarIsRememberedWhenTheScheduleChanges() throws {
        #expect(try !store.hidesBoar())
        _ = try slotAlarm()
        #expect(try !store.hidesBoar())
        try store.setHidesBoar(true)
        _ = try slotAlarm()
        #expect(try store.hidesBoar())
    }

    @Test func theSoundIsRememberedWhenTheScheduleChanges() throws {
        #expect(try store.alarmSound() == nil)
        _ = try slotAlarm()
        #expect(try store.alarmSound() == nil)
        try store.setAlarmSound("oink-house")
        _ = try slotAlarm()
        #expect(try store.alarmSound() == "oink-house")
        try store.setAlarmSound(nil)
        #expect(try store.alarmSound() == nil)
    }

    /// Three years of nine breaks a work day, with meetings. Read again with each break and each screen.
    @Test func threeYearsOfBreaksStaysFast() throws {
        _ = try slotAlarm()
        try store.db.write { db in
            for day in 1...1095 where day % 7 < 5 {
                let date = calendar.localDate(at(Double(-day) * 86400))
                for i in 0..<9 {
                    let due = at(Double(-day) * 86400 + Double(i) * 1200).ms
                    try db.execute(sql: """
                        INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target, pushups_target,
                          squats_done, ring_count, ended_at, created_at, updated_at)
                        VALUES (?, 'slot', ?, ?, 'GMT', 'completed', 10, 0, 10, 1, ?, ?, 0)
                        """, arguments: [UUID().uuidString, due, date, due + 60000, due])
                }
                try Self.hold(at(Double(-day) * 86400), db)
            }
        }
        try store.giveAwards(now: at(0), calendar: calendar)
        let clock = ContinuousClock(), start = clock.now
        for _ in 0..<5 {
            try store.giveAwards(now: at(0), calendar: calendar)
            _ = try store.totals(now: at(0), calendar: calendar)
        }
        let each = (clock.now - start) / 5
        print("medals after three years: \(each)")
        #expect(each < .milliseconds(600))  // a debug build on a Mac
        #expect(try store.totals(now: at(0), calendar: calendar).awards.count > 40)
        // For the widget, with each look at the app.
        let widget = try clock.measure { for _ in 0..<5 { _ = try store.glance(now: at(0), calendar: calendar) } } / 5
        print("widget after three years: \(widget)")
        #expect(widget < .milliseconds(200))
    }

    private static func hold(_ start: Date, _ db: Database) throws {
        try BreakStore.addHold(source: "calendar", from: start, to: start.addingTimeInterval(600), now: start, db)
    }

    /// The version on the phone. Nothing says which reps of a break of both were counted by hand.
    @Test func theFourthVersionIsUpgraded() throws {
        let db = try DatabaseQueue()
        try Migrations.migrator.migrate(db, upTo: "v4")
        try db.write { db in
            try db.execute(sql: """
                INSERT INTO schedule VALUES ('s', 1, 127, 560, 660, 20, 'both', 1, 5, \(at(-86400).ms), 7, 1);
                INSERT INTO breaks (id, source, scheduled_at, local_date, zone_id, status, squats_target, pushups_target,
                  squats_done, pushups_done, by_hand, ring_count, ended_at, created_at, updated_at)
                VALUES ('\(UUID().uuidString)', 'slot', \(at(-1200).ms), '2026-12-22', 'GMT', 'completed', 10, 10, 10, 10, 13, 1,
                    \(at(-1100).ms), 0, 0),
                  ('\(UUID().uuidString)', 'slot', \(slot.ms), '2026-12-22', 'GMT', 'completed', 10, 0, 10, 0, 2, 1,
                    \(at(60).ms), 0, 0);
                """)
        }
        let new = try BreakStore(db)
        #expect(try db.read { try Int.fetchAll($0, sql: "SELECT squats_by_hand FROM breaks ORDER BY scheduled_at") } == [10, 2])
        try new.giveAwards(now: at(100), calendar: calendar)
        let totals = try new.totals(now: at(100), calendar: calendar)
        #expect(totals.awards.map(\.award) == [.breaks(1)])
        #expect(totals.awards.first?.at == at(-1100))
        #expect(totals.reps == 15)
        #expect(totals.goals.first { $0.award == .climb(.eiffelTower) }?.done == 8)
    }
}
