/// A calendar month. Days are numbered from 1970-01-01, as everywhere here.
public struct Month: Hashable, Comparable, Sendable {
    /// Months since January of the year 0.
    public let index: Int

    public var year: Int { index / 12 }
    /// 1 to 12
    public var number: Int { index % 12 + 1 }
    public var next: Month { Month(index: index + 1) }
    public var days: Range<Int> { Self.day(year, number, 1)..<Self.day(next.year, next.number, 1) }

    public init(index: Int) { self.index = index }
    public init(year: Int, number: Int) { index = year * 12 + number - 1 }

    public init(containing day: Int) {
        // Close enough to be at most one month off.
        var month = Month(index: 1970 * 12 + Int((Double(day) / 30.436875).rounded(.down)))
        while month.days.lowerBound > day { month = Month(index: month.index - 1) }
        while month.days.upperBound <= day { month = month.next }
        self = month
    }

    public static func < (a: Month, b: Month) -> Bool { a.index < b.index }

    /// Gregorian. Years begin in March, so the leap day comes last.
    static func day(_ year: Int, _ month: Int, _ day: Int) -> Int {
        let y = month > 2 ? year : year - 1
        let inYear = (153 * ((month + 9) % 12) + 2) / 5 + day - 1
        return y * 365 + y / 4 - y / 100 + y / 400 + inYear - 719468
    }
}
