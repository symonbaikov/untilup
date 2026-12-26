/// A medal. `code` is what `medal_awards.medal_code` stores. Once given, kept.
public enum Award: Hashable, Sendable {
    /// Reps the camera counted, all time.
    case reps(Int)
    /// Breaks done, of any kind, also counted by hand.
    case breaks(Int)
    case climb(Climb)
    case walk(Walk)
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

    public static let repSteps = [100, 500, 1000, 2500, 5000, 10000]
    public static let breakSteps = [1, 10, 25, 50, 75, 100, 150, 250, 350, 500, 750, 1000, 1500, 2000, 2500]
    public static let firstRings = 10
    public static let aheads = 5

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

    public var code: String {
        switch self {
        case .reps(let count): "reps_\(count)"
        case .breaks(let count): "breaks_\(count)"
        case .climb(let climb): "climb_\(climb.rawValue)"
        case .walk(let walk): "walk_\(walk.rawValue)"
        case .month(let month): "month_\(month.year)-\(month.number)"
        case .cleanWeek: "perfect_week"
        case .fourWeeks: "four_weeks"
        case .bestDay(let day): "best_day_\(day)"
        case .bestWeek(let monday): "best_week_\(monday)"
        case .backAgain: "back_again"
        case .afterMeeting: "after_meeting"
        case .firstRing: "first_ring"
        case .ahead: "ahead"
        }
    }

    public init?(code: String) {
        func rest(_ prefix: String) -> String? { code.hasPrefix(prefix) ? String(code.dropFirst(prefix.count)) : nil }
        let fixed: [Award] = [.cleanWeek, .fourWeeks, .backAgain, .afterMeeting, .firstRing, .ahead]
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
        case .climb: 9
        case .walk: 8
        case .month: 7
        case .reps: 6
        case .breaks: 5
        case .fourWeeks: 4
        case .cleanWeek: 3
        case .backAgain, .afterMeeting, .firstRing, .ahead: 2
        case .bestWeek: 1
        case .bestDay: 0
        }
    }
}
