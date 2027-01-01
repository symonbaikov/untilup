#if DEBUG
import AlarmKit
import Core
import Foundation
import Mascot
import Storage
import SwiftUI

/// Launch with `-demo <state>` to run on a throwaway database, with pretend alarms and a
/// stick figure doing the set instead of the camera. `resume` keeps the database
/// of the demo before it.
@MainActor
enum Demo: String {
    /// The very first start. `setup` and the next two begin after the welcome.
    case welcome
    case setup, setupDenied, permissions, today, noneLeft, rest, denied, lost, streak, history
    /// Push-ups, and with these ten their weight is that of a car, and so on.
    case car, elephant, longneck, whale
    /// The set was begun three seconds after its alarm.
    case thunder
    /// Seven days of twenty push-ups every twenty minutes, each quicker than the one before.
    case globe
    /// Ten push-ups, the last four of them slow.
    case tired
    case ringing, ring, mission, both, pushupsFirst, passed, noPass, early, medal, climb, resume
    // Things that go wrong, for the tests.
    case refused, broken, noCamera, frozen, almost
    /// It rang nine minutes ago and nobody came. In the second one work is over since.
    case waiting, waitingLate
    /// The last break of the day rings, and work is over in ten minutes: asked to ring later, the app asks back.
    case lastOne
    /// Nobody can be seen, or someone who does not move.
    case dark, uncounted
    /// 100 steps instead of a set: the alarm, under way, and one walk done today.
    case walkRing, walk, walked
    /// The phone counts only a few steps, may not count, or was locked the whole time.
    case walkStill, walkDenied, walkAway
    /// Squats, and the phone counted 140 steps in the last ten minutes, or too few.
    case walkedBefore, walkedLittle
    /// One break a day for twelve days, and this is the second one today.
    case record
    /// The only break of the only work day this week, on screen: with it the week is clean.
    case week
    /// As `walkAway`, and with this walk it is ten kilometres.
    case distance
    /// As `walkAway`, and the phone does not say how many steps there were.
    case walkUnknown
    /// Squats, push-ups and a walk take turns. Which is next depends on the time of day.
    case turns
    /// Five squats instead of ten.
    case five
    /// The calendar has a meeting right now.
    case meeting
    /// The same in the middle of an ordinary work day, for pictures. Between 3 in the morning and 6 in the evening.
    case desk
    /// A day like that with squats and push-ups, for pictures of the widget: `-done 4` of 8 breaks are over, the next one is within half an hour.
    case office
    /// The only break of the day is done, or time off began today.
    case finished, timeOff
    /// The alarms were set while the phone spoke another language.
    case translated
    /// Ten weeks of breaks, a record yesterday, and a missed day.
    case medals
    /// Three weeks as they really go: full days, some just begun, one missed, a weekend. 5 of 8 today.
    case journal
    /// The same on another phone, from a backup: no alarms, and they are not allowed yet.
    case restored
    /// 23 days in a row, and yesterday a freeze was used.
    case iced
    /// The first setup is done: may the app read the calendar? A meeting is on. `-refuse YES`: the phone says no.
    case calendar
    /// After that: try a break?
    case practice
    /// The only break of the day, on screen: with it the day is full. `-days 4`: and the tenth bolt comes.
    case bolt

    /// For screenshots: `-tab settings`, `awards` or `progress`, and `-bottom YES` to start scrolled down.
    static let tab: AppTab = switch UserDefaults.standard.string(forKey: "tab") {
        case "settings": .settings
        case "progress": .progress
        case "awards": .awards
        default: .today
        }
    /// `-open best_day`: starts with the sheet of the first medal whose code begins so.
    static let openMedal = UserDefaults.standard.string(forKey: "open")
    /// `-pair YES`: `setup`, `desk` and `bolt` with squats and push-ups.
    static let pair = UserDefaults.standard.bool(forKey: "pair")
    /// `-later YES`: the break of `ring` and others comes with the next minute, with the app open.
    static let later = UserDefaults.standard.bool(forKey: "later")
    private static let nextMinute = Date(timeIntervalSince1970: (Date.now.addingTimeInterval(15).timeIntervalSince1970 / 60).rounded(.up) * 60)
    static let scrollAnchor: UnitPoint = UserDefaults.standard.bool(forKey: "bottom") ? .bottom : .top

