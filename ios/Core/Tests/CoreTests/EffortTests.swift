import Foundation
import Testing
@testable import Core

@Suite struct EffortTests {
    /// The times at which it was hard, and what was counted.
    private func watch(_ frames: [PoseFrame], both: Bool = false) -> (hard: [Double], reps: [Int], effort: Effort) {
        var counter = SetCounter(both ? [.squats, .pushups] : [.pushups]), effort = Effort(), hard: [Double] = [], reps: [Int] = []
        for frame in frames {
            counter.add(frame, left: both ? [.squats, .pushups] : [.pushups])
            let now = counter.pushup
            effort.add(
                at: frame.time, reps: counter.reps(.pushups), isDown: now?.isDown ?? false, risingSince: now?.risingSince,
                isSeen: now != nil && counter.guidance == .good)
            if effort.isHard { hard.append(frame.time); reps.append(counter.reps(.pushups)) }
        }
        return (hard, reps, effort)
    }

    /// Each rep with its own way down, way up and rest after it.
    private func set(_ reps: [(down: Double, up: Double, rest: Double)], _ simulator: PushupSimulator = PushupSimulator()) -> [PoseFrame] {
        var lows = [Double](repeating: 0, count: 15)
        for rep in reps {
            lows += (0..<Int(rep.down * 30)).map { (1 - cos(Double($0) / 30 / rep.down * .pi)) / 2 }
            lows += (0..<Int(rep.up * 30)).map { (1 + cos(Double($0) / 30 / rep.up * .pi)) / 2 }
            lows += [Double](repeating: 0, count: Int(rep.rest * 30))
        }
        return simulator.frames(lows: lows + [Double](repeating: 0, count: 15))
    }

    private let usual = (down: 0.8, up: 0.8, rest: 0.3)

    @Test(arguments: pushupPlacements.map(\.0).filter { $0 != "from the side" })
    func anEvenSetIsNotHard(_ name: String) {
        let simulator = pushupPlacements.first { $0.0 == name }!.1
        for pace in [0.6, 1.0, 1.8] {
            let even = [(down: Double, up: Double, rest: Double)](repeating: (0.8 * pace, 0.8 * pace, 0.3), count: 12)
            #expect(watch(set(even, simulator)).hard == [], "\(name) at \(pace)")
        }
    }

    /// A little slower is only a little slower.
    @Test func smallChangesAreNotHard() {
        let reps = [0.8, 0.7, 0.9, 0.8, 1.0, 0.75, 1.0, 0.95, 1.05, 1.0].map { (down: 0.8, up: $0, rest: 0.4) }
        #expect(watch(set(reps)).hard == [])
    }

    @Test(arguments: pushupPlacements.map(\.0).filter { $0 != "from the side" })
    func aSlowWayUpIsNoticedBeforeItIsOver(_ name: String) {
        let simulator = pushupPlacements.first { $0.0 == name }!.1
        let seen = watch(set([(down: Double, up: Double, rest: Double)](repeating: usual, count: 7) + [(0.9, 2.4, 0.5)], simulator))
        #expect(seen.reps.first == 7, "\(name): in the eighth, while it lasts")
        #expect(seen.effort.rises.count == 8)
    }

    @Test func aLongRestIsNoticedWithTheNextRepOnly() {
        var reps = [(down: Double, up: Double, rest: Double)](repeating: usual, count: 7)
        reps[6].rest = 4
        let start = 0.5 + 7 * 1.6 + 6 * 0.3
        #expect(watch(set(reps)).hard == [], "resting is not a reason")
        let hard = watch(set(reps + [usual])).hard
        #expect(hard.first.map { $0 > start + 4 } == true)
    }

    /// The first ones are not judged: there is nothing to compare them with.
    @Test func aSlowBeginningIsNotHard() {
        #expect(watch(set([(1, 2.5, 1), (1, 2.5, 1), (1, 2.5, 1), (1, 2.5, 1), (1, 1, 1)])).hard == [])
    }

    @Test func goingAwayIsNotHard() {
        let reps = set([(down: Double, up: Double, rest: Double)](repeating: usual, count: 5))
        let end = reps.last!.time
        let away = (1...300).map { PoseFrame(time: end + Double($0) / 30, joints: [:]) }
        let back = set([usual, usual]).map { var f = $0; f.time += end + 11; return f }
        #expect(watch(reps + away + back).hard == [])
    }

    @Test func squatsAreNotJudged() {
        var counter = SetCounter([.squats])
        counter.add(PoseFrame(time: 0, joints: [:]), left: [.squats])
        #expect(counter.pushup == nil)
    }

    @Test func onlyTheLastThird() {
        #expect((0...10).filter { Effort.isNearTheEnd(done: $0, of: 10) } == [6, 7, 8, 9])
        #expect((0...5).filter { Effort.isNearTheEnd(done: $0, of: 5) } == [3, 4])
        #expect((0...30).filter { Effort.isNearTheEnd(done: $0, of: 30) } == [25, 26, 27, 28, 29])
        #expect(!Effort.isNearTheEnd(done: 12, of: 10))
    }

    /// Three sets of a person on an iPhone, 2026-12-26: seconds up, and seconds of rest before it. The boar came in time in all three.
    @Test(arguments: [
        ([(0.33, 0), (0.27, 1.0), (0.4, 3.3), (0.93, 3.67), (0.5, 3.67)], [4]),
        ([(0.3, 0), (0.23, 3.2), (0.23, 1.9), (2.0, 0.77), (0.43, 3.0)], [4]),
        ([(0.33, 0), (0.17, 0.37), (0.23, 0.8), (0.23, 1.5), (0.2, 1.1), (0.2, 0.5), (0.17, 0.7), (0.27, 0.53), (0.2, 0.73), (0.47, 3.67)], [10]),
    ] as [([(up: Double, rest: Double)], [Int])])
    func realSets(_ set: [(up: Double, rest: Double)], _ expected: [Int]) {
        var effort = Effort(), time = 0.0, hard: [Int] = []
        func see(_ seconds: Double, _ rep: Int, isDown: Bool, since: Double? = nil) {
            for _ in 0..<Int((seconds * 30).rounded()) {
                effort.add(at: time, reps: rep, isDown: isDown, risingSince: since, isSeen: true)
                if effort.isHard, hard.last != rep + 1 { hard.append(rep + 1) }
                time += 1 / 30
            }
        }
        for (rep, one) in set.enumerated() {
            see(one.rest, rep, isDown: false)
            see(0.5, rep, isDown: true)
            see(one.up, rep, isDown: true, since: time)
        }
        #expect(hard == expected)
    }
}
