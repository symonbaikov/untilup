import Foundation

/// What a finished break brought. The boar shows the best of it.
public struct Moment: Equatable, Sendable {
    public enum Kind: Sendable { case squats, pushups, both, walk }

    public var kind: Kind
    /// On top of the schedule.
    public var isExtra = false
    /// The best day or week so far.
    public var isRecord = false
    /// Any other new medal.
    public var hasMedal = false
    /// The first day that counts after a pause.
    public var isBack = false
    public var hasFreeze = false
    /// Days in a row, when this break added one. nil: it did not, or streaks are hidden.
    public var newStreak: Int?
    /// It was the last break of a day with every one done or passed.
    public var isPerfect = false
    /// Goes up by one with each break and each day, for the turns.
    public var turn = 0

    public init(kind: Kind) { self.kind = kind }
}

extension Story {
    /// The rarest first. When nothing came of the break, they take turns.
    public init(after moment: Moment) {
        let everyday: [Story] = switch moment.kind {
        case .squats: [.dash, .squat, .chase]
        case .pushups: [.dash, .pushup, .chase]
        case .both: [.dash, .squat, .chase, .pushup]
        case .walk: [.trot, .chase, .dash]
        }
        self = if moment.isRecord { .bar }
        else if moment.isBack { .rekindle }
        else if moment.hasMedal { .medal }
        else if moment.hasFreeze { .snow }
        else if let days = moment.newStreak, Self.isRound(days) { .rocket }
        else if moment.isPerfect { .perfect }
        else if moment.newStreak != nil { .bolt }
        else if moment.isExtra, moment.kind != .walk { .lift }
        else { everyday[abs(moment.turn) % everyday.count] }
    }

    /// Often at first, then every fifty days, and a year.
    public static func isRound(_ days: Int) -> Bool {
        [5, 10, 20, 30, 50, 75, 100, 365].contains(days) || days > 100 && days % 50 == 0
    }

    /// How high the mane stands: a little higher with every day in a row, and never too high. nil: streaks are hidden.
    public static func mane(streak: Int?) -> Double {
        guard let streak else { return 1 }
        return 0.9 + 0.35 * (1 - exp(-Double(streak) / 30))
    }
}
