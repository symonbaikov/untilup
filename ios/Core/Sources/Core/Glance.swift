import Foundation

/// What the widget knows. The app writes it down whenever something changes; the widget never opens the history.
/// It is enough for a week without the app: the breaks of the days to come are in it.
public struct Glance: Codable, Equatable, Sendable {
    public struct Day: Codable, Equatable, Sendable {
        public var start: Date
        /// When work is over. nil: written by a version that did not know it.
        public var until: Date?
        /// When something rings, from the moment of writing on.
        public var breaks: [Date]
        /// Every break of the day, and those done.
        public var slots: Int
        public var completed: Int

        public init(start: Date, until: Date? = nil, breaks: [Date], slots: Int, completed: Int = 0) {
            self.start = start
            self.until = until
            self.breaks = breaks
            self.slots = slots
            self.completed = completed
        }
    }

    /// What was done: today, and in the six days before.
    public struct Work: Codable, Equatable, Sendable {
        public var squats = 0
        public var pushups = 0
        public var steps = 0
        /// The oldest first, in repetitions or steps, see `inSteps`.
        public var past: [Int]
        /// For somebody who only walks.
        public var inSteps: Bool

        public init(past: [Int], inSteps: Bool) {
            self.past = past
            self.inSteps = inSteps
        }

        public var today: Int { inSteps ? steps : squats + pushups }
    }

    /// Today and the days after it, none left out.
    public var days: [Day]
    /// From then on nothing is known.
    public var ends: Date
    /// The clock the times were meant for. Alarms ring by the clock on the wall, wherever that is.
    public var zone: String
    /// Alarms are allowed, and all that should be set are.
    public var rings = true
    public var isOff = false
    /// Today counts already.
    public var isDone = false
    /// Nothing rings until then.
    public var quiet: Date?
    /// A break is on or waits, until this time.
    public var open: Date?
    /// Days in a row. nil: hidden.
    public var streak: Int?
    /// Until then it cannot have ended. Later nobody knows before the app looks.
    public var streakHolds: Date?
    public var hidesBoar = false
    /// nil: written by a version that did not know it.
    public var work: Work?

    public init(days: [Day], ends: Date, zone: String) {
        self.days = days
        self.ends = ends
        self.zone = zone
    }
}

extension Glance {
    public enum What: Equatable, Sendable {
        /// Later today.
        case next(Date)
        /// It rings, or somebody is at it.
        case now
        case quiet(until: Date)
        /// No break is left today. `counts`: it was enough for the day.
        case over(counts: Bool, next: Date?)
        case dayOff(next: Date?)
        case timeOff
        /// A time would be a promise nobody keeps.
        case silent
        /// The app was not opened for a week, or never.
        case unknown
    }

    /// Of the day, for the light in the pictures.
    public enum Part: Equatable, Sendable {
        case night, morning, day, evening

        /// The first full hour of each.
        static let hours = [5, 11, 17, 21]

        init(hour: Int) {
            self =
                switch hour {
                case 5..<11: .morning
                case 11..<17: .day
                case 17..<21: .evening
                default: .night
                }
        }
    }

    /// What to show from `date` on.
    public struct Look: Equatable, Sendable {
        public var date: Date
        public var what: What
        /// Of today. 0 of 0 when that says nothing.
        public var completed = 0
        public var slots = 0
        public var streak: Int?
        public var hidesBoar = false
        /// A few minutes before it rings.
        public var isSoon = false
        /// Another number for every break and every day, for something new to look at.
        public var turn = 0
        public var part = Part.day
        /// The work of today. All 0 on a day nobody has seen yet.
        public var work = Work(past: [], inSteps: false)
        /// Seven days, today the last.
        public var week: [Int] = []

        public init(date: Date, what: What) {
            self.date = date
            self.what = what
        }
    }

    /// For a widget without anything to read.
    public static func unknown(at date: Date) -> Look { Look(date: date, what: .unknown) }

    /// Before a break, when it is time to look forward to it.
    public static let soon: TimeInterval = 300

    public func look(at date: Date) -> Look {
        var look = Look(date: date, what: .unknown)
        look.hidesBoar = hidesBoar
        look.part = Part(hour: calendar.component(.hour, from: date))
        let gone = days.lastIndex { $0.start <= date } ?? 0
        if let work {
            look.week = (work.past + [work.today] + Array(repeating: 0, count: gone)).suffix(7)
            look.work = gone == 0 ? work : Work(past: [], inSteps: work.inSteps)
        }
        if isOff {
            look.what = .timeOff
            look.streak = streak
            return look
        }
        guard rings else {
            look.what = .silent
            return look
        }
        guard date < ends, let day = days.last(where: { $0.start <= date }) else { return look }
        look.completed = day.completed
        look.slots = day.slots
        if let streakHolds, date < streakHolds { look.streak = streak }
        let next = days.lazy.flatMap(\.breaks).first { $0 > date }
        // Written before it rang, and nobody has answered since: it waits until work is over.
        let isRinging = day.breaks.contains { $0 <= date && date < max($0.addingTimeInterval(Grace.missedAfter), day.until ?? $0) }
        if let open, date < open {
            look.what = .now
        } else if isRinging {
            look.what = .now
        } else if let quiet, date < quiet {
            look.what = .quiet(until: quiet)
        } else if let next, day.breaks.contains(next) {
            look.what = .next(next)
            // Counted from the end: those that rang already are not in the list.
            look.turn = Int(day.start.timeIntervalSinceReferenceDate / 86400) * 3 + day.slots - day.breaks.count { $0 > date }
            look.isSoon = next.timeIntervalSince(date) <= Self.soon
        } else if day.slots > 0 {
            look.what = .over(counts: isDone && day == days.first, next: next)
        } else {
            look.what = .dayOff(next: next)
        }
        return look
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone) ?? .current
        return calendar
    }

    /// Now, and each time something else has to be shown. At most `limit`; then the widget asks again.
    public func looks(from now: Date, limit: Int) -> [Look] {
        var times = days.flatMap(\.breaks).flatMap { [$0.addingTimeInterval(-Self.soon), $0, $0.addingTimeInterval(Grace.missedAfter)] }
        times += days.flatMap { day in Part.hours.compactMap { calendar.date(bySettingHour: $0, minute: 0, second: 0, of: day.start) } }
        times += days.map(\.start) + days.compactMap(\.until) + [ends] + [quiet, open, streakHolds].compactMap(\.self)
        var looks = [look(at: now)]
        for time in times.filter({ $0 > now }).sorted() {
            guard looks.count < limit else { break }
            var next = look(at: time)
            next.date = looks.last!.date
            guard next != looks.last else { continue }
            next.date = time
            looks.append(next)
        }
        return looks
    }

    /// The same times by the clock of another place. An alarm for ten rings at ten there, too.
    public func moved(to zone: TimeZone) -> Glance {
        guard zone.identifier != self.zone, let old = TimeZone(identifier: self.zone) else { return self }
        func move(_ date: Date) -> Date {
            let shift = old.secondsFromGMT(for: date) - zone.secondsFromGMT(for: date)
            return date.addingTimeInterval(Double(shift))
        }
        var moved = self
        moved.zone = zone.identifier
        moved.days = days.map { Day(start: move($0.start), until: $0.until.map(move), breaks: $0.breaks.map(move), slots: $0.slots, completed: $0.completed) }
        moved.ends = move(ends)
        moved.streakHolds = streakHolds.map(move)
        // A pause and a break under way are moments, not times on the wall.
        return moved
    }
}
