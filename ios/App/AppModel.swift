import Core
import Foundation
import Mascot
import Storage
import UIKit
import WidgetKit

/// What the screens show. Intents run in the app's process and share this instance.
@MainActor @Observable
final class AppModel {
    private static var loaded: AppModel?

    /// A failed start is not remembered: before the first unlock after a reboot the
    /// database cannot be read, and an alarm may start the app then.
    static func shared() throws -> AppModel {
        if let loaded { return loaded }
        let model = try AppModel()
        loaded = model
        return model
    }

    struct NoContainer: LocalizedError {
        var errorDescription: String? { String(localized: "The app cannot reach its storage. Try installing it again.") }
    }

    enum BreakStep { case alarm, mission, done }

    /// What the break that ended added.
    enum Gain { case bolts, freeze }

    /// Days a freeze was used for since the user last looked.
    struct Freeze {
        let days: [Int]
        var isShown = false
    }

    private(set) var schedule: Schedule?
    private(set) var today = DaySummary()
    private(set) var totals = Totals()
    /// Medals the break on screen earned.
    private(set) var newAwards: [GivenAward] = []
    private(set) var gain: Gain?
    /// Stays on Today until it is closed, or the app is opened again.
    private(set) var freeze: Freeze?
    /// The break on screen. After the last rep it stays until the user leaves.
    private(set) var current: BreakRecord?
    private(set) var step = BreakStep.alarm
    /// An alarm sounds while the app is open.
    private(set) var isRinging = false
    /// Those of them the break on screen came from, or that asked for none.
    @ObservationIgnored private var met: Set<UUID> = []
    private(set) var alarmAccess = PermissionCard.Status.needed
    private(set) var cameraAccess = PermissionCard.Status.needed
    /// For walks, in the place of the camera.
    private(set) var stepAccess = PermissionCard.Status.needed
    /// Steps of the last ten minutes, when they are enough for the break on screen.
    private(set) var stepsBefore: Int?
    private(set) var countsWalks = false
    private(set) var passesLeft = 0
    /// When the work day of the break on screen is over. nil when that does not matter to it.
    private(set) var workEnds: Date?
    /// Alarms had vanished and were set again. Until the user has read it.
    var alarmsRestored = false
    private(set) var missingAlarms = 0
    private(set) var proof = AlarmProof()
    var error: String?
    /// Right after the first setup. Any break ends the offer.
    private var offersPractice = false
    /// Not in a meeting: a break cannot begin in a hold.
    var showsPractice: Bool { offersPractice && today.hold == nil }
    private var isFirstSetup = false
    /// Once, before the phone's own question. After the first setup, and on a phone that was never asked though the history,
    /// from a copy or a backup, says that breaks wait. The alarms come first.
    var asksForCalendar: Bool { calendarAccess == .needed && alarmAccess == .granted && (isFirstSetup || waitsForEvents) }

    /// The switch, and whether the phone lets us read the calendar.
    private(set) var waitsForEvents = false
    private(set) var calendarAccess = PermissionCard.Status.needed
    private(set) var hidesStreaks = false
    private(set) var hidesBoar = false
    private(set) var alarmSound = AlarmSound.system
    /// What the boar does about the break on screen.
    private(set) var story = Story.dash

    let service: AlarmService
    private let store: BreakStore
    private var now: () -> Date { service.now }
    private let calendar: any BusyTimes
    private let steps: any StepCounter

    /// For the tests: any history and any alarms.
    init(store: BreakStore, service: AlarmService, calendar: any BusyTimes, steps: any StepCounter) {
        self.store = store
        self.service = service
        self.calendar = calendar
        self.steps = steps
        refresh()
    }