    static var cameraWasAsked = false
    static let skipsWelcome = [.setup, .setupDenied, .permissions].contains(current)

    /// Refused in `setupDenied`, once asked.
    var camera: PermissionCard.Status {
        switch self {
        case .welcome, .setup, .permissions: Self.cameraWasAsked ? .granted : .needed
        case .setupDenied: Self.cameraWasAsked ? .denied : .needed
        default: .granted
        }
    }

    private var walks: Bool { [.walkRing, .walk, .walked, .walkStill, .walkDenied, .walkAway, .distance, .walkUnknown].contains(self) }

    /// A break is on, or its alarm rings.
    private var rings: Bool {
        [.ringing, .ring, .tired, .five, .bolt, .mission, .both, .pushupsFirst, .passed, .noPass, .medal, .climb, .car, .elephant, .longneck, .whale, .thunder, .globe, .record, .week, .waiting, .waitingLate, .lastOne,
         .noCamera, .frozen, .almost, .dark, .uncounted, .walkRing, .walk, .walkStill, .walkDenied, .walkAway, .distance, .walkUnknown, .walkedBefore, .walkedLittle].contains(self)
    }

    /// How long ago the alarm was answered.
    private var answered: Double {
        switch self {
        case .waiting, .waitingLate: 540
        case .walkAway, .distance, .walkUnknown: 600
        case .walkStill, .walkDenied: 45
        // Too long ago for lightning. Else a set begun in the first seconds of a minute would get that medal as well.
        // A walk gets none, and its steps are counted from here.
        default: walks ? 0 : Double(Award.lightningSeconds + 2)
        }
    }

    static let current = UserDefaults.standard.string(forKey: "demo").flatMap(Demo.init)

    /// Counts attempts, for things that go wrong once.
    static var tries = 0
    private static let launched = Date.now

    func makeStore() throws -> BreakStore {
        // Until the first unlock, so to speak. Longer than the app's own second try.
        if self == .broken, Date.now.timeIntervalSince(Self.launched) < 3 {
            throw CocoaError(.fileReadNoPermission)
        }
        let url = URL.temporaryDirectory.appending(path: "demo.sqlite")
        if self != .resume { try? FileManager.default.removeItem(at: url) }
        return try BreakStore(path: url.path)
    }

    func prepare(_ store: BreakStore) throws -> any AlarmBackend {
        let alarms = try arrange(store)
        // Nobody answered the earlier breaks of the day. They are over, or the first of them would wait.
        if !rings, ![.welcome, .setup, .setupDenied, .permissions, .resume].contains(self) {
            try store.recordMissedSlots(rings: false, now: .now.addingTimeInterval(Grace.missedAfter))
        }
        return alarms
    }

