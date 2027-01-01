import Core
import Foundation
import GRDB
import Storage
import Testing
@testable import Breaks

private struct Noise: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

@MainActor private final class Clock { var now = Date(timeIntervalSince1970: 1_798_416_000) }  // Monday, 28 December 2026

@MainActor private final class Meetings: BusyTimes {
    var access = PermissionCard.Status.granted
    var events: [DateInterval] = []
    func ask() async {}
    func between(_ start: Date, and end: Date) -> [DateInterval] { events.filter { $0.end > start && $0.start < end } }
}

/// Days of the app as it is, with alarms that ring by themselves, and people who answer, do not answer, come late, put it
/// off, begin and leave. What must hold is worked out here from what rang and what was pressed, not asked of the store.
extension InOrder { @MainActor @Suite struct RandomDays {
    private final class Person {
        /// The break that rang, and since when it waits.
        var waits: Date?
        /// When the last one was answered, until the schedule is changed.
        var answered: Date?
        /// Time off: nothing may ring at all.
        var isOff = false
        var wasOff = false
        /// Nothing may ring.
        var quiet: ClosedRange<Date>?
        /// The user wants a break then, though work is over.
        var late: Date?
        var isOpen = false
        /// The user said that the meeting is over.
        var isOver = false
        /// How today's breaks ended, by the names in the history.
        var ends: [String: Int] = [:]
        var rang = 0, late9 = 0, putOff = 0, asked = 0, ended = 0
    }

    /// `TEST_RUNNER_WHOLE=1`: a fault is told with everything before it.
    private nonisolated static let isWhole = ProcessInfo.processInfo.environment["WHOLE"] != nil

    /// `TEST_RUNNER_SEEDS=31-90 xcodebuild test…` for others than usual.
    nonisolated static var seeds: ClosedRange<UInt64> {
        let given = ProcessInfo.processInfo.environment["SEEDS"]?.split(separator: "-").compactMap { UInt64($0) } ?? []
        return given.count == 2 ? given[0]...given[1] : 1...30
    }