    private init() throws {
        #if DEBUG
        if let demo = Demo.current {
            store = try demo.makeStore()
            service = AlarmService(store: store, backend: try demo.prepare(store))
            calendar = PretendBusyTimes()
            steps = PretendSteps()
            refresh()
            if [.mission, .tired, .bolt, .both, .medal, .climb, .car, .elephant, .longneck, .whale, .thunder, .globe, .record, .week, .frozen, .dark, .uncounted, .walk, .walkStill, .walkDenied].contains(demo) { startSet() }
            if demo == .early { Task { await beginEarly() } }
            if demo == .passed { useMeetingPass() }
            offersPractice = [.practice, .calendar].contains(demo)
            isFirstSetup = demo == .calendar
            return
        }
        #endif
        guard let url = AppFiles.database else { throw NoContainer() }
        #if DEBUG
        try Carry.run(url)
        #endif
        store = try BreakStore(path: url.path)
        if let restore = try store.lastRestore() { EventLog.add("put back from a backup, last at \(restore)") }
        service = AlarmService(store: store, backend: SystemAlarms())
        calendar = CalendarBusyTimes()
        steps = SystemSteps()
        refresh()
    }

    func makePoseSource() -> any PoseSource {
        #if DEBUG
        if Demo.current != nil { return ScriptedReps(exercises: current?.exercises ?? [], demo: Demo.current) }
        #endif
        return CameraPoseSource()
    }

    /// The app came to the front.
    func activate() async {
        if freeze?.isShown == true { freeze = nil }
        await readSteps()
        await attempt { try await service.contactRinging() }
        await reconcile(arrived: true)
    }

    /// While the app is on screen. The system shows a ringing alarm only as a banner then, so the break
    /// comes up by itself behind it. So it does when its time has come and no alarm was seen. We ask, as Apple does not say whether `alarmUpdates` tells of an alarm that begins
    /// to ring. Not during a set: that has its own screen, and the camera is busy.
    func watchAlarms() async {
        while !Task.isCancelled {
            if current == nil || step != .mission, UIApplication.shared.applicationState != .background { await lookForRinging() }
            try? await Task.sleep(for: .seconds(1))
        }
    }

    func lookForRinging() async {
        guard let ringing = try? service.ringing else { return }
        if isRinging == ringing.isEmpty { isRinging = !ringing.isEmpty }
        met.formIntersection(ringing)
        let isFree = current == nil || step == .done
        // One that fell silent is rung for again by the next alarm.
        guard isFree || step == .alarm && current?.graceUntil == nil else { return }
        if let id = ringing.subtracting(met).first {
            met.insert(id)
            await attempt { try await service.meet(id) }
        } else if isFree, ringing.isEmpty, alarmAccess == .granted, let due = today.waiting ?? today.upcoming.first,
            now().timeIntervalSince(due) > Self.alarmLate
        {
            await attempt { try await service.arrive() }
        } else {
            return
        }
        refresh()
    }

    /// An alarm that has not been seen for so many seconds does not come.
    private static let alarmLate: Double = 3

    /// The user did something about the break.
    private func silence() {
        for id in (try? service.ringing) ?? [] { service.stopRinging(id) }
        isRinging = false
    }

    /// Catches up with what happened while nobody looked: days that are over, alarms
    /// that vanished, another time zone. `arrived`: the user has just come, so a break that waits is on.
    func reconcile(arrived: Bool = false) async {
        let isKnown = await readSteps()
        await attempt {
            if isKnown {
                let alarms = try store.missAbandonedBreaks(now: now())
                service.cancel(alarms)
                // Nobody came. The break waits on without a sound.
                if !alarms.isEmpty, isRinging { silence() }
            }
            try store.recordMissedSlots(rings: service.access == .granted, now: now())
            try store.giveAwards(now: now())
            try syncCalendar()
            if arrived { await attempt { try await service.arrive() } }
            refresh()
            if try await service.repair(renewing: true) > 0 { alarmsRestored = true }
        }
        refresh()
        // Only now: the breaks nobody answered are recorded.
        await attempt {
            guard freeze == nil, !hidesStreaks else { return }
            let days = try store.newFreezes(now: now())
            if !days.isEmpty { freeze = Freeze(days: days) }
        }
    }

    /// The ice was on screen.
    func noteFreezeShown() {
        guard let day = freeze?.days.max(), freeze?.isShown == false else { return }
        freeze?.isShown = true
        do { try store.setFreezesShown(upTo: day) } catch { show(error) }
    }

    func closeFreeze() { freeze = nil }

    func askForAlarms() async {
        await attempt { try await service.ask() }
        // With a schedule from a backup there are alarms to set at once.
        await reconcile(arrived: true)
    }