    private func arrange(_ store: BreakStore) throws -> any AlarmBackend {
        let alarms = PretendAlarms(
            self == .denied ? .denied : [.welcome, .setup, .setupDenied, .permissions, .restored].contains(self) ? .notDetermined : .authorized,
            answer: self == .setupDenied ? .denied : .authorized)
        guard ![.welcome, .setup, .setupDenied, .permissions, .resume].contains(self) else { return alarms }

        let calendar = Calendar.current
        let today = (calendar.component(.weekday, from: .now) + 5) % 7
        if self == .journal || self == .restored {
            let ids = try fillJournal(store, calendar, done: [5, 8, 6, 8, 2, 7, 8, 4, 6, 3, 7, 0, 4, 8, 4, 5, 3, 7, 8, 4, 6, 8, 5], Schedule(
                workDays: WorkDays(mask: 0b0011111 | 1 << today)!, startMinute: 20, endMinute: 161, interval: 20, mission: .both))
            if self == .journal { alarms.ids = ids }
            if UserDefaults.standard.bool(forKey: "hidden") { try store.setHidesStreaks(true) }
            // `-waits YES`: the history says that breaks wait for meetings.
            if UserDefaults.standard.bool(forKey: "waits") { try store.setWaitsForEvents(true) }
            try store.setFreezesShown(upTo: Date.now.dayNumber)
            return alarms
        }
        let minute = calendar.component(.hour, from: .now) * 60 + calendar.component(.minute, from: .now)
        if self == .desk {
            // Two breaks are done, and the third would ring in ten minutes, in the meeting.
            let start = max(0, minute - 80)
            alarms.ids = try fillJournal(store, calendar, done: [8, 10, 7, 9, 10, 8, 6, 9, 10, 7, 9, 8, 10, 9, 7, 8, 10, 9, 2], Schedule(
                workDays: WorkDays(mask: 0b0011111 | 1 << today)!, startMinute: start, endMinute: min(1439, start + 435), interval: 45, mission: Self.pair ? .both : .squats))
            try store.setWaitsForEvents(true)
            try store.setFreezesShown(upTo: Date.now.dayNumber)
            return alarms
        }
        if self == .office {
            let done = min(7, max(1, UserDefaults.standard.integer(forKey: "done"))), next = (minute + 24) / 10 * 10
            let start = max(0, next - done * 45)
            alarms.ids = try fillJournal(store, calendar, done: [6, 8, 7, 5, 8, 6, 8, 7, 8, 6, 5, 8, 7, 8, 6, 8, 4, 7, 8, 5, 8, 6, done], Schedule(
                workDays: WorkDays(mask: 0b0011111 | 1 << today)!, startMinute: start, endMinute: min(1439, start + 7 * 45 + 1), interval: 45, mission: .both,
                squatReps: 15, pushupReps: 10))
            try store.setFreezesShown(upTo: Date.now.dayNumber)
            return alarms
        }
        // Due the minute it was answered. Else it would be a late one by chance, and move the rest of the day.
        // A later one: with the next minute, or the one after it when that is too near to see the app before.
        let answer = calendar.dateComponents([.hour, .minute], from: Self.later ? Self.nextMinute : .now.addingTimeInterval(-answered))
        // Otherwise the next one is ten minutes away, so that none comes by chance.
        let due = answer.hour! * 60 + answer.minute!, first = rings ? 20 + due % 20 : [.noneLeft, .finished].contains(self) ? 20 : 20 + (minute + 10) % 20
        let schedule = [.bolt, .week].contains(self) ? Schedule(workDays: self == .week ? WorkDays(mask: 1 << today)! : .everyDay, startMinute: max(20, due), endMinute: max(21, due + 1), interval: 20, mission: Self.pair ? .both : .squats) : Schedule(
            workDays: self == .rest ? WorkDays(mask: 127 & ~(1 << today))! : .everyDay,
            startMinute: first, endMinute: [.noneLeft, .finished].contains(self) ? 21 : self == .waitingLate ? max(21, due + 5) : self == .lastOne ? max(21, due + 10) : 1440, interval: 20,
            mission: [.tired, .car, .elephant, .longneck, .whale, .globe].contains(self) ? .pushups : [.both, .pushupsFirst].contains(self) ? .both : self == .turns ? .turns : walks ? .walk : .squats,
            squatReps: self == .five ? 5 : 10, pushupReps: self == .turns ? 5 : self == .globe ? 20 : 10)

        switch self {
        case .streak: try fill(days: 3, breaks: 1, schedule, store, calendar)
        case .iced: try fill(days: 24, breaks: 4, schedule, store, calendar, missing: 1)
        case .bolt:
            var early = schedule
            early.startMinute = 20
            let days = UserDefaults.standard.integer(forKey: "days")
            try fill(days: days == 0 ? 2 : days, breaks: 4, early, store, calendar)
        case .medal: try fill(days: 3, breaks: 3, schedule, store, calendar)  // 90 reps
        case .globe: try fill(days: 6, breaks: 3, schedule, store, calendar)
        case .thunder: try fill(days: 2, breaks: 1, schedule, store, calendar)
        case .week:
            var early = schedule
            early.startMinute = 20
            early.workDays = .everyDay
            try fill(days: 2, breaks: 1, early, store, calendar)
        case .record: try fill(days: 12, breaks: 1, schedule, store, calendar)
        case .distance: try fill(days: 71, breaks: 2, schedule, store, calendar)  // 14,200 steps, ten kilometres have 14,286
        case .climb: try fill(days: 41, breaks: 2, schedule, store, calendar)  // 820 squats, the Eiffel Tower has 825
        // 40, 140, 870 and 2,990 push-ups; the medals are at 50, 150, 875 and 3,000.
        case .car: try fill(days: 2, breaks: 2, schedule, store, calendar)
        case .elephant: try fill(days: 7, breaks: 2, schedule, store, calendar)
        case .longneck: try fill(days: 29, breaks: 3, schedule, store, calendar)
        case .whale: try fill(days: 23, breaks: 13, schedule, store, calendar)
        // Two clean weeks and this one so far.
        case .history, .timeOff: try fill(days: 14 + today, breaks: 4, schedule, store, calendar)
        case .medals:
            try fill(days: 70, breaks: 4, until: 1, schedule, store, calendar, missing: 3)
            try fill(days: 1, breaks: 5, schedule, store, calendar)
        default: break
        }
        let slots = try store.save(schedule, system: [], now: calendar.startOfDay(for: .now)).add
        alarms.ids = Set(slots.map(\.id))
        if self == .lost { alarms.ids.removeFirst() }
        if self == .translated { alarms.foreign = alarms.ids }
        if self == .meeting { try store.setWaitsForEvents(true) }
        if [.walkedBefore, .walkedLittle].contains(self) { try store.setCountsWalks(true) }
        // `-hidden YES`: any state without streaks.
        if UserDefaults.standard.bool(forKey: "hidden") { try store.setHidesStreaks(true) }
        // `-noboar YES`: any state without him.
        if UserDefaults.standard.bool(forKey: "noboar") { try store.setHidesBoar(true) }
        // The ice is in the way of all other pictures.
        if self != .iced { try store.setFreezesShown(upTo: Date.now.dayNumber) }
        if [.finished, .record].contains(self) {
            let time = calendar.startOfDay(for: .now).addingTimeInterval(Double(slots[0].minute * 60 + 5))
            if case .ringing(let id, _) = try store.recordContact(alarmID: slots[0].id, now: time) {
                _ = try store.saveReps(id, .squats, done: 10, now: time.addingTimeInterval(30))
            }
        }
        if self == .walked {
            let time = calendar.startOfDay(for: .now).addingTimeInterval(Double(slots[0].minute * 60 + 5))
            if case .ringing(let id, _) = try store.recordContact(alarmID: slots[0].id, now: time) {
                _ = try store.saveSteps(id, steps: 100, now: time.addingTimeInterval(60))
            }
        }
        if self == .timeOff {
            // The earlier breaks are over, or one of them would wait.
            try store.recordMissedSlots(rings: false, now: .now.addingTimeInterval(Grace.missedAfter))
            var off = schedule
            off.enabled = false
            _ = try store.save(off, system: alarms.ids)
            alarms.ids = []
        }

        if rings {
            let contact = Self.later ? Self.nextMinute : Date.now.addingTimeInterval(-answered)
            let c = calendar.dateComponents([.hour, .minute], from: contact)
            let now = c.hour! * 60 + c.minute!
            let last = slots.lastIndex { $0.minute <= now } ?? slots.count - 1
            let shown = [.noPass, .globe].contains(self) ? max(0, last - 2) : last
            try store.recordMissedSlots(rings: false, now: calendar.startOfDay(for: .now).addingTimeInterval(Double(slots[shown].minute) * 60))
            if [.waiting, .waitingLate].contains(self) {
                // Nobody heard it.
            } else if self == .ringing {
                alarms.ringing = slots[last].id
            } else if Self.later {
                let id = slots[last].id
                Task {
                    try? await Task.sleep(for: .seconds(Self.nextMinute.timeIntervalSinceNow))
                    alarms.ringing = id
                }
            } else {
                if self == .noPass {
                    for slot in slots[max(0, last - 2)..<last] {
                        let time = calendar.startOfDay(for: .now).addingTimeInterval(Double(slot.minute) * 60 + 5)
                        if case .ringing(let id, _) = try store.recordContact(alarmID: slot.id, now: time) {
                            _ = try store.useMeetingPass(id, now: time)
                        }
                    }
                }
                if self == .globe {
                    // Two of today's three are done.
                    for slot in slots[max(0, last - 2)..<last] {
                        let time = calendar.startOfDay(for: .now).addingTimeInterval(Double(slot.minute) * 60 + 5)
                        if case .ringing(let id, _) = try store.recordContact(alarmID: slot.id, now: time) {
                            _ = try store.saveReps(id, .pushups, done: 20, seconds: 28, now: time.addingTimeInterval(40))
                        }
                    }
                }
                if self == .thunder {
                    let soon = calendar.startOfDay(for: .now).addingTimeInterval(Double(slots[last].minute) * 60 + 3)
                    if case .ringing(let id, _) = try store.recordContact(alarmID: slots[last].id, now: soon) { _ = try store.startMission(id, now: soon) }
                } else if case .ringing(let id, _) = try store.recordContact(alarmID: slots[last].id, now: contact),
                    self == .almost
                {
                    _ = try store.saveReps(id, .squats, done: 9)
                }
            }
        }
        return alarms
    }

