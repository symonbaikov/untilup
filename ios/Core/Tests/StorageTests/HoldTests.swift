import Core
import Foundation
import Testing
@testable import Storage

/// 9:40, 10:00, 10:20 and 10:40; `slot` is 10:00.
extension StorageTests {
    func hold(_ minutes: Int, at seconds: Double) throws -> Hold? {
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
        try store.recordMissedSlots(now: at(1500), calendar: calendar)
        #expect(try statuses() == ["missed", "scheduled"])  // 9:40, and the one to come
        guard case .ringing(let id, _) = try contact(dueAlarm(), after: 1565)
        else { Issue.record("no break"); return }
        #expect(try store.record(id)?.isEarly(at: at(1565)) == false)
        try finishSet(id, at: 1600)
        try repair(1601)
        #expect(try day(1601).slots == 3)
        #expect(try day(1601).completed == 1)
        #expect(try day(1601).hold == nil)
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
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
        #expect(try day(761).upcoming == [at(2400)])
        #expect(try day(761).slots == 3)
    }

    @Test func aBreakThatWaitedAndWasIgnoredIsMissed() throws {
        _ = try slotAlarm()
        _ = try hold(30, at: -290)
        let alarm = try dueAlarm()
        try store.recordMissedSlots(now: at(1560 + 301), calendar: calendar)
        try repair(1560 + 301)
        #expect(try statuses() == ["missed", "missed"])
        // It was still ringing: it can be answered.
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
        #expect(try store.beginHold(minutes: 30, now: at(3000), calendar: calendar) == nil)
        _ = try contact(slotAlarmAgain(600), after: 5)
        #expect(try store.beginHold(minutes: 30, now: at(10), calendar: calendar) == nil)
        _ = try store.skipOpenBreaks(now: at(20))
        try change(at: 30) { $0.enabled = false }
        #expect(try store.beginHold(minutes: 30, now: at(40), calendar: calendar) == nil)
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
        #expect(try hold(90, at: -290) == Hold(until: at(5160), hasBreak: false, isFromCalendar: false))
        #expect(try day(-200).upcoming.isEmpty)
        try repair(5200)
        #expect(try value("SELECT count(*) FROM alarm_registrations WHERE kind = 'due'") == 0)
        try store.recordMissedSlots(now: at(9000), calendar: calendar)
        #expect(try statuses() == ["completed"])
        #expect(try ringDays() == [580: 127, 600: 127, 620: 127, 640: 127])
    }

    /// The same, but the meeting is over at 10:30.
    @Test func aMeetingThatDidNotOutlastWorkStillOwesItsBreak() throws {
        _ = try slotAlarm()
        _ = try hold(90, at: -290)
        _ = try #require(try store.endHold(now: at(1800), calendar: calendar))
        #expect(try store.openBreak()?.scheduledAt == at(1800))
        _ = try store.skipOpenBreaks(now: at(1810))
        try store.recordMissedSlots(now: at(1850), calendar: calendar)
        #expect(try statuses() == ["missed", "skipped"])  // 9:40, and the one that waited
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

        #expect(try store.beginHold(minutes: 90, now: at(360), calendar: calendar) == Hold(until: at(5760), hasBreak: false, isFromCalendar: false))
        #expect(try store.needsRepair(system: system, now: at(361), calendar: calendar))
        let change = try store.repair(system: system, now: at(361), calendar: calendar)
        #expect(moved.isSubset(of: change.cancel))
        #expect(try !store.needsRepair(system: system.subtracting(change.cancel), now: at(362), calendar: calendar))
    }

