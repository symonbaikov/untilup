import Foundation

/// One break that was done.
public struct DoneBreak: Equatable, Sendable {
    public let id: UUID
    public let day: Int
    public let endedAt: Date
    /// Only what the camera counted.
    public var squats = 0
    public var pushups = 0
    /// Only what the phone counted.
    public var steps = 0
    /// How often its alarm was answered.
    public var rings = 0
    /// Done before its time.
    public var isEarly = false
    /// Held by a meeting, and done after it.
    public var waited = false
    /// A set begun within `Award.lightningSeconds` of its alarm.
    public var wasQuick = false
    /// On top of the schedule.
    public var isExtra = false
    /// What it was made of, whoever counted.
    public var moves: Set<Move> = []

    public var reps: Int { squats + pushups }

    public init(
        id: UUID = UUID(), day: Int, endedAt: Date, squats: Int = 0, pushups: Int = 0, steps: Int = 0,
        rings: Int = 0, isEarly: Bool = false, waited: Bool = false, wasQuick: Bool = false, isExtra: Bool = false, moves: Set<Move> = []
    ) {
        self.id = id
        self.day = day
        self.endedAt = endedAt
        self.squats = squats
        self.pushups = pushups
        self.steps = steps
        self.rings = rings
        self.isEarly = isEarly
        self.waited = waited
        self.wasQuick = wasQuick
        self.isExtra = isExtra
        self.moves = moves
    }
}

/// Everything medals are worked out from. The whole of it is read again each time, so a medal
/// thought of later is given for what was done before, with the day it was really earned.
public struct History: Sendable {
    /// Records need something to beat: so many earlier days, or weeks.
    public static let daysBeforeARecord = 5
    public static let weeksBeforeARecord = 2
    /// Days without a single break before a return is one.
    static let daysAway = 7

    public struct Earned: Equatable, Sendable {
        public let award: Award
        /// The break that did it. nil: it is so now, for reasons beyond one break.
        public let by: DoneBreak?

        public init(award: Award, by: DoneBreak?) {
            self.award = award
            self.by = by
        }
    }

    /// A medal still to come.
    public struct Goal: Equatable, Sendable {
        public let award: Award
        public let done: Int
        public let total: Int
        public var left: Int { max(0, total - done) }

        public init(_ award: Award, done: Int, total: Int) {
            self.award = award
            self.done = done
            self.total = total
        }
    }

    /// In the order they were done.
    public let breaks: [DoneBreak]
    public let days: [Int: DayTally]
    let workDays: WorkDays
    public let today: Int

    /// `days` holds every day that has breaks. Today's tally includes the ones to come.
    public init(breaks: [DoneBreak], days: [Int: DayTally], workDays: WorkDays, today: Int) {
        self.breaks = breaks
        self.days = days
        self.workDays = workDays
        self.today = today
    }

    // MARK: What is due

    public func earned() -> [Earned] {
        var all = Self.reach(Award.breakSteps.map { ($0, .breaks($0)) }, breaks) { _ in 1 }
        all += Self.reach(Award.repSteps.map { ($0, .reps($0)) }, breaks, \.reps)
        all += Self.reach(Award.Climb.allCases.map { ($0.squats, .climb($0)) }, breaks, \.squats)
        all += Self.reach(Award.Walk.allCases.map { ($0.steps, .walk($0)) }, breaks, \.steps)
        all += Self.reach(Award.Lift.allCases.map { ($0.pushups, .lift($0)) }, breaks, \.pushups)
        all += Self.reach([(1, .afterMeeting)], breaks) { $0.waited ? 1 : 0 }
        all += Self.reach([(Award.firstRings, .firstRing)], breaks) { $0.rings == 1 ? 1 : 0 }
        all += Self.reach([(1, .lightning)], breaks) { $0.wasQuick ? 1 : 0 }
        all += Self.reach([(Award.aheads, .ahead)], breaks) { $0.isEarly ? 1 : 0 }
        all += Self.reach([(1, .dayOff)], breaks) { $0.isExtra && isOff($0.day) ? 1 : 0 }
        if let full = dayOfAll { all.append(Earned(award: .allInOne, by: full)) }
        all += records(by: \.day, after: Self.daysBeforeARecord) { _ in 1 }.map { Earned(award: .bestDay($0), by: $1) }
        all += records(by: { Week.monday(of: $0.day) }, after: Self.weeksBeforeARecord, \.reps)
            .map { Earned(award: .bestWeek($0), by: $1) }
        for month in Set(days.keys.map(Month.init(containing:))) {
            let counted = countedDays(in: month), needed = needed(in: month)
            if needed > 0, counted.count >= needed {
                all.append(Earned(award: .month(month), by: lastBreak(of: counted[needed - 1])))
            }
        }
        if let day = dayBack { all.append(Earned(award: .backAgain, by: lastBreak(of: day))) }
        if Week(today: today, workDays: workDays, days: days).goal.state == .reached {
            all.append(Earned(award: .cleanWeek, by: nil))
        }
        if Week.run(today: today, workDays: workDays, days: days).best >= 4 {
            all.append(Earned(award: .fourWeeks, by: nil))
        }
        return all
    }