    /// Breaks done on each day, the last being today. Weekends are free, except today's.
    private func fillJournal(_ store: BreakStore, _ calendar: Calendar, done: [Int], _ schedule: Schedule) throws -> Set<UUID> {
        let start = calendar.date(byAdding: .day, value: 1 - done.count, to: calendar.startOfDay(for: .now))!
        let alarms = try store.save(schedule, system: [], now: start).add
        for (day, count) in done.enumerated() {
            let date = calendar.date(byAdding: .day, value: day, to: start)!
            guard schedule.workDays.contains(calendarWeekday: calendar.component(.weekday, from: date)) else { continue }
            for alarm in alarms.prefix(count) {
                let time = date.addingTimeInterval(Double(alarm.minute * 60 + 5))
                if case .ringing(let id, _) = try store.recordContact(alarmID: alarm.id, now: time) {
                    _ = try store.saveReps(id, .squats, done: schedule.squatReps, now: time)
                    if schedule.mission == .both { _ = try store.saveReps(id, .pushups, done: schedule.pushupReps, now: time) }
                }
            }
        }
        return Set(alarms.map(\.id))
    }

    /// Every break done on each of the days before today, up to the last `until` ones. `missing`: so
    /// many days ago none was.
    private func fill(
        days: Int, breaks: Int, until: Int = 0, _ schedule: Schedule, _ store: BreakStore, _ calendar: Calendar,
        missing: Int? = nil
    ) throws {
        var short = schedule
        short.endMinute = short.startMinute + (breaks - 1) * 20 + 1
        let start = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: .now))!
        let alarms = try store.save(short, system: [], now: start).add
        for day in 0..<days - until where day != missing.map({ days - $0 }) {
            for alarm in alarms {
                let time = calendar.date(byAdding: .day, value: day, to: start)!
                    .addingTimeInterval(Double(alarm.minute * 60 + 5))
                if case .ringing(let id, _) = try store.recordContact(alarmID: alarm.id, now: time) {
                    _ = schedule.mission == .walk
                        ? try store.saveSteps(id, steps: 100, now: time) : try store.saveReps(
                            id, schedule.mission == .pushups ? .pushups : .squats, done: schedule.mission == .pushups ? schedule.pushupReps : 10, seconds: 60 - 5 * Double(day), now: time)
                    if schedule.mission == .both { _ = try store.saveReps(id, .pushups, done: schedule.pushupReps, now: time) }
                }
            }
        }
    }
}