    func askForCamera() async {
        await CameraAccess.ask()
        refresh()
    }

    /// The ways of counting these need. Asked now, not when an alarm rings.
    func askToCount(_ moves: Set<Move>) async {
        if moves.contains(.walk), stepAccess == .needed { await askForSteps() }
        if moves != [.walk], cameraAccess == .needed { await askForCamera() }
    }

    func askForSteps() async {
        await steps.ask()
        refresh()
    }

    func contact(_ alarmID: UUID, via button: String) async throws {
        defer { refresh() }
        // The answer has to find this alarm, so the steps leave it alone.
        await readSteps(movesAlarm: false)
        try await service.contact(alarmID, via: button)
        // For people who answer alarms and never open the app otherwise.
        await calendarChanged()
    }

    /// Returns false when alarms are not allowed. `startToday` also on a finished day.
    func save(_ schedule: Schedule, startToday: Bool = false) async -> Bool {
        defer { refresh() }
        do {
            try await service.save(schedule, startToday: startToday)
            return true
        } catch is AlarmService.Denied {
            return false
        } catch {
            self.error = String(localized: "The alarms could not be set. Try again.")
            return true
        }
    }

    /// The first schedule. With its alarms set, a break can be tried.
    func setUp(_ schedule: Schedule) async {
        // Before the schedule is there, so that Today does not flash by.
        offersPractice = true
        isFirstSetup = true
        let isSaved = await save(schedule)
        offersPractice = isSaved && error == nil && alarmAccess == .granted
        isFirstSetup = offersPractice
    }

    /// The next break or an extra one, begun early. Leaving it costs nothing.
    func practise() async {
        await beginEarly()
        offersPractice = false
    }

    func leavePractice() { offersPractice = false }

    /// Time off: nothing rings, and the days do not count for the streak or the week.
    func setTimeOff(_ off: Bool) async -> Bool {
        guard var changed = schedule else { return true }
        changed.enabled = !off
        return await save(changed)
    }

    /// Asks for the calendar the first time. Refused, the switch stays off.
    func setWaitsForEvents(_ waits: Bool) async {
        if waits, calendar.access == .needed { await calendar.ask() }
        await attempt { try store.setWaitsForEvents(waits && calendar.access == .granted) }
        await calendarChanged()
    }

    /// They are still counted.
    func setHidesStreaks(_ hides: Bool) {
        do {
            try store.setHidesStreaks(hides)
            freeze = nil
            // What froze while they were hidden is old news.
            if let last = today.streak.frozen.last { try store.setFreezesShown(upTo: last) }
        } catch { show(error) }
        refresh()
    }

    func setHidesBoar(_ hides: Bool) {
        do { try store.setHidesBoar(hides) } catch { show(error) }
        refresh()
    }

    /// The alarms that are set keep their sound, so all of them are set again.
    func setAlarmSound(_ sound: AlarmSound) async {
        guard sound != alarmSound else { return }
        alarmSound = sound
        do {
            if try await service.change(to: sound) > 0 { alarmsRestored = true }
        } catch {
            self.error = String(localized: "The alarms could not be set. Try again.")
        }
        refresh()
    }

    /// Higher with every day in a row.
    var mane: Double { Story.mane(streak: hidesStreaks ? nil : today.streak.current) }

    // MARK: A copy in a file

    /// nil when it failed, and that was said.
    func copyOfHistory() -> HistoryFile? {
        do { return HistoryFile(data: try store.copy()) } catch {
            sayCopyFailed()
            return nil
        }
    }

    func sayCopyFailed() { error = String(localized: "The copy could not be saved. Try again.") }

    /// What is in the file the user picked. nil when it is of no use, and that was said.
    func readCopy(_ url: URL) async -> HistoryCopy? {
        do { return try await HistoryFile.read(url) } catch CopyError.newer {
            error = String(localized: "This copy is from a newer version of the app. Update the app first. Nothing was changed.")
        } catch {
            EventLog.add("no copy: \(error)")
            self.error = String(localized: "This file is not a copy from Untilup, or it is damaged. Nothing was changed.")
        }
        return nil
    }

