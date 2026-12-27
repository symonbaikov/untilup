/// The rarest medal: seven days in which push-ups got quicker and easier. Days are compared, not sets: in the evening
/// everybody is slower than in the morning.
public enum Overcoming {
    /// What the schedule has to ask for.
    public static let reps = 20
    public static let interval = 20

    /// The push-ups of one set, all counted by the camera.
    public struct Pace: Equatable, Sendable {
        public let day: Int
        /// From the first one to the last one.
        public let seconds: Double
        public let wasHard: Bool

        public init(day: Int, seconds: Double, wasHard: Bool) {
            self.day = day
            self.seconds = seconds
            self.wasHard = wasHard
        }
    }

    public static let days = 7
    /// Of the seven, so that a weekend is no hindrance. With a few sets each: nobody has to answer every alarm.
    static let daysWithSets = 5
    static let setsADay = 3
    /// The last day against the first.
    static let quicker = 0.9
    /// Less than this is not slower, but how the camera saw it.
    static let same = 1.02

    public static func isReached(_ sets: [Pace], today: Int) -> Bool {
        let first = today - days + 1
        let all = Dictionary(grouping: sets.filter { (first...today).contains($0.day) }, by: \.day).filter { $0.value.count >= setsADay }
        guard all.count >= daysWithSets, all[first] != nil, all[today] != nil else { return false }
        let each = all.sorted { $0.key < $1.key }.map { (seconds: median($0.value.map(\.seconds)), hard: Double($0.value.count(where: \.wasHard)) / Double($0.value.count)) }
        return each.last!.hard == 0 && each.last!.seconds <= each[0].seconds * quicker
            && zip(each, each.dropFirst()).allSatisfy { $1.seconds <= $0.seconds * same && $1.hard <= $0.hard }
    }
}