@MainActor
private final class PretendAlarms: AlarmBackend {
    struct TwoAlarmsAtOnce: Error {}

    var ids: Set<UUID> = []
    private var times: [UUID: String] = [:]
    var ringing: UUID?
    /// Set in another language.
    var foreign: Set<UUID> = []
    var language: String? {
        get { foreign.isDisjoint(with: ids) ? Self.spoken : "another" }
        set {}
    }
    /// What they were really set with, all of them.
    private var sounds: [UUID: String] = [:]
    var sound: String? {
        get {
            let used = Set(ids.map { sounds[$0] })
            return used.count > 1 ? "mixed" : used.first ?? nil
        }
        set {}
    }
    private(set) var authorization: AlarmManager.AuthorizationState

    private let answer: AlarmManager.AuthorizationState

    init(_ now: AlarmManager.AuthorizationState, answer: AlarmManager.AuthorizationState) {
        authorization = now
        self.answer = answer
    }

    func authorize() async throws -> AlarmManager.AuthorizationState {
        if authorization == .notDetermined { authorization = answer }
        return authorization
    }

    func alarms() throws -> [(id: UUID, isRinging: Bool)] { ids.map { ($0, $0 == ringing) } }

    /// Takes a moment, like the real one. The first alarm that is set also brings news of a
    /// changed clock, so a second repair starts in the middle of the first.
    func schedule(_ id: UUID, at schedule: Alarm.Schedule, _ ring: Ring, _ sound: AlarmSound) async throws {
        if Demo.current == .refused, Demo.tries < 5 {
            Demo.tries += 1
            if Demo.tries == 5 { throw CocoaError(.featureUnsupported) }
        }
        if Demo.current == .lost, times.isEmpty {
            NotificationCenter.default.post(
                name: UIApplication.significantTimeChangeNotification, object: nil)
        }
        if case .relative(let weekly) = schedule {
            let time = "\(weekly.time.hour):\(weekly.time.minute)"
            if times.values.contains(time) { throw TwoAlarmsAtOnce() }
            times[id] = time
        }
        try await Task.sleep(for: .milliseconds(5))
        ids.insert(id)
        sounds[id] = sound.name
    }