    func breaksDone() -> Int { (try? store.breaksDone()) ?? 0 }

    /// The copy takes the place of what is here. Returns whether it did.
    func putBack(_ copy: HistoryCopy) async -> Bool {
        do { try store.putBack(copy, now: now()) } catch {
            show(error)
            return false
        }
        // Whatever was on screen belongs to the old history.
        current = nil
        freeze = nil
        newAwards = []
        gain = nil
        offersPractice = false
        refresh()
        await reconcile(arrived: true)
        return true
    }

    func calendarChanged() async {
        await attempt {
            try syncCalendar()
            try await service.moveAlarms()
        }
        refresh()
    }

    private func syncCalendar() throws {
        guard let end = Calendar.current.date(
            byAdding: .day, value: BreakStore.daysAhead, to: Calendar.current.startOfDay(for: now()))
        else { return }
        try store.syncEvents(try store.waitsForEvents() ? calendar.between(now(), and: end) : [], now: now())
    }

    /// A test alarm a minute from now.
    func testAlarm() async {
        do { try await service.test() } catch {
            self.error = String(localized: "The alarms could not be set. Try again.")
        }
        refresh()
    }

    /// Today's next break now, or an extra one. An alarm that rings already comes first.
    func beginEarly() async {
        await attempt { try await service.contactRinging() }
        await attempt {
            guard let start = try store.beginEarly(now: now()) else { return }
            refresh()
            await attempt { try await service.moveAlarms() }
            try await service.register(start.grace)
        }
        refresh()
    }

    /// "Don't ring for now". A break that is on comes at the end. `afterWork`: also when work is over by then.
    func hold(minutes: Int, afterWork: Bool = false) async {
        silence()
        await attempt {
            _ = try store.beginHold(minutes: minutes, afterWork: afterWork, now: now())
            refresh()
            try await service.moveAlarms()
        }
        refresh()
    }

    /// Such a hold would take the last break with it: until when it goes, and when work is over. Then the user decides.
    func outlastsWork(minutes: Int) -> (until: Date, work: Date)? {
        do { return try store.outlastsWork(minutes: minutes, now: now()) } catch {
            show(error)
            return nil
        }
    }

    /// No break comes any more today, and the one that is on is skipped.
    func endDay() async {
        silence()
        await attempt {
            service.cancel(try store.endDay(now: now()))
            refresh()
            try await service.moveAlarms()
        }
        refresh()
    }

    /// The meeting is over sooner. A break that was held comes at once.
    func endHold() async {
        await attempt { try await service.contactRinging() }
        await attempt {
            let grace = try store.endHold(now: now())
            refresh()
            await attempt { try await service.moveAlarms() }
            if let grace { try await service.register(grace) }
        }
        refresh()
    }

    func startSet() {
        guard let id = current?.id else { return }
        silence()
        do {
            guard let grace = try store.startMission(id, now: now()) else { return refresh() }
            step = .mission
            stepsBefore = nil
            refresh()
            Task {
                await attempt { try await service.register(grace) }
                // The next alarm must not ring into the set.
                await attempt { try await service.moveAlarms() }
            }
        } catch { show(error) }
    }

    func count(_ exercise: Exercise, done: Int, byHand: Bool = false, inSpite: Bool = false, seconds: Double? = nil) {
        guard let id = current?.id else { return }
        do {
            try take(try store.saveReps(id, exercise, done: done, byHand: byHand, inSpite: inSpite, seconds: seconds, now: now()), for: id)
        } catch { show(error) }
    }

    private func take(_ result: RepResult, for id: UUID) throws {
        switch result {
        case .saved(let grace):
            refresh()
            if let grace { register(grace) }
        case .completed(let alarms):
            service.cancel(alarms)
            try finish(id)
            refresh()
        case .ignored: refresh()
        }
    }

    /// While the walk is on screen. Ends with it, or when the phone does not count.
    func countSteps() async {
        if stepAccess == .needed { await askForSteps() }
        guard let walk = current, walk.isWalk, let start = walk.startedAt else { return }
        for await count in steps.updates(since: start) {
            EventLog.add("\(count) steps after \(Int(now().timeIntervalSince(start))) s")
            do { try take(try store.saveSteps(walk.id, steps: count, now: now()), for: walk.id) } catch { show(error) }
        }
        refresh()
    }

