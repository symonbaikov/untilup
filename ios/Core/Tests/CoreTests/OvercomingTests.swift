import Testing
@testable import Core

@Suite struct OvercomingTests {
    /// Seconds of the three sets of each day, the last being today, day 6. nil: none that day.
    private func isReached(_ days: [Double?], hard: [Int: Int] = [:], sets: Int = 3, today: Int = 6) -> Bool {
        let all = days.enumerated().flatMap { day, seconds in
            (0..<sets).compactMap { i in
                // The middle one counts. One very slow set a day changes nothing.
                seconds.map { Overcoming.Pace(day: day, seconds: $0 + [0, -1, 60][i % 3], wasHard: i < hard[day, default: 0]) }
            }
        }
        return Overcoming.isReached(all, today: today)
    }

    @Test func sevenDaysEachQuicker() {
        #expect(isReached([60, 58, 56, 54, 52, 50, 48]))
        #expect(isReached([60, nil, nil, 56, 54, 52, 48]))
        // Not a tenth quicker.
        #expect(!isReached([60, 59, 58, 57, 56, 56, 55]))
        // Slower than the day before, once.
        #expect(!isReached([60, 58, 50, 54, 52, 50, 48]))
        // As quick as the camera can tell.
        #expect(isReached([60, 58, 50, 50.5, 50, 50, 48]))
    }

    @Test func eachDayEasier() {
        let days: [Double?] = [60, 58, 56, 54, 52, 50, 48]
        #expect(isReached(days, hard: [0: 3, 1: 2, 2: 2, 3: 1]))
        #expect(!isReached(days, hard: [0: 1, 3: 2]))
        #expect(!isReached(days, hard: [0: 1, 1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1]))
    }

    @Test func aWholeWeekAndEnoughOfIt() {
        #expect(!isReached([nil, 58, 56, 54, 52, 50, 48]))
        #expect(!isReached([60, 58, 56, 54, 52, 48, nil]))
        #expect(!isReached([60, nil, nil, nil, 52, 50, 48]))
        #expect(!isReached([60, 58, 56, 54, 52, 50, 48], sets: 2))
        #expect(!isReached([60, 58, 56, 54, 52, 50, 48], today: 7))
        #expect(!Overcoming.isReached([], today: 6))
    }

    @Test func aSetIsTimedFromTheFirstToTheLast() {
        var effort = Effort()
        #expect(effort.seconds == nil)
        for (time, reps) in [(1.0, 0), (3, 1), (3.5, 1), (5, 2), (9, 3), (12, 3)] { effort.add(at: time, reps: reps, isDown: false, risingSince: nil, isSeen: true) }
        #expect(effort.seconds == 6)
    }
}
