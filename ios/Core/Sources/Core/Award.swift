/// A medal. `code` is what `medal_awards.medal_code` stores. Once given, kept.
public enum Award: Hashable, Sendable {
    /// Reps the camera counted, all time.
    case reps(Int)
    /// Breaks done, of any kind, also counted by hand.
    case breaks(Int)
    case climb(Climb)
    case walk(Walk)
    case lift(Lift)
    case month(Month)
    case cleanWeek
    case fourWeeks
    /// The day, as days since 1970-01-01, that had more breaks than any before it.
    case bestDay(Int)
    /// The Monday of the week that had more reps than any before it.
    case bestWeek(Int)
    case backAgain
    case afterMeeting
    case firstRing
    case ahead
    /// A set begun so soon after its alarm that nobody saw it.
    case lightning
    /// The push-ups got hard near the end, and the set was finished.
    case inSpite
    /// Squats, push-ups and a walk in one day.
    case allInOne
    /// A break when nothing was planned.
    case dayOff
    /// Seven days of push-ups, each day quicker and easier. See `Overcoming`.
    case overcoming

    public static let repSteps = [100, 500, 1000, 2500, 5000, 10000]
    public static let breakSteps = [1, 10, 25, 50, 75, 100, 150, 250, 350, 500, 750, 1000, 1500, 2000, 2500]
    public static let firstRings = 10
    public static let aheads = 5
    /// Seconds from the alarm to the start of the set.
    public static let lightningSeconds = 10

    /// Squats added up as height, by the metre.
    public enum Climb: String, CaseIterable, Sendable {
        case eiffelTower = "eiffel_tower"
        case burjKhalifa = "burj_khalifa"
        case montBlanc = "mont_blanc"
        case everest

        public var metres: Int {
            switch self {
            case .eiffelTower: 330
            case .burjKhalifa: 828
            case .montBlanc: 4806
            case .everest: 8849
            }
        }

        /// A guess: how far one squat lifts the body.
        public static let centimetresASquat = 40
        public var squats: Int { (metres * 100 + Self.centimetresASquat - 1) / Self.centimetresASquat }
    }

    /// Steps added up as distance.
    public enum Walk: String, CaseIterable, Sendable {
        case tenKilometres = "10_km"
        case halfMarathon = "half_marathon"

        public var metres: Int {
            switch self {
            case .tenKilometres: 10000
            case .halfMarathon: 21098
            }
        }

        /// A guess: the length of one step.
        public static let centimetresAStep = 70
        public var steps: Int { (metres * 100 + Self.centimetresAStep - 1) / Self.centimetresAStep }
    }

    /// Push-ups added up as weight.
    public enum Lift: String, CaseIterable, Sendable {
        case car
        case elephant
        case brachiosaurus
        case blueWhale = "blue_whale"

        /// What one of them weighs, about. For the third there are only estimates, from 28 to 47 tonnes.
        public var kilograms: Int {
            switch self {
            case .car: 2000
            case .elephant: 6000
            case .brachiosaurus: 35_000
            case .blueWhale: 120_000
            }
        }

        /// A guess: what the arms carry in one push-up, about two thirds of the body.
        public static let kilogramsAPushup = 40
        public var pushups: Int { (kilograms + Self.kilogramsAPushup - 1) / Self.kilogramsAPushup }
    }

    public var code: String {
        switch self {
        case .reps(let count): "reps_\(count)"
        case .breaks(let count): "breaks_\(count)"
        case .climb(let climb): "climb_\(climb.rawValue)"
        case .walk(let walk): "walk_\(walk.rawValue)"
        case .lift(let lift): "lift_\(lift.rawValue)"
        case .month(let month): "month_\(month.year)-\(month.number)"
        case .cleanWeek: "perfect_week"
        case .fourWeeks: "four_weeks"
        case .bestDay(let day): "best_day_\(day)"
        case .bestWeek(let monday): "best_week_\(monday)"
        case .backAgain: "back_again"
        case .afterMeeting: "after_meeting"
        case .firstRing: "first_ring"
        case .ahead: "ahead"
        case .lightning: "lightning"
        case .inSpite: "in_spite"
        case .allInOne: "all_in_one"
        case .dayOff: "day_off"
        case .overcoming: "overcoming"
        }
    }

    public init?(code: String) {
        func rest(_ prefix: String) -> String? { code.hasPrefix(prefix) ? String(code.dropFirst(prefix.count)) : nil }
        let fixed: [Award] = [.cleanWeek, .fourWeeks, .backAgain, .afterMeeting, .firstRing, .ahead, .lightning, .inSpite, .allInOne, .dayOff, .overcoming]
        if let award = fixed.first(where: { $0.code == code }) {
            self = award
        } else if let count = rest("reps_").flatMap(Int.init) {
            self = .reps(count)
        } else if let count = rest("breaks_").flatMap(Int.init) {
            self = .breaks(count)
        } else if let climb = rest("climb_").flatMap(Climb.init) {
            self = .climb(climb)
        } else if let walk = rest("walk_").flatMap(Walk.init) {
            self = .walk(walk)
        } else if let lift = rest("lift_").flatMap(Lift.init) {
            self = .lift(lift)
        } else if let parts = rest("month_")?.split(separator: "-").compactMap({ Int($0) }), parts.count == 2 {
            self = .month(Month(year: parts[0], number: parts[1]))
        } else if let day = rest("best_day_").flatMap(Int.init) {
            self = .bestDay(day)
        } else if let monday = rest("best_week_").flatMap(Int.init) {
            self = .bestWeek(monday)
        } else {
            return nil
        }
    }
}

extension Award {
    /// Of several that come at once the one shown large: what took longest. Records and firsts come by the way.
    public static func largest(of awards: [Award]) -> Award? {
        awards.enumerated().max { ($0.element.weight, -$0.offset) < ($1.element.weight, -$1.offset) }?.element
    }

    private var weight: Int {
        switch self {
        // The rarest of all.
        case .overcoming: 12
        case .climb: 11
        case .lift: 10
        case .walk: 9
        // Once, and its scene with it.
        case .lightning: 8
        case .month: 7
        case .reps: 6
        case .breaks: 5
        case .fourWeeks: 4
        case .cleanWeek: 3
        case .backAgain, .afterMeeting, .firstRing, .ahead, .inSpite, .allInOne, .dayOff: 2
        case .bestWeek: 1
        case .bestDay: 0
        }
    }
}