    /// The next one of each kind, the nearest first. `moves` keeps out what this user never does.
    public func next(given: Set<Award>, moves: Set<Move>) -> [Goal] {
        let reps = breaks.reduce(0) { $0 + $1.reps }, squats = breaks.reduce(0) { $0 + $1.squats }
        let steps = breaks.reduce(0) { $0 + $1.steps }, pushups = breaks.reduce(0) { $0 + $1.pushups }
        var goals: [Goal?] = [
            Award.breakSteps.first { !given.contains(.breaks($0)) }.map { Goal(.breaks($0), done: breaks.count, total: $0) }
        ]
        if moves != [.walk] || reps > 0 {
            goals.append(Award.repSteps.first { !given.contains(.reps($0)) }.map { Goal(.reps($0), done: reps, total: $0) })
        }
        if moves.contains(.squats) || squats > 0 {
            goals.append(Award.Climb.allCases.first { !given.contains(.climb($0)) }
                .map { Goal(.climb($0), done: squats, total: $0.squats) })
        }
        if moves.contains(.pushups) || pushups > 0 {
            goals.append(Award.Lift.allCases.first { !given.contains(.lift($0)) }
                .map { Goal(.lift($0), done: pushups, total: $0.pushups) })
        }
        if moves.contains(.walk) || steps > 0 {
            goals.append(Award.Walk.allCases.first { !given.contains(.walk($0)) }
                .map { Goal(.walk($0), done: steps, total: $0.steps) })
        }
        var special: [Goal] = [
            Goal(.ahead, done: breaks.count(where: \.isEarly), total: Award.aheads),
            Goal(.firstRing, done: breaks.count { $0.rings == 1 }, total: Award.firstRings),
            Goal(.afterMeeting, done: breaks.count(where: \.waited), total: 1),
        ]
        // A walk begins by itself, with the answer.
        if moves != [.walk] { special.insert(Goal(.lightning, done: 0, total: 1), at: 2) }
        if moves.contains(.pushups) { special.append(Goal(.inSpite, done: 0, total: 1)) }
        if workDays != .everyDay { special.append(Goal(.dayOff, done: 0, total: 1)) }
        // Only for who does all three anyway.
        if moves.union(breaks.flatMap(\.moves)).count == Move.allCases.count { special.append(Goal(.allInOne, done: 0, total: 1)) }
        goals.append(special.first { !given.contains($0.award) })
        if !given.contains(.fourWeeks) {
            goals.append(Goal(.fourWeeks, done: Week.run(today: today, workDays: workDays, days: days).current, total: 4))
        }
        goals.append(nextMonth(given: given))
        return goals.compactMap { $0 }.enumerated()
            .sorted { a, b in
                let near = (a.element.done * b.element.total, b.element.done * a.element.total)
                return near.0 == near.1 ? a.offset < b.offset : near.0 > near.1
            }
            .map(\.element)
    }