    /// Steps from while nobody looked. Before anything decides that the break was missed.
    /// False when the phone gave no answer: then nobody knows, and that waits for the next
    /// look. Not for ever: an hour at most.
    @discardableResult private func readSteps(movesAlarm: Bool = true) async -> Bool {
        var isKnown = true
        await attempt {
            guard let walk = try store.openBreak(), let time = walk.walkTime(until: now()), steps.access == .granted
            else { return }
            let moves = try movesAlarm && !service.isRinging
            // An alarm does not wait long for it.
            guard let count = await steps.steps(in: time, within: moves ? 5 : 2) else {
                EventLog.add("no steps read: no answer")
                isKnown = now().timeIntervalSince(walk.graceUntil ?? walk.scheduledAt) > 3600
                return
            }
            EventLog.add("\(count) steps read for \(Int(time.duration)) s")
            try take(try store.saveSteps(walk.id, steps: count, movesAlarm: moves, now: now()), for: walk.id)
        }
        return isKnown
    }

    /// Asks for the steps the first time. Refused, the switch stays off.
    func setCountsWalks(_ counts: Bool) async {
        if counts, steps.access == .needed { await steps.ask() }
        do { try store.setCountsWalks(counts && steps.access == .granted) } catch { show(error) }
        refresh()
    }

    /// Has the user just walked? While the alarm is on screen, after it was answered: nothing waits for this. The phone counts
    /// late, so it is asked again. What was offered stays.
    func lookForSteps() async {
        while !Task.isCancelled, stepsBefore == nil, countsWalks, steps.access == .granted {
            guard let id = current?.id, let time = try? store.timeBefore(id, now: now()) else { return }
            let count = await steps.steps(in: time, within: 5)
            guard !Task.isCancelled, current?.id == id, step == .alarm else { return }
            EventLog.add("\(count.map(String.init) ?? "?") steps lately, in \(Int(time.duration)) s")
            if let count, count >= WalkBefore.steps { return stepsBefore = count }
            try? await Task.sleep(for: .seconds(3))
        }
    }

    func countStepsBefore() {
        guard let id = current?.id, let count = stepsBefore else { return }
        silence()
        do {
            if let alarms = try store.finishAsWalked(id, steps: count, now: now()) {
                service.cancel(alarms)
                try finish(id)
            }
            stepsBefore = nil
        } catch { show(error) }
        refresh()
    }

    func finishWalkByHand() {
        guard let id = current?.id else { return }
        do {
            if let alarms = try store.finishWalkByHand(id, now: now()) {
                service.cancel(alarms)
                try finish(id)
            }
        } catch { show(error) }
        refresh()
    }

    func skip() {
        silence()
        do { service.cancel(try store.skipOpenBreaks(now: now())) } catch { show(error) }
        refresh()
        // A break that was started early gets its alarm back, and after a late one the rest of the day moves.
        Task {
            await attempt { try await service.moveAlarms() }
            refresh()
        }
    }

    func useMeetingPass() {
        guard let id = current?.id else { return }
        silence()
        do {
            if let alarms = try store.useMeetingPass(id, now: now()) {
                service.cancel(alarms)
                try finish(id)
            }
        } catch { show(error) }
        refresh()
    }

    /// Shows how the break ended.
    private func finish(_ id: UUID) throws {
        current = try store.record(id)
        passesLeft = try store.passesLeft(for: id)
        newAwards = try store.awards(for: id, now: now())
        let wasPerfect = today.isPerfect, before = today.streak, summary = try store.summary(rings: service.access == .granted, now: now()), new = summary.streak
        gain = new.freezes > before.freezes ? .freeze : new.worth > before.worth ? .bolts : nil
        if let current, current.status == .completed {
            var what = moment(current, before: before, now: summary, wasPerfect: wasPerfect)
            // Nothing about him may keep the result from being shown.
            for (name, date) in (try? store.stories()) ?? [:] { if let one = Story(rawValue: name) { what.lastSeen[one] = date } }
            story = Story(after: what)
            if !hidesBoar { try? store.noteStory(story.rawValue, now: now()) }
        }
        step = .done
        // A late one moves the rest of the day.
        Task {
            await attempt { try await service.moveAlarms() }
            refresh()
        }
    }