    /// The phone as it is: the app looks whether there is work, and only then changes its alarms.
    @Test(arguments: 1...5) func nothingRingsInAHold(seed: UInt64) throws {
        var random = Noise(state: seed &+ 77)
        let hours = Schedule(
            workDays: .everyDay, startMinute: 560, endMinute: [900, 1080, 1320].randomElement(using: &random)!,
            interval: [20, 30, 45, 60].randomElement(using: &random)!)
        let start = calendar.startOfDay(for: slot)
        var slots: [UUID: SlotAlarm] = [:], single: [UUID: Date] = [:], hold: Hold?, holds = 0
        func set(_ grace: GraceChange?) {
            grace?.stale.forEach { single[$0] = nil }
            if let grace { single[grace.id] = grace.at }
        }
        func move(_ now: Date) throws {
            let system = Set(slots.keys).union(single.keys)
            guard try store.needsRepair(system: system, now: now, calendar: calendar) else { return }
            let change = try store.repair(system: system, now: now, calendar: calendar)
            for id in change.cancel { slots[id] = nil; single[id] = nil }
            change.add.forEach { slots[$0.id] = $0 }
            change.due.forEach { single[$0.id] = $0.at }
        }
        try store.save(hours, system: [], now: start, calendar: calendar).add.forEach { slots[$0.id] = $0 }
        for quarter in 1..<(2 * 5760) where quarter / 4 % 1440 >= 540 {
            let now = start.addingTimeInterval(Double(quarter) * 15), later = now.addingTimeInterval(6)
            let c = calendar.dateComponents([.weekday, .hour, .minute], from: now)
            var rings = single.filter { $0.value <= now }.map(\.key)
            rings.forEach { single[$0] = nil }
            if quarter % 4 == 0 {
                rings += slots.values.filter {
                    $0.minute == c.hour! * 60 + c.minute! && $0.workDays.contains(calendarWeekday: c.weekday!)
                }.map(\.id)
            }
            if let until = hold?.until, now >= until { hold = nil }
            #expect(hold == nil || rings.isEmpty, "rang at \(now), quiet until \(hold!.until)")
            if let id = rings.first, Int.random(in: 0..<5, using: &random) > 0 {
                switch try store.recordContact(alarmID: id, now: later, calendar: calendar) {
                case .ringing(_, let grace): set(grace)
                case .alreadyHandled(let open): set(try store.renewGrace(open, now: later))
                case .test, .ignored: break
                }
                try move(later)
            }
            guard Int.random(in: 0..<12, using: &random) == 0 else { continue }
            try store.missAbandonedBreaks(now: later).forEach { single[$0] = nil }
            try store.recordMissedSlots(now: later, calendar: calendar)
            if let open = try store.openBreak() {
                let gone: [UUID]
                switch Int.random(in: 0..<4, using: &random) {
                case 0: gone = try store.useMeetingPass(open.id, now: later, calendar: calendar) ?? []
                case 1: gone = try store.skipOpenBreaks(now: later)
                default:
                    guard case .completed(let alarms) = try store.saveReps(
                        open.id, .squats, done: 10, now: later, calendar: calendar)
                    else { Issue.record("not done"); return }
                    gone = alarms
                }
                gone.forEach { single[$0] = nil }
            } else if hold != nil {
                if Int.random(in: 0..<10, using: &random) == 0 {
                    set(try store.endHold(now: later, calendar: calendar))
                    hold = nil
                }
            } else if let next = try store.beginHold(minutes: 90, now: later, calendar: calendar) {
                hold = next
                holds += 1
            }
            try move(later)
        }
        #expect(holds > 0)
    }