    @Test(arguments: seeds) func oneBreakWaitsUntilItIsAnswered(seed: UInt64) async throws {
        NSTimeZone.default = TimeZone(secondsFromGMT: 0)!
        let calendar = Calendar.current
        var random = Noise(state: seed)
        func chance(_ part: Double) -> Bool { Double.random(in: 0..<1, using: &random) < part }
        let clock = Clock(), ringer = Ringer(), meetings = Meetings(), person = Person()
        let store = try BreakStore(DatabaseQueue())
        let service = AlarmService(store: store, backend: ringer) { clock.now }
        let model = AppModel(store: store, service: service, calendar: meetings, steps: NoSteps())
        var plan = Schedule(
            workDays: .everyDay, startMinute: 540, endMinute: [700, 760, 840].randomElement(using: &random)!,
            interval: [20, 30, 45].randomElement(using: &random)!)
        let first = clock.now
        var log: [String] = []
        func note(_ text: String) { log.append("\(clock.now.formatted(.iso8601.time(includingFractionalSeconds: false))) \(text)") }
        func settle() async { for _ in 0..<40 { await Task.yield() } }
        func workEnd() -> Date { calendar.startOfDay(for: clock.now).addingTimeInterval(Double(plan.endMinute) * 60) }
        /// What follows from the first fault says nothing new.
        var isBroken = false, wasChecked = 0
        func fail(_ text: String, _ line: Int = #line) {
            guard !isBroken else { return }
            isBroken = true
            print("BAD seed \(seed) \(text) @\(line)"); Issue.record("seed \(seed), \(text), line \(line)\n\(log.suffix(Self.isWhole ? 400 : 14).joined(separator: "\n"))")
        }

        /// What is true at any moment.
        func check(_ line: Int = #line) async throws {
            // Begun early and left: once its time has come it waits like any other.
            if person.waits == nil, let open = try store.openBreak(), !open.isExtra, !open.isEarly(at: clock.now) { person.waits = open.scheduledAt }
            let today = try store.summary(now: clock.now), now = clock.now
            if let waits = person.waits {
                if today.waiting != waits { fail("waits since \(waits), the app says \(String(describing: today.waiting))", line) }
                if !today.upcoming.isEmpty { fail("a countdown while a break waits", line) }
                let later = try await store.db.read {
                    try Int.fetchOne($0, sql: "SELECT count(*) FROM breaks WHERE status <> 'scheduled' AND scheduled_at > ?1 AND scheduled_at <= ?2 AND coalesce(ended_at, ?2) >= ?1",
                        arguments: [Int64(waits.timeIntervalSince1970 * 1000), Int64(now.timeIntervalSince1970 * 1000)])!
                }
                if later > 0, try store.openBreak() != nil { fail("a second break while one waits", line) }
                if person.isOpen, model.current?.scheduledAt != waits { fail("the app is open, and the break is not on screen", line) }
            } else if try store.openBreak() == nil {
                if today.waiting != nil { fail("nothing rang, and a break waits since \(today.waiting!)", line) }
                // What the app counts down to is what the system rings.
                var rings: Date? { ringer.set.values.compactMap { ringer.next($0, after: now) }.filter { calendar.isDate($0, inSameDayAs: now) }.min() }
                // The alarms are set a moment after the answer.
                for _ in 0..<100 where rings != today.upcoming.first { try await Task.sleep(for: .milliseconds(5)) }
                let over = try await store.db.read {
                    try Int.fetchOne($0, sql: "SELECT count(*) FROM breaks WHERE source = 'slot' AND status <> 'scheduled' AND local_date = date(?, 'unixepoch')",
                        arguments: [now.timeIntervalSince1970])!
                }
                if today.slots != over + today.upcoming.count, !person.isOff { fail("\(today.slots) breaks today, \(over) are over and \(today.upcoming.count) to come", line) }
                if rings != today.upcoming.first { fail("rings at \(String(describing: rings)), says \(String(describing: today.upcoming.first))", line) }
            }
            let unknown = try Set(ringer.set.keys).subtracting(store.registeredAlarmIDs()).subtracting(ringer.loud)
            if !unknown.isEmpty { fail("\(unknown.count) alarms nobody knows", line) }
        }
        func answer(_ what: String, as status: String) {
            note(what)
            person.ends[status, default: 0] += 1
            if person.waits.map({ clock.now.timeIntervalSince($0) > 540 }) == true { person.late9 += 1 }
            person.waits = nil
            person.answered = clock.now
        }
        /// The break on screen, or the whole day, is put off.
        func putOff() async {
            let minutes = [30, 60, 90].randomElement(using: &random)!, until = clock.now.addingTimeInterval(Double(minutes) * 60)
            let end = workEnd(), hadOne = person.waits != nil
            let question = model.outlastsWork(minutes: minutes)
            let goesOn = meetings.events.contains { $0.start <= until && $0.end > until }
            if !goesOn, (question != nil) != (until.addingTimeInterval(59) > end.addingTimeInterval(1) && (hadOne || !model.today.upcoming.isEmpty)),
                abs(until.timeIntervalSince(end)) > 60 { fail("asked: \(question != nil)") }
            if question != nil {
                person.asked += 1
                switch Int.random(in: 0..<3, using: &random) {
                case 0: return note("back")
                case 1:
                    await model.endDay()
                    if hadOne { answer("skip and end the day", as: "skipped") } else { note("end the day") }
                    person.ended += 1
                    if !model.today.upcoming.isEmpty || model.today.waiting != nil { fail("the day is not over") }
                    return
                default: await model.hold(minutes: minutes, afterWork: true)
                }
            } else {
                await model.hold(minutes: minutes)
            }
            guard let hold = model.today.hold else { return fail("no hold, current \(String(describing: model.current)), had \(hadOne), until \(until), error \(model.error ?? "")") }
            note("quiet until \(hold.until), \(hold.hasBreak ? "then a break" : "no break")")
            person.putOff += 1
            if hadOne || question != nil, !hold.hasBreak { fail("the break is gone") }
            if question != nil { person.late = hold.until }
            person.quiet = clock.now...hold.until
            person.waits = nil
        }

        /// One that waited until midnight is missed, and nothing else is.
        func yesterday(_ ends: [String: Int]) throws {
            let rows = try store.db.read {
                try Row.fetchAll($0, sql: "SELECT status, count(*) FROM breaks WHERE source = 'slot' AND local_date = date(?, 'unixepoch') GROUP BY status",
                    arguments: [clock.now.timeIntervalSince1970 - 86400])
            }
            let written = Dictionary(uniqueKeysWithValues: rows.map { ($0[0] as String, $0[1] as Int) })
            if written != ends { fail("yesterday: \(ends), written down: \(written)") }
        }

        try await service.save(plan)
        await settle()
        for day in 0..<3 {
            clock.now = first.addingTimeInterval(Double(day) * 86400 + 8 * 3600 + 50 * 60)
            // Nobody looked since yesterday. What waited then is missed.
            if person.waits != nil { person.ends["missed", default: 0] += 1 }
            let ends = person.ends
            person.ends = [:]
            person.waits = nil; person.answered = nil; person.quiet = nil; person.late = nil
            person.isOpen = false
            person.isOver = false
            ringer.loud.forEach(ringer.stop)
            if model.current != nil, model.step == .done { model.leaveDone() }
            let start = clock.now
            if chance(0.5) {
                let begin = start.addingTimeInterval(Double(Int.random(in: 1...10, using: &random)) * 900 - 300)
                meetings.events = [DateInterval(start: begin, duration: Double([30, 60, 240].randomElement(using: &random)!) * 60)]
            } else { meetings.events = [] }
            await model.setWaitsForEvents(true)
            await model.activate()
            if try store.openBreak() != nil { fail("a break of yesterday is still on") }
            try yesterday(ends)
            note("day \(day), every \(plan.interval) until \(plan.endMinute), meeting \(meetings.events)")
            // Until long after work, and until one that was put off has rung.
            while clock.now < max(workEnd().addingTimeInterval(5700), person.quiet?.upperBound.addingTimeInterval(900) ?? .distantPast), !isBroken {
                let before = clock.now
                clock.now = before.addingTimeInterval(15)
                let now = clock.now, began = ringer.pass(from: before, to: now)
                let meeting = meetings.events.first { $0.start.addingTimeInterval(90) < now && now < $0.end && !person.isOver }
                if let quiet = person.quiet, now >= quiet.upperBound { person.quiet = nil }
                if !began.isEmpty {
                    person.rang += 1
                    note("rings")
                    if person.quiet != nil { fail("rings in a hold") }
                    if person.isOff { fail("rings in time off") }
                    // One begun by hand calls the user back whenever it is.
                    let isOwn = model.current.map { model.step == .mission || $0.isExtra || $0.scheduledAt > now } ?? false
                    if meeting != nil, !isOwn { fail("rings in a meeting") }
                    if now > workEnd().addingTimeInterval(91), person.late.map({ now < $0 }) ?? true, !isOwn { fail("rings after work") }
                    if person.waits == nil, model.current == nil || model.step == .done {
                        if let answered = person.answered, now.timeIntervalSince(answered) < Double(plan.interval) * 60 - 121 { fail("rings \(now.timeIntervalSince(answered)) s after the last answer") }
                        person.waits = before.addingTimeInterval(15)
                        if Int(now.timeIntervalSince1970) % 60 != 0 { fail("rings between two minutes") }
                    }
                }
                // A break begun early is like any other once its time has come.
                if person.isOpen {
                    await model.lookForRinging()
                    if let until = model.current?.graceUntil, model.step != .done, now > until.addingTimeInterval(Grace.missedAfter + 1) { await model.reconcile() }
                    await settle()
                }
                if let current = model.current, person.isOpen, model.step != .done, person.waits == nil, !current.isEarly(at: now), !current.isExtra { person.waits = current.scheduledAt }
                // The system gives up at some time.
                if chance(0.02) { ringer.loud.forEach(ringer.stop) }

                if let id = ringer.loud.first, chance(0.15) {
                    let opens = person.isOpen || chance(0.5), isHeard = chance(0.9), isLooked = chance(0.5)
                    note("\(opens ? "open" : "stop")\(isHeard ? "" : ", not heard")")
                    ringer.stop(id)
                    if opens, isLooked { await model.activate() }
                    if isHeard { try await model.contact(id, via: "test") }
                    if opens, !isLooked { await model.activate() }
                    if opens { person.isOpen = true }
                    await settle()
                } else if !person.isOpen, chance(0.01) {
                    note("the icon")
                    await model.activate()
                    person.isOpen = true
                    await settle()
                }
                if let current = model.current, model.step != .done, person.isOpen, person.waits == nil, !current.isEarly(at: now), !current.isExtra { person.waits = current.scheduledAt }
                // Nothing happened, nothing changed: looked at once in two minutes.
                if log.count != wasChecked || Int(now.timeIntervalSince1970) % 120 == 0 { try await check() }
                wasChecked = log.count
                guard person.isOpen, chance(0.08) else { continue }
                if let current = model.current, model.step != .done {
                    let isEarly = current.isEarly(at: now), isExtra = current.isExtra
                    switch Int.random(in: 0..<9, using: &random) {
                    case 0...3:
                        model.startSet()
                        note("starts")
                        let done = chance(0.7) ? 10 : 4
                        model.count(.squats, done: done)
                        if done == 10 {
                            if !isExtra { answer("done", as: "completed") } else { note("extra one done") }
                            await settle()
                            if let next = model.today.upcoming.first, !isExtra, !isEarly, next.timeIntervalSince(now) < Double(plan.interval) * 60 - 121 { fail("the next one is too soon: \(next)") }
                            model.leaveDone()
                        }
                    case 4:
                        model.skip()
                        if isEarly || isExtra { note("leaves") } else { answer("skips", as: "skipped") }
                    case 5 where !isEarly && !isExtra:
                        let left = model.passesLeft
                        model.useMeetingPass()
                        if left > 0 { answer("can't", as: "busy_skip"); model.leaveDone() }
                    case 6...7:
                        guard !isEarly, !isExtra, model.workEnds.map({ $0 > now }) != false else { break }
                        await putOff()
                    case 8 where !isEarly && !isExtra && model.workEnds.map({ $0 <= now }) == true:
                        await model.endDay()
                        answer("ends the day", as: "skipped")
                    default: person.isOpen = false; note("puts the phone away")
                    }
                } else {
                    switch Int.random(in: 0..<12, using: &random) {
                    case 0 where model.today.hold == nil && !person.isOff && !model.today.upcoming.isEmpty: await putOff()
                    case 1 where model.today.hold?.isFromCalendar == false:
                        let had = model.today.hold!.hasBreak
                        await model.endHold()
                        note("it's over")
                        person.quiet = nil
                        person.isOver = true
                        if person.late != nil { person.late = now }
                        if had, model.current == nil, model.today.upcoming.isEmpty { fail("the held break is gone") }
                    case 2 where model.today.hold == nil && !person.isOff:
                        await model.beginEarly()
                        note("begins early")
                    case 3 where !person.isOff:
                        if chance(0.5) { plan.interval = [20, 30, 45].randomElement(using: &random)! } else { plan.endMinute = [700, 760, 840].randomElement(using: &random)! }
                        _ = await model.save(plan)
                        note("every \(plan.interval) until \(plan.endMinute) now")
                        person.answered = nil
                    case 4:
                        _ = await model.setTimeOff(!person.isOff)
                        person.isOff.toggle()
                        person.wasOff = true
                        note("time off \(person.isOff)")
                        person.answered = nil
                    default: person.isOpen = false; note("puts the phone away")
                    }
                }
                await settle()
                // Away with a set under way: it goes on ringing.
                if let current = model.current, model.step != .done, !current.isEarly(at: now), !current.isExtra { person.waits = current.scheduledAt }
                try await check()
            }
        }
        if isBroken { return }
        clock.now = first.addingTimeInterval(3 * 86400 + 7200)
        if person.waits != nil { person.ends["missed", default: 0] += 1 }
        await model.reconcile()
        try yesterday(person.ends)
        let end = Int64(clock.now.timeIntervalSince1970 * 1000)
        let left = try await store.db.read {
            try Int.fetchOne($0, sql: "SELECT count(*) FROM breaks WHERE status IN ('scheduled', 'ringing', 'mission') AND scheduled_at < ?", arguments: [end])!
        }
        #expect(left == 0)
        if person.rang == 0, !person.wasOff { fail("nothing rang in three days") }
        #expect(model.error == nil)
        if seed <= 3 { print("DAYS seed \(seed): rang \(person.rang), answered late \(person.late9), put off \(person.putOff), asked \(person.asked), ended \(person.ended)") }
    }
} }