    func cancel(_ id: UUID) {
        ids.remove(id)
        times[id] = nil
    }

    func stop(_ id: UUID) { if ringing == id { ringing = nil } }
}

/// Asked for access it says yes, except in `denied` and with `-refuse YES`. A meeting runs from ten minutes
/// ago until in half an hour, but not during the first setup.
@MainActor
final class PretendBusyTimes: BusyTimes {
    private var asked = [.meeting, .desk].contains(Demo.current)

    var access: PermissionCard.Status { !asked ? .needed : Demo.current == .denied || UserDefaults.standard.bool(forKey: "refuse") ? .denied : .granted }
    func ask() async { asked = true }
    func between(_ start: Date, and end: Date) -> [DateInterval] {
        guard access == .granted, ![.welcome, .setup].contains(Demo.current) else { return [] }
        // On a quarter of an hour, as in a calendar.
        let round = Demo.current == .desk ? 900.0 : 1
        let over = (Date.now.addingTimeInterval(1800).timeIntervalSince1970 / round).rounded() * round
        return [DateInterval(start: .now.addingTimeInterval(-600), end: Date(timeIntervalSince1970: over))]
    }
}

/// Eight steps a second, so that a walk is over in 13 s.
@MainActor
final class PretendSteps: StepCounter {
    private var asked = ![nil, .welcome, .setup, .setupDenied, .permissions, .today].contains(Demo.current)

    var access: PermissionCard.Status {
        !asked ? .needed : [.setupDenied, .walkDenied].contains(Demo.current) || UserDefaults.standard.bool(forKey: "refuse") ? .denied : .granted
    }

    func ask() async { asked = true }

    func steps(in time: DateInterval, within seconds: Double) async -> Int? {
        switch Demo.current {
        // Only when asked for these ten minutes, no more and no others.
        case .walkedBefore: time.duration <= 600 && time.duration > 590 && abs(time.end.timeIntervalSinceNow) < 2 ? 140 : 0
        case .walkedLittle: 60
        case .walkUnknown: nil
        default: access == .granted ? Self.count(time.duration) : nil
        }
    }

    func updates(since start: Date) -> AsyncStream<Int> {
        AsyncStream { updates in
            guard access == .granted else { return updates.finish() }
            let task = Task {
                while !Task.isCancelled {
                    updates.yield(Self.count(Date.now.timeIntervalSince(start)))
                    try? await Task.sleep(for: .seconds(1))
                }
            }
            updates.onTermination = { _ in task.cancel() }
        }
    }

    private static func count(_ seconds: Double) -> Int {
        let steps = Int(seconds * 8)
        return Demo.current == .walkStill ? min(steps, 12) : steps
    }
}

/// Someone doing a set in front of the phone: a second to get ready, then a rep every
/// 1.5 s, and a pause to change over when there are two exercises.
struct ScriptedReps: PoseSource {
    let exercises: [Exercise]
    let demo: Demo?

    func start() async throws {
        guard demo == .noCamera else { return }
        let first = await MainActor.run {
            Demo.tries += 1
            return Demo.tries == 1
        }
        if first { throw CameraPoseSource.Failure.noCamera }
    }