    /// Three days, minute by minute: holds, early starts, answers and changes of mind.
    @Test(arguments: 1...20) func holdsAddUp(seed: UInt64) throws {
        var random = Noise(state: seed &+ 1000)
        var hours = Schedule(workDays: .everyDay, startMinute: 560, endMinute: 780, interval: 20)
        hours.interval = [20, 30, 45].randomElement(using: &random)!
        let start = calendar.startOfDay(for: slot)
        var slots: [UUID: SlotAlarm] = [:], dues: [UUID: Date] = [:]
        var held: [ClosedRange<Date>] = [], running: ClosedRange<Date>?
        var holds = 0, rang = 0, moves = 0
        // By the day: as the schedule says, until a late break moves the rest.
        var plan = (0..<3).map { hours.slots(on: start.addingTimeInterval(Double($0) * 86400), calendar: calendar) }
        func today(_ time: Date) -> Int { Int(time.timeIntervalSince(start) / 86400) }
        func isJustAfter(_ time: Date) -> Bool {
            held.contains { time > $0.upperBound && time < $0.upperBound.addingTimeInterval(BreakStore.rest) }
        }
        func finish(_ open: BreakRecord, _ now: Date) throws {
            let due = open.scheduledAt, day = today(now)
            guard !open.isExtra, now.timeIntervalSince(due) > 120 else { return }
            let next = BreakStore.wholeMinute(now.addingTimeInterval(Double(hours.interval) * 60))
            guard let first = try plan[day].first(where: { try $0 > due && !isJustAfter($0) && !done($0) }),
                first < next, now.timeIntervalSince(first) < 300
            else { return }
            let end = start.addingTimeInterval(Double(day) * 86400 + Double(hours.endMinute) * 60)
            plan[day] = plan[day].filter { $0 <= due } + stride(from: next, to: end, by: Double(hours.interval) * 60)
            moves += 1
        }

        func apply(_ change: SlotChanges) {
            for id in change.cancel { slots[id] = nil; dues[id] = nil }
            change.add.forEach { slots[$0.id] = $0 }
            change.due.forEach { dues[$0.id] = $0.at }
            #expect(change.lost == 0)
        }
        func done(_ time: Date) throws -> Bool {
            try value("SELECT count(*) FROM breaks WHERE scheduled_at = \(time.ms) AND status <> 'scheduled'") == 1
        }
        func worksAt(_ time: Date) -> Bool {
            time <= calendar.startOfDay(for: time).addingTimeInterval(Double(hours.endMinute) * 60)
        }
        /// A break waits for a hold that held one nobody did early.
        func waits(_ hold: ClosedRange<Date>, until limit: Date) throws -> Bool {
            try plan[today(hold.lowerBound)].contains {
                try hold.contains($0) && $0 <= limit && !done($0)
            }
        }

        apply(try store.save(hours, system: [], now: start, calendar: calendar))
        // Nothing can happen at night.
        for minute in 1..<(3 * 1440) where (520..<900).contains(minute % 1440) {
            let now = start.addingTimeInterval(Double(minute) * 60)
            let c = calendar.dateComponents([.weekday, .hour, .minute], from: now)
            for alarm in slots.values
            where alarm.minute == c.hour! * 60 + c.minute! && alarm.workDays.contains(calendarWeekday: c.weekday!) {
                #expect(running == nil, "rang in a meeting")
                if Bool.random(using: &random) {
                    _ = try store.recordContact(alarmID: alarm.id, now: now.addingTimeInterval(5), calendar: calendar)
                }
            }
            if let hold = running, hold.upperBound == now {
                let ringing = dues.filter { $0.value == now }
                let isDue = try waits(hold, until: now) && !done(now) && worksAt(now)
                #expect(ringing.count == (isDue ? 1 : 0))
                rang += ringing.count
                running = nil
                if let id = ringing.keys.first, Bool.random(using: &random) {
                    guard case .ringing = try store.recordContact(
                        alarmID: id, now: now.addingTimeInterval(5), calendar: calendar)
                    else { Issue.record("the due alarm asked for nothing"); return }
                }
            } else {
                for (id, _) in dues.filter({ $0.value == now }) {
                    #expect(plan[today(now)].contains(now) && running == nil, "rang for no break")
                    if Bool.random(using: &random) {
                        _ = try store.recordContact(alarmID: id, now: now.addingTimeInterval(5), calendar: calendar)
                    }
                }
            }
            guard (520..<800).contains(minute % 1440), Int.random(in: 0..<5, using: &random) == 0 else { continue }
            let later = now.addingTimeInterval(20)
            switch Int.random(in: 0..<8, using: &random) {
            case 0, 1:
                let length = [30, 60, 90].randomElement(using: &random)!
                if let hold = try store.beginHold(minutes: length, now: later, calendar: calendar) {
                    #expect(running == nil)
                    running = later...hold.until
                    held.append(later...hold.until)
                    holds += 1
                }
            case 2:
                let hold = running, grace = try store.endHold(now: later, calendar: calendar)
                if let hold {
                    // One done early at the very end stands for it.
                    let isDue = try waits(hold, until: later) && !done(hold.upperBound) && worksAt(later)
                    #expect((grace != nil) == isDue)
                    held[held.count - 1] = hold.lowerBound...later
                    running = nil
                } else {
                    #expect(grace == nil)
                }
            case 3: _ = try store.beginEarly(now: later, calendar: calendar)
            case 4: _ = try store.skipOpenBreaks(now: later)
            case 5: _ = try store.missAbandonedBreaks(now: later)
            default:
                if let open = try store.openBreak() {
                    try finish(open, later)
                    _ = try store.saveReps(open.id, .squats, done: 10, now: later, calendar: calendar)
                }
            }
            try store.recordMissedSlots(now: later, calendar: calendar)
            apply(try store.repair(
                system: Set(slots.keys).union(dues.keys).union(store.registeredAlarmIDs()), now: later,
                calendar: calendar))
            #expect(try !store.needsRepair(now: later, calendar: calendar))
            let day = try store.summary(now: later, calendar: calendar)
            #expect((day.hold != nil) == (running != nil))
        }

        let end = start.addingTimeInterval(3 * 86400)
        _ = try store.missAbandonedBreaks(now: end)
        try store.recordMissedSlots(now: end, calendar: calendar)
        #expect(try value("SELECT count(*) FROM breaks WHERE status IN ('scheduled', 'ringing', 'mission')") == 0)
        for day in 0..<3 {
            for slot in plan[day] {
                let inHold = held.contains { $0.contains(slot) }
                let justAfter = held.contains {
                    slot > $0.upperBound && slot < $0.upperBound.addingTimeInterval(BreakStore.rest)
                }
                let missed: Int? = try value(
                    "SELECT count(*) FROM breaks WHERE scheduled_at = \(slot.ms) AND created_at >= scheduled_at")
                if inHold { #expect(missed == 0, "a held break was recorded") }
                if !inHold, !justAfter { #expect(try done(slot), "a break got lost") }
            }
        }
        #expect(holds > 0)
        if seed == 1 { print("HOLDS \(holds) rang \(rang) moves \(moves)") }
    }
}
