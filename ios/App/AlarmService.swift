import AlarmKit
import Core
import Foundation
import Storage

/// Carries out what the store decided about alarms. The store writes first, so an
/// alarm that fires is always known.
@MainActor
final class AlarmService {
    struct Denied: Error {}

    let store: BreakStore
    /// The time. The tests have days of their own.
    let now: () -> Date
    private let backend: any AlarmBackend
    private var lastMatch: Task<Int, any Error>?

    init(store: BreakStore, backend: any AlarmBackend, now: @escaping () -> Date = { .now }) {
        self.store = store
        self.now = now
        self.backend = backend
    }

    var access: PermissionCard.Status {
        switch backend.authorization {
        case .authorized: .granted
        case .notDetermined: .needed
        default: .denied
        }
    }

    func ask() async throws { _ = try await backend.authorize() }

    /// Asks for permission when needed, saves, and makes the alarms match.
    /// Saving the same schedule again repairs missing alarms.
    func save(_ schedule: Schedule, startToday: Bool = false) async throws {
        if schedule.enabled {
            var state = backend.authorization
            if state == .notDetermined { state = try await backend.authorize() }
            guard state == .authorized else { throw Denied() }
        }
        _ = try await match(renewing: true) {
            try self.store.save(schedule, system: $0, startToday: startToday, rings: self.access == .granted, now: self.now())
        }
    }

    /// Sets alarms the system has lost, and drops ones we do not know. Returns how many
    /// were lost. `renewing`: also those with other words or another sound than now. Only when the
    /// app is open: behind a locked screen there may not be the time to set all of them again.
    func repair(renewing: Bool = false) async throws -> Int {
        guard backend.authorization == .authorized else { return 0 }
        return try await match(renewing: renewing) { try self.store.repair(system: $0, now: self.now()) }
    }

    /// After a break was taken early, held, given back or done late, or its time has passed.
    func moveAlarms() async throws {
        guard try store.needsRepair(system: Set(backend.alarms().map(\.id)), now: now()) else { return }
        let lost = try await repair()
        if lost > 0 { EventLog.add("\(lost) lost alarms set again") }
    }

    /// One at a time: alarms still being set would look lost to a second pass, which would
    /// set them twice. Returns how many the system had lost.
    private func match(
        renewing: Bool, _ compare: @escaping @MainActor (Set<UUID>) throws -> SlotChanges
    ) async throws -> Int {
        let before = lastMatch
        let task = Task {
            _ = await before?.result
            var system = Set(try backend.alarms().map(\.id))
            // Another language or sound: all of them are set again, as if the system had none.
            // Not under a ringing one, that would silence it.
            let spoken = type(of: backend).spoken, sound = try sound
            let renews = try renewing && (backend.language != spoken || backend.sound != sound.name) && !isRinging
            var lost: Int?
            if renews {
                lost = try store.slotAlarmIDs().subtracting(system).count
                system.subtract(try store.registeredAlarmIDs())
                EventLog.add("alarms are set again in \(spoken ?? "?"), sound \(sound.name ?? "system")")
            }
            let changes = try compare(system)
            try await apply(changes, sound)
            if renews {
                backend.language = spoken
                backend.sound = sound.name
            }
            return lost ?? changes.lost
        }
        lastMatch = task
        return try await task.value
    }

    private func apply(_ changes: SlotChanges, _ sound: AlarmSound) async throws {
        if changes.add.isEmpty, changes.cancel.isEmpty, changes.due.isEmpty { return }
        changes.cancel.forEach(backend.cancel)
        for (i, slot) in changes.add.enumerated() {
            do {
                try await backend.schedule(
                    slot.id,
                    at: .relative(.init(
                        time: .init(hour: slot.minute / 60, minute: slot.minute % 60),
                        repeats: .weekly(slot.workDays.weekdays))),
                    .slot, sound)
            } catch {
                EventLog.add("slot alarm \(slot.minute) failed: \(error)")
                try store.removeRegistrations(changes.add[i...].map(\.id) + changes.due.map(\.id))
                throw error
            }
        }
        for (i, due) in changes.due.enumerated() {
            do { try await backend.schedule(due.id, at: .fixed(due.at), due.isMoved ? .slot : .due, sound) } catch {
                EventLog.add("due alarm failed: \(error)")
                try store.removeRegistrations(changes.due[i...].map(\.id))
                throw error
            }
            EventLog.add("a break is due at \(due.at.formatted(date: .omitted, time: .shortened))")
        }
        EventLog.add("alarms matched: \(changes.add.count) added, \(changes.cancel.count) cancelled")
        if changes.add.count < 4 {
            for slot in changes.add { EventLog.add("minute \(slot.minute) rings on days \(slot.workDays.mask)") }
        }
    }

    /// Slot alarms the schedule needs and the system does not have.
    func missingAlarms() throws -> Int {
        try store.missingAlarms(system: Set(try backend.alarms().map(\.id)), now: now())
    }