    private func moment(_ record: BreakRecord, before: DayStreak, now: DaySummary, wasPerfect: Bool) -> Moment {
        var moment = Moment(kind: record.isWalk ? .walk : record.exercises.count > 1 ? .both : record.exercises == [.pushups] ? .pushups : .squats)
        moment.isExtra = record.isExtra
        moment.isPerfect = now.isPerfect && !wasPerfect
        for medal in newAwards.map(\.award) {
            switch medal {
            case .bestDay, .bestWeek: moment.isRecord = true
            case .backAgain: moment.isBack = true
            default: moment.prize = .other
            }
        }
        // The large one decides.
        switch Award.largest(of: newAwards.map(\.award)) {
        case .reps: moment.prize = .reps
        case .climb: moment.prize = .climb
        case .walk: moment.prize = .walk
        case .lift(let lift):
            moment.prize = switch lift {
            case .car: .lift(.car)
            case .elephant: .lift(.elephant)
            case .brachiosaurus: .lift(.longneck)
            case .blueWhale: .lift(.whale)
            }
        case .cleanWeek, .fourWeeks, .month: moment.prize = .weeks
        case .lightning: moment.prize = .quick
        case .overcoming: moment.prize = .overcoming
        default: break
        }
        guard !hidesStreaks else { return moment }
        moment.hasFreeze = gain == .freeze
        if now.streak.current > before.current {
            moment.newStreak = now.streak.current
            // It had been longer, and began again today.
            if before.current == 0, now.streak.best > 1 { moment.isBack = true }
        }
        return moment
    }

    func leaveDone() {
        current = nil
        refresh()
    }

    private func refresh() {
        do {
            schedule = try store.schedule()
            alarmAccess = service.access
            today = try store.summary(rings: alarmAccess == .granted, now: now())
            waitsForEvents = try store.waitsForEvents()
            countsWalks = try store.countsWalks()
            hidesStreaks = try store.hidesStreaks()
            hidesBoar = try store.hidesBoar()
            alarmSound = try service.sound
            calendarAccess = calendar.access
            cameraAccess = CameraAccess.status
            stepAccess = steps.access
            missingAlarms = try service.missingAlarms()
            proof = try service.proof()
            if let open = try store.openBreak() {
                if open.id != current?.id {
                    step = .alarm
                    stepsBefore = nil
                }
                current = open
                // Nobody has come back to the set: it waits like one not begun.
                if step == .mission, open.graceUntil == nil { step = .alarm }
                offersPractice = false
                passesLeft = try store.passesLeft(for: open.id)
                workEnds = try store.workEnd(for: open.id)
            } else {
                if step != .done { current = nil }
                // Not during a set: it reads the whole history.
                totals = try store.totals(now: now())
            }
        } catch { show(error) }
        tellWidget()
    }

    /// What the widget was told last.
    @ObservationIgnored private var glance: Glance?

    /// Nothing about the widget may stand in the way of a break, so a failure is only noted.
    private func tellWidget() {
        // Each rep puts the end of the break off a little. The widget need not know every time.
        if step == .mission, current != nil, let open = glance?.open, open.timeIntervalSince(now()) > 120 { return }
        guard let file = AppFiles.glance else { return }
        do {
            var new = try store.glance(now: now())
            new?.rings = alarmAccess == .granted && missingAlarms == 0
            guard new != glance else { return }
            if let new { try JSONEncoder().encode(new).write(to: file, options: .atomic) }
            glance = new
            WidgetCenter.shared.reloadTimelines(ofKind: "NextBreak")
        } catch { EventLog.add("the widget was not told: \(error)") }
    }

    private func register(_ grace: GraceChange) {
        Task { await attempt { try await service.register(grace) } }
    }

    private func attempt(_ work: () async throws -> Void) async {
        do { try await work() } catch { show(error) }
    }

    private func show(_ error: any Error) {
        EventLog.add("ERROR \(error)")
        self.error = String(localized: "Something went wrong. Your break may not be saved.")
    }
}
