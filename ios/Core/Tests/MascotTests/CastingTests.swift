import Foundation
import Testing

@testable import Mascot

struct CastingTests {
    private func story(_ kind: Moment.Kind = .squats, _ change: (inout Moment) -> Void = { _ in }) -> Story {
        var moment = Moment(kind: kind)
        change(&moment)
        return Story(after: moment)
    }

    @Test("all of them can be seen, the two of Today and the one of the setup aside")
    func all() {
        var seen: Set<Story> = [.sleep, .thaw, .meeting]
        for kind in [Moment.Kind.squats, .pushups, .both, .walk] { seen.formUnion(ordinary(Array(repeating: kind, count: 90))) }
        seen.formUnion([
            story { $0.isRecord = true }, story { $0.prize = .other }, story { $0.prize = .reps }, story { $0.prize = .climb }, story { $0.prize = .walk }, story { $0.prize = .weeks }, story { $0.prize = .lift(.car) }, story { $0.prize = .quick }, story { $0.prize = .overcoming }, story { $0.prize = .lift(.elephant) }, story { $0.prize = .lift(.longneck) }, story { $0.prize = .lift(.whale) }, story { $0.isBack = true }, story { $0.hasFreeze = true },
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
        #expect(Story.everyday(.squats).contains(now { _ in }))
        #expect(now { $0.isExtra = true } == .lift)
        #expect(now { $0.newStreak = 4 } == .bolt)
        #expect(now { $0.isPerfect = true } == .perfect)
        #expect(now { $0.newStreak = 5 } == .rocket)
        #expect(now { $0.hasFreeze = true } == .snow)
        #expect(now { $0.isBack = true } == .rekindle)
        #expect(now { $0.isRecord = true } == .record)
        #expect(now { $0.prize = .other } == .meteor)
        #expect(now { $0.prize = .reps } == .rock)
        #expect(now { $0.prize = .climb } == .peak)
        #expect(now { $0.prize = .walk } == .road)
        #expect(now { $0.prize = .weeks } == .town)
        #expect(now { $0.prize = .quick } == .thunder)
        #expect(now { $0.prize = .lift(.car) } == .car)
        #expect(now { $0.prize = .lift(.whale) } == .whale)
    }

    /// What ordinary breaks show one after the other.
    private func ordinary(_ kinds: [Moment.Kind], first: [Story: Date] = [:]) -> [Story] {
        var lastSeen = first
        return kinds.enumerated().map { i, kind in
            let one = story(kind) { $0.lastSeen = lastSeen }
            lastSeen[one] = Date(timeIntervalSince1970: Double(i))
            return one
        }
    }

    @Test("none comes again before all the others were seen")
    func turns() {
        for kind in [Moment.Kind.squats, .pushups, .both, .walk] {
            let count = Story.everyday(kind).count, seen = ordinary(Array(repeating: kind, count: 2 * count))
            #expect(count >= 45)
            #expect(Set(seen.prefix(count)).count == count)
            #expect(Array(seen.prefix(count)) == Array(seen.suffix(count)))
        }
        // Also when the breaks take turns.
        let mixed = ordinary((0..<75).map { [.squats, .pushups, .walk][$0 % 3] })
        #expect(Set(mixed).count >= 70)
    }

    @Test("a new one comes before the old ones")
    func new() {
        let old = Dictionary(uniqueKeysWithValues: Story.allCases.filter { $0 != .kite }.map { ($0, Date(timeIntervalSince1970: 5)) })
        #expect(ordinary([.walk], first: old) == [.kite])
    }

    @Test("only what goes with the exercise")
    func own() {
        let legs = Set(Story.legs), arms = Set(Story.arms), way = Set(Story.way)
        // Each story has one place, and none is forgotten.
        let all = Story.legs + Story.arms + Story.way + Story.any
        #expect(Set(all).count == all.count)
        #expect(Set(all).union([.lift, .rekindle, .bolt, .perfect, .snow, .rocket, .meteor, .rock, .peak, .road, .record, .town, .car, .elephant, .longneck, .whale, .thunder, .globe, .sleep, .thaw, .meeting]) == Set(Story.allCases))
        #expect(all.count == 91)
        for (kind, not) in [(Moment.Kind.squats, arms.union(way)), (.pushups, legs.union(way)), (.both, way), (.walk, legs.union(arms))] {
            #expect(not.isDisjoint(with: ordinary(Array(repeating: kind, count: 100))))
        }
        // Nobody lifts a weight on a walk.
        #expect(story(.walk) { $0.isExtra = true } != .lift)
    }

    @Test("the mane grows and stays within bounds")
    func mane() {
        #expect(Story.mane(streak: nil) == 1)
        #expect(Story.mane(streak: 0) == 0.9)
        #expect(Story.mane(streak: 10) < Story.mane(streak: 30))
        #expect(Story.mane(streak: 5000) <= 1.25)
    }
}