    func stop() {}

    func frames() -> AsyncStream<PoseFrame> {
        AsyncStream { continuation in
            let task = Task {
                var i = 0
                while !Task.isCancelled {
                    // A phone call takes the camera for a while.
                    if demo != .frozen || !(150..<420).contains(i) {
                        continuation.yield(frame(at: Double(i) / 30))
                    }
                    i += 1
                    try? await Task.sleep(for: .seconds(1.0 / 30))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func frame(at time: Double) -> PoseFrame {
        if demo == .dark { return PoseFrame(time: time, joints: [:], light: -5) }
        // Three squats, then the camera sees no more of them.
        if demo == .uncounted, time > 5.5 { return Self.squat(time, from: time) }
        if demo == .frozen, time >= 14 {
            // Back from the call: stands still for a second, then goes on.
            return Self.squat(time, from: 14)
        }
        let change = 19.0
        let pushupsFirst = demo == .pushupsFirst || exercises.first == .pushups
        if exercises.count == 2, time > change {
            // Nobody in view for three seconds while the phone is moved.
            if time < change + 3 { return PoseFrame(time: time, joints: [:]) }
            return pushupsFirst ? Self.squat(time, from: change + 3) : Self.pushup(time, from: change + 3)
        }
        return pushupsFirst ? Self.pushup(time, from: 0, isTired: demo == .tired, isQuick: demo == .globe) : Self.squat(time)
    }

    /// The seventh is slow, and those after it, too: 0.75 s down and 2.4 s up.
    private static func tired(_ time: Double) -> Double {
        let easy = 1 + 6 * 1.5
        guard time > easy else { return low(time) }
        let t = (time - easy).truncatingRemainder(dividingBy: 3.15)
        return t < 0.75 ? (1 - cos(t / 0.75 * .pi)) / 2 : (1 + cos((t - 0.75) / 2.4 * .pi)) / 2
    }

    private static func low(_ time: Double) -> Double {
        (1 - cos(max(0, time - 1) / 1.5 * 2 * .pi)) / 2
    }

    private static func joint(_ x: Double, _ y: Double) -> Joint {
        Joint(x: 0.28 + x, y: y, confidence: 0.9)
    }

    private static func squat(_ time: Double, from start: Double = 0) -> PoseFrame {
        let low = low(time - start), drop = 0.17 * low
        var joints: [JointName: Joint] = [.nose: joint(0, 0.33 + drop)]
        for (side, names) in sides {
            joints[names.shoulder] = joint(0.07 * side, 0.40 + drop)
            joints[names.elbow] = joint(0.10 * side, 0.49 + drop)
            joints[names.wrist] = joint(0.05 * side, 0.52 + drop)
            joints[names.hip] = joint(0.045 * side, 0.58 + drop)
            joints[names.knee] = joint((0.05 + 0.05 * low) * side, 0.70 + drop * 0.4)
            joints[names.ankle] = joint(0.05 * side, 0.83)
        }
        return PoseFrame(time: time, joints: joints)
    }

    private static func pushup(_ time: Double, from start: Double, isTired: Bool = false, isQuick: Bool = false) -> PoseFrame {
        let low = isTired ? tired(time) : low(isQuick ? time * 1.4 : time - start), drop = 0.15 * low
        var joints: [JointName: Joint] = [.nose: joint(0, 0.47 + drop)]
        for (side, names) in sides {
            joints[names.shoulder] = joint(0.09 * side, 0.50 + drop)
            joints[names.elbow] = joint((0.10 + 0.05 * low) * side, 0.61 + drop * 0.4)
            joints[names.wrist] = joint(0.10 * side, 0.72)
            joints[names.hip] = joint(0.06 * side, 0.54 + drop * 0.5)
        }
        return PoseFrame(time: time, joints: joints)
    }

    private struct Names {
        let shoulder, elbow, wrist, hip, knee, ankle: JointName
    }

    private static let sides = [
        (-1.0, Names(
            shoulder: .leftShoulder, elbow: .leftElbow, wrist: .leftWrist, hip: .leftHip, knee: .leftKnee,
            ankle: .leftAnkle)),
        (1.0, Names(
            shoulder: .rightShoulder, elbow: .rightElbow, wrist: .rightWrist, hip: .rightHip, knee: .rightKnee,
            ankle: .rightAnkle)),
    ]
}

/// Last week's card and the year's pages with what there is so far.
private struct LookBackBench: View {
    let model: AppModel
    @State private var year: Journal.Year?

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                if let journal = model.totals.journal {
                    WeekCard(days: journal.week, sum: journal.sum(journal.week), medals: Array(model.totals.awards.prefix(3)))
                    if let year = journal.year(Month(containing: journal.today).year, atLeast: 0) {
                        YearCard(year: year) { self.year = year }
                    }
                }
            }
            .padding(Space.lg)
        }
        .screenStyle()
        .sheet(item: $year) { year in
            if let journal = model.totals.journal {
                YearReview(year: year, journal: journal, medals: model.totals.awards.newestOfEachRecord)
            }
        }
    }
}

/// At the bottom of Settings.
/// A new medal without the work.
private struct MedalBench: View {
    @State private var story = Story.meteor
    @State private var plays = 0

