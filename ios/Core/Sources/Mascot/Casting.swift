import Foundation

/// What a finished break brought. The boar shows the best of it.
public struct Moment: Equatable, Sendable {
    public enum Kind: Sendable { case squats, pushups, both, walk }

    /// What all his push-ups weigh together.
    public enum Load: Sendable { case car, elephant, longneck, whale }

    public enum Prize: Equatable, Sendable { case reps, climb, walk, weeks, other, lift(Load), quick, overcoming }

    public var kind: Kind
    /// On top of the schedule.
    public var isExtra = false
    /// The best day or week so far.
    public var isRecord = false
    /// What the largest of the other new medals is for.
    public var prize: Prize?
    /// The first day that counts after a pause.
    public var isBack = false
    public var hasFreeze = false
    /// Days in a row, when this break added one. nil: it did not, or streaks are hidden.
    public var newStreak: Int?
    /// It was the last break of a day with every one done or passed.
    public var isPerfect = false
    /// When each story was last seen. None twice before all the others had their turn.
    public var lastSeen: [Story: Date] = [:]

    public init(kind: Kind) { self.kind = kind }
}

extension Story {
    /// The rarest first. When nothing came of the break, they take turns.
    public init(after moment: Moment) {
        self = if let prize = moment.prize {
            switch prize {
            case .reps: .rock
            case .climb: .peak
            case .walk: .road
            case .weeks: .town
            case .lift(.car): .car
            case .lift(.elephant): .elephant
            case .lift(.longneck): .longneck
            case .lift(.whale): .whale
            case .quick: .thunder
            case .overcoming: .globe
            case .other: .meteor
            }
        }
        else if moment.isRecord { .record }
        else if moment.isBack { .rekindle }
        else if moment.hasFreeze { .snow }
        else if let days = moment.newStreak, Self.isRound(days) { .rocket }
        else if moment.isPerfect { .perfect }
        else if moment.newStreak != nil { .bolt }
        else if moment.isExtra, moment.kind != .walk { .lift }
        else { Self.next(of: Self.everyday(moment.kind), lastSeen: moment.lastSeen) }
    }

    /// What an ordinary break can bring: what goes with the exercise, and what goes with any.
    static func everyday(_ kind: Moment.Kind) -> [Story] {
        let own: [Story] = switch kind {
        case .squats: legs
        case .pushups: arms
        case .both: legs + arms
        case .walk: way
        }
        return own + any
    }

    /// Squats: down and up, jumps, and keeping his balance on two legs or on something that rolls.
    static let legs: [Story] = [
        .squat, .upright, .log, .planes, .pump, .bar,
        .header, .trampoline, .circus, .rope, .puddle, .seesaw, .mushroom, .frog, .pogo, .unicycle, .surf, .dance, .cannon,
    ]

    /// Push-ups: strength, the front hooves, and close to the ground.
    static let arms: [Story] = [
        .pushup, .clap, .onefoot, .stack, .quake,
        .drums, .juggle, .dig, .turnip, .nut, .tower, .headspin, .cartwheel, .bowling, .roll,
    ]

    /// A walk: he is on his way somewhere.
    static let way: [Story] = [
        .trot, .leaves, .stones, .hurdles, .tightrope, .hopscotch, .stairs,
        .dash, .chase, .skate, .kite, .snowball, .sled, .snail, .moonwalk, .tiptoe, .banana, .windy, .tailchase, .wheel, .ring,
        .hotair, .rainbow, .finish,
    ]

    /// Something nice happens to him, whatever was done.
    static let any: [Story] = [
        .balloon, .butterfly, .apple, .bush, .glass, .afar, .backrub, .wake, .papers, .star, .bubbles, .gift, .popcorn, .toast,
        .candles, .fireworks, .clock, .rain, .cloud, .dandelion, .flower, .bee, .bird, .pinwheel, .laptop, .podium, .curtain,
        .hiccup, .poof, .peek, .tiny, .feather, .chair,
    ]

    /// One that was never seen, or else the one seen longest ago. The new ones come in a mixed order, always the same.
    static func next(of stories: [Story], lastSeen: [Story: Date]) -> Story {
        let order = Dictionary(uniqueKeysWithValues: allCases.enumerated().map { ($1, chance($0, 7)) })
        return stories.min { a, b in
            let x = lastSeen[a] ?? .distantPast, y = lastSeen[b] ?? .distantPast
            return x == y ? order[a]! < order[b]! : x < y
        }!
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