    /// Breaks of the day, or reps of the week, that a record stands for. The day may have got
    /// better since the medal was given.
    public func value(of award: Award) -> Int? {
        switch award {
        case .bestDay(let day): breaks.count { $0.day == day }
        case .bestWeek(let monday): breaks.reduce(0) { $0 + (Week.monday(of: $1.day) == monday ? $1.reps : 0) }
        default: nil
        }
    }

    // MARK: Rules

    /// Nothing was planned that day.
    private func isOff(_ day: Int) -> Bool {
        days[day]?.isOff == true || !workDays.contains(dayNumber: day) && (days[day]?.slots ?? 0) == 0
    }

    /// The first break that made a day one of squats, push-ups and a walk.
    private var dayOfAll: DoneBreak? {
        var done: [Int: Set<Move>] = [:]
        return breaks.first {
            done[$0.day, default: []].formUnion($0.moves)
            return done[$0.day]!.count == Move.allCases.count
        }
    }

    /// The break with which each total was reached.
    private static func reach(
        _ steps: [(total: Int, award: Award)], _ breaks: [DoneBreak], _ amount: (DoneBreak) -> Int
    ) -> [Earned] {
        var left = steps[...], sum = 0, found: [Earned] = []
        for done in breaks {
            sum += amount(done)
            while let step = left.first, sum >= step.total {
                found.append(Earned(award: step.award, by: done))
                left.removeFirst()
            }
            if left.isEmpty { break }
        }
        return found
    }

    /// Days, or weeks, that beat all before them, each with the break that did it.
    private func records(
        by period: (DoneBreak) -> Int, after enough: Int, _ amount: (DoneBreak) -> Int
    ) -> [(Int, DoneBreak)] {
        var best = 0, before = 0, found: [(Int, DoneBreak)] = []
        for (when, breaks) in Dictionary(grouping: breaks, by: period).sorted(by: { $0.key < $1.key }) {
            var sum = 0, winner: DoneBreak?
            for done in breaks {
                sum += amount(done)
                if sum > best, winner == nil { winner = done }
            }
            guard sum > 0 else { continue }
            if before >= enough, let winner { found.append((when, winner)) }
            best = max(best, sum)
            before += 1
        }
        return found
    }

    private func countedDays(in month: Month) -> [Int] { month.days.filter { days[$0]?.counts == true } }

    /// Half of the month's work days, as half of a day's breaks is enough for the day. Time off
    /// is not left out: half is little enough, and a medal for one week would mean nothing.
    private func needed(in month: Month) -> Int {
        let first = days.keys.min() ?? today
        let work = month.days.count { day in
            if let tally = days[day], tally.slots > 0 { return true }
            // Nothing is known about days before the app and to come, so today's schedule stands in.
            return (day < first || day >= today || days[day]?.isOff == true) && workDays.contains(dayNumber: day)
        }
        return (work + 1) / 2
    }

    /// This month's while it can still be had, or the next one.
    private func nextMonth(given: Set<Award>) -> Goal? {
        let month = Month(containing: today)
        let counted = countedDays(in: month).count, needed = needed(in: month)
        let ahead = month.days.count { day in
            day >= today && days[day]?.counts != true && (workDays.contains(dayNumber: day) || (days[day]?.slots ?? 0) > 0)
        }
        if !given.contains(.month(month)), needed > 0, counted + ahead >= needed {
            return Goal(.month(month), done: counted, total: needed)
        }
        return Goal(.month(month.next), done: 0, total: self.needed(in: month.next))
    }

    /// The first day that counts after a week or more without a break.
    private var dayBack: Int? {
        var last: Int?, isBack = false
        for day in Set(breaks.map(\.day)).sorted() {
            if let last, day - last > Self.daysAway { isBack = true }
            if isBack, days[day]?.counts == true { return day }
            last = day
        }
        return nil
    }

    /// nil for today: the last break may have been passed, not done.
    private func lastBreak(of day: Int) -> DoneBreak? { day == today ? nil : breaks.last { $0.day == day } }
}
