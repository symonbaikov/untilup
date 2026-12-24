import Testing

@testable import Mascot

struct CastingTests {
    private func story(_ kind: Moment.Kind = .squats, _ change: (inout Moment) -> Void = { _ in }) -> Story {
        var moment = Moment(kind: kind)
        change(&moment)
        return Story(after: moment)
    }

    @Test("all of them can be seen, the two of Today aside")
    func all() {
        var seen: Set<Story> = [.sleep, .thaw]
        for kind in [Moment.Kind.squats, .pushups, .both, .walk] {
            for turn in 0..<12 { seen.insert(story(kind) { $0.turn = turn }) }
        }
        seen.formUnion([
            story { $0.isRecord = true }, story { $0.hasMedal = true }, story { $0.isBack = true }, story { $0.hasFreeze = true },
            story { $0.newStreak = 10 }, story { $0.newStreak = 11 }, story { $0.isPerfect = true }, story { $0.isExtra = true },
        ])
        #expect(seen == Set(Story.allCases))
    }

    @Test("the rarest wins")
    func order() {
        var moment = Moment(kind: .squats)
        func now(_ change: (inout Moment) -> Void) -> Story {
            change(&moment)
            return Story(after: moment)
        }
        #expect(now { _ in } == .dash)
        #expect(now { $0.isExtra = true } == .lift)
        #expect(now { $0.newStreak = 4 } == .bolt)
        #expect(now { $0.isPerfect = true } == .perfect)
        #expect(now { $0.newStreak = 5 } == .rocket)
        #expect(now { $0.hasFreeze = true } == .snow)
        #expect(now { $0.hasMedal = true } == .medal)
        #expect(now { $0.isBack = true } == .rekindle)
        #expect(now { $0.isRecord = true } == .bar)
    }

    @Test("never the same twice in a row, and only what was done")
    func turns() {
        for kind in [Moment.Kind.squats, .pushups, .both, .walk] {
            for turn in 0..<20 { #expect(story(kind) { $0.turn = turn } != story(kind) { $0.turn = turn + 1 }) }
        }
        #expect(!(0..<9).contains { turn in story(.squats) { $0.turn = turn } == .pushup })
        // Nobody lifts a weight on a walk, and nobody does squats.
        for extra in [false, true] {
            #expect((0..<9).allSatisfy { turn in [.trot, .chase, .dash].contains(story(.walk) { $0.turn = turn; $0.isExtra = extra }) })
        }
        #expect(!(0..<9).contains { turn in story(.pushups) { $0.turn = turn } == .squat })
    }

    @Test("the mane grows and stays within bounds")
    func mane() {
        #expect(Story.mane(streak: nil) == 1)
        #expect(Story.mane(streak: 0) == 0.9)
        #expect(Story.mane(streak: 10) < Story.mane(streak: 30))
        #expect(Story.mane(streak: 5000) <= 1.25)
    }
}
