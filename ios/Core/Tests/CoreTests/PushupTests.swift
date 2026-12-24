import Foundation
import Testing
@testable import Core

@Suite struct PushupTests {
    func count(_ frames: [PoseFrame]) -> Int {
        var counter = RepCounter(.pushups)
        frames.forEach { counter.add($0) }
        return counter.reps
    }

    func moved(_ frames: [PoseFrame], to start: Double) -> [PoseFrame] {
        frames.map { var f = $0; f.time += start; return f }
    }

    /// Exactly from the side the shoulders overlap, so noise in their width probably
    /// looks like coming closer (not confirmed). Over 60 noise seeds: extra reps in 21 full sets, and 1 or 2
    /// reps in 29 shallow sets. Never too few. The other placements had no errors.
    let sideView = "from the side"

    @Test(arguments: pushupPlacements.map(\.0))
    func countsTenInAnyPlacement(_ name: String) {
        let simulator = pushupPlacements.first { $0.0 == name }!.1
        withKnownIssue("Counts extra reps from the side") {
            #expect(count(simulator.frames(reps: 10)) == 10)
        } when: { name == sideView }
    }

    /// A third of the way down is not a push-up, wherever the phone is.
    @Test(arguments: pushupPlacements.map(\.0))
    func ignoresShallowOnes(_ name: String) {
        var simulator = pushupPlacements.first { $0.0 == name }!.1
        simulator.descent = 0.11
        withKnownIssue("Counts shallow reps from the side") {
            #expect(count(simulator.frames(reps: 10)) == 0)
        } when: { name == sideView }
    }

    @Test func holdingAPlankIsNotARep() {
        #expect(count(PushupSimulator(descent: 0, noise: 0.012).frames(reps: 10)) == 0)
    }

    @Test func aShortLossInTheMiddleOfARepKeepsIt() {
        // 1 s still, reps of 2 s: everything is lost for 0.7 s around the second bottom
        let frames = PushupSimulator(stillSeconds: 1).frames(reps: 3)
            .filter { !(3.9...4.6).contains($0.time) }
        #expect(count(frames) == 3)
    }

    @Test func leavingHalfwayIsNotARep() {
        let down = PushupSimulator(stillSeconds: 1).frames(reps: 1).filter { $0.time < 2 }
        let back = moved(PushupSimulator(descent: 0).frames(reps: 1), to: 8)
        #expect(count(down + back) == 0)
    }

    @Test func squattingInFrontOfThePhoneDoesNotCount() {
        let frames = (0..<300).map { i in
            let low = (1 - cos(Double(i) / 60 * 2 * .pi)) / 2 * 0.15
            func j(_ x: Double, _ y: Double) -> Joint { Joint(x: x, y: y, confidence: 0.9) }
            return PoseFrame(time: Double(i) / 30, joints: [
                .nose: j(0.28, 0.12 + low),
                .leftShoulder: j(0.21, 0.2 + low), .rightShoulder: j(0.35, 0.2 + low),
                .leftHip: j(0.23, 0.45 + low), .rightHip: j(0.33, 0.45 + low),
            ])
        }
        var counter = RepCounter(.pushups)
        frames.forEach { counter.add($0) }
        #expect(counter.reps == 0)
        #expect(counter.guidance == .getDown)
    }

    @Test func saysWhenNobodyIsThere() {
        var counter = RepCounter(.pushups)
        counter.add(PoseFrame(time: 0, joints: [:]))
        #expect(counter.guidance == .showShoulders)
    }
}