    var body: some View {
        ScrollView {
            VStack(spacing: Space.md) {
                MedalScene(medal: GivenAward(award: .breaks(100), at: .now), story: story, mane: 1.1).id(plays)
                AppButton("meteor", fill: true) { play(.meteor) }
                AppButton("rock", fill: true) { play(.rock) }
                AppButton("peak", fill: true) { play(.peak) }
                AppButton("road", fill: true) { play(.road) }
                AppButton("record", fill: true) { play(.record) }
                AppButton("town", fill: true) { play(.town) }
                AppButton("car", fill: true) { play(.car) }
                AppButton("elephant", fill: true) { play(.elephant) }
                AppButton("longneck", fill: true) { play(.longneck) }
                AppButton("whale", fill: true) { play(.whale) }
                AppButton("thunder", fill: true) { play(.thunder) }
                AppButton("globe", fill: true) { play(.globe) }
                AppButton("rekindle", kind: .secondary, fill: true) { play(.rekindle) }
            }
            .padding(Space.lg)
        }
        .nightSky(true)
        .screenStyle()
        .preferredColorScheme(.dark)
    }

    private func play(_ one: Story) {
        story = one
        plays += 1
    }
}

struct DebugSection: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(verbatim: "Debug build").type(.titleSm)
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Text(verbatim: model.service.debugCount).type(.bodySm)
            }
            // Real alarms on the real path. Changes the schedule: set yours again after.
            AppButton("Ring at the next minute", kind: .text) { ring(after: 70) }
            // Time to start it early.
            AppButton("Ring in 3 minutes", kind: .text) { ring(after: 210) }
            // One at the next minute that must not ring, and the one at the end that must.
            AppButton("Hold a break for 3 minutes", kind: .text) { ring(after: 70, heldFor: 3) }
            ForEach(Exercise.allCases, id: \.self) { exercise in
                link("Count \(exercise.rawValue)") { CameraBench(exercise) }
            }
            link("A new medal") { MedalBench() }
            link("Component catalog") { CatalogIndex() }
            link("Look back early") { LookBackBench(model: model) }
            if let url = AppFiles.log {
                ShareLink(item: url) { Text(verbatim: "Share the log") }.buttonStyle(AppButtonStyle(kind: .text))
            }
        }
        .panel()
    }

    private func ring(after seconds: Double, heldFor minutes: Int? = nil) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: .now.addingTimeInterval(seconds))
        let minute = c.hour! * 60 + c.minute!
        let end = min(1440, minute + 1 + (minutes ?? 0))  // nothing rings after work
        var soon = model.schedule ?? Schedule(workDays: .everyDay, startMinute: minute, endMinute: end, interval: 20)
        soon.workDays = .everyDay
        soon.startMinute = minute
        soon.endMinute = end
        soon.interval = 20
        soon.enabled = true
        Task {
            _ = await model.save(soon, startToday: true)
            if let minutes { await model.hold(minutes: minutes) }
        }
    }

    private func link(_ title: String, @ViewBuilder to screen: @escaping () -> some View) -> some View {
        NavigationLink(destination: screen) { Text(verbatim: title) }.buttonStyle(AppButtonStyle(kind: .text))
    }
}
#endif