    /// The user met a ringing alarm: pressed stop or open, or came to the app.
    func contact(_ alarmID: UUID, via: String) async throws {
        let result = try store.recordContact(alarmID: alarmID, now: now())
        EventLog.add("\(via) \(alarmID.short): \(result.logText)")
        switch result {
        case .ringing(_, let grace): try await register(grace)
        case .alreadyHandled(let id): if let grace = try store.renewGrace(id, now: now()) { try await register(grace) }
        case .quiet(_, let alarms): cancel(alarms)
        case .test, .ignored: break
        }
        // For people who answer alarms and never open the app otherwise.
        do { try await moveAlarms() } catch { EventLog.add("moving alarms failed: \(error)") }
    }

    /// The user looks at the app, whatever brought them. A break that waits is on then, also when nobody heard its alarm.
    func arrive() async throws {
        guard access == .granted else { return }
        let result = try store.arrive(now: now())
        switch result {
        case .ringing(_, let grace): try await register(grace)
        case .quiet(_, let alarms): cancel(alarms)
        case .alreadyHandled, .test, .ignored: return
        }
        EventLog.add("a break waits: \(result.logText)")
        do { try await moveAlarms() } catch { EventLog.add("moving alarms failed: \(error)") }
    }

    #if DEBUG
    /// What the system holds, to see that nothing is left to ring.
    var debugCount: String {
        let system = Set((try? backend.alarms().map(\.id)) ?? [])
        let slots = (try? store.slotAlarmIDs()) ?? []
        let moved = (try? store.movedAlarmIDs()) ?? []
        return "Alarms set: \(system.intersection(slots).count) for breaks, \(system.subtracting(slots).subtracting(moved).count) other, \(system.intersection(moved).count) moved, language \(backend.language ?? "unknown"), sound \(backend.sound ?? "system"), \((try? ringing.count) ?? 0) ringing"
    }
    #endif

    var isRinging: Bool {
        get throws { try backend.alarms().contains(where: \.isRinging) }
    }

    var ringing: Set<UUID> {
        get throws { Set(try backend.alarms().filter(\.isRinging).map(\.id)) }
    }

    /// It rings in front of the open app. It rings on, and no other alarm is moved: that could silence it.
    func meet(_ alarmID: UUID) async throws {
        guard try store.isForBreak(alarmID: alarmID) else { return }
        let result = try store.recordContact(alarmID: alarmID, now: now())
        EventLog.add("app is open, alarm \(alarmID.short): \(result.logText)")
        switch result {
        case .ringing(_, let grace): try await register(grace)
        case .quiet(_, let alarms): cancel(alarms)
        case .alreadyHandled, .test, .ignored: break
        }
    }

    func stopRinging(_ id: UUID) { backend.stop(id) }

    func contactRinging() async throws {
        for alarm in try backend.alarms() where alarm.isRinging {
            backend.stop(alarm.id)
            try await contact(alarm.id, via: "app opened, alarm")
        }
    }

    func cancel(_ ids: [UUID]) { ids.forEach(backend.cancel) }

    /// The one every alarm is set with from now on.
    var sound: AlarmSound {
        get throws { .chosen(try store.alarmSound()) }
    }

    /// Returns how many alarms the system had lost. A test that is on its way begins its minute anew.
    func change(to sound: AlarmSound) async throws -> Int {
        try store.setAlarmSound(sound.name)
        let lost = try await repair(renewing: true)
        if let at = try proof().test, at > now() { try await test() }
        return lost
    }

    /// "Ring in one minute".
    func test() async throws {
        let test = try store.startTest(now: now())
        cancel(test.stale)
        do { try await backend.schedule(test.id, at: .fixed(test.at), .test, sound) } catch {
            EventLog.add("test alarm failed: \(error)")
            try store.removeRegistrations([test.id])
            throw error
        }
        // Another one may have taken its place while the system was busy.
        if try !store.registeredAlarmIDs().contains(test.id) { backend.cancel(test.id) }
        EventLog.add("test alarm at \(test.at.formatted(date: .omitted, time: .standard))")
    }

    func proof() throws -> AlarmProof {
        try store.proof(system: Set(try backend.alarms().map(\.id)), now: now())
    }

    /// Replaces the grace alarm.
    func register(_ grace: GraceChange) async throws {
        cancel(grace.stale)
        do {
            try await backend.schedule(grace.id, at: .fixed(grace.at), .again, sound)
        } catch {
            EventLog.add("grace alarm failed: \(error)")
            try store.removeRegistrations([grace.id])
            throw error
        }
        // The break may have ended, or its alarm moved on, while the system was busy.
        if try !store.registeredAlarmIDs().contains(grace.id) { backend.cancel(grace.id) }
        EventLog.add("grace alarm \(grace.id.short) at \(grace.at.formatted(date: .omitted, time: .standard))")
    }
}

extension ContactResult {
    fileprivate var logText: String {
        switch self {
        case .ringing(let id, _): "break \(id.short) is ringing"
        case .alreadyHandled(let id): "break \(id.short) already ringing"
        case .quiet(let id, _): "break \(id.short) waits without a sound"
        case .test: "the test"
        case .ignored: "ignored"
        }
    }
}

extension UUID {
    var short: String { String(uuidString.prefix(4)) }
}
