import Foundation
import Testing
@testable import Core

@Suite struct BreakPlanTests {
    func schedule(_ mission: Mission, turns: Set<Move> = Set(Move.allCases)) -> Schedule {
        Schedule(
            workDays: .everyDay, startMinute: 540, endMinute: 1020, interval: 30, mission: mission, squatReps: 20,
            pushupReps: 5, turns: turns)
    }

    @Test func everyMissionAsksForRepsOrSteps() {
        for mission in Mission.allCases {
            let plans = schedule(mission).plans
            #expect(plans.count == (mission == .turns ? 3 : 1))
            for plan in plans { #expect((plan.squats + plan.pushups > 0) != (plan.steps > 0)) }
        }
        #expect(schedule(.squats).plans == [BreakPlan(squats: 20)])
        #expect(schedule(.pushups).plans == [BreakPlan(pushups: 5)])
        #expect(schedule(.both).plans == [BreakPlan(squats: 20, pushups: 5)])
        #expect(schedule(.walk).plans == [.walk])
        #expect(schedule(.turns, turns: [.walk, .squats]).plans == [BreakPlan(squats: 20), .walk])
    }

    @Test func theOneNotHadForLongestComesNext() {
        let s = schedule(.turns)
        func next(_ last: [Move: Double]) -> BreakPlan {
            s.nextPlan { last[$0].map(Date.init(timeIntervalSince1970:)) }
        }
        #expect(next([:]) == BreakPlan(squats: 20))
        #expect(next([.squats: 1]) == BreakPlan(pushups: 5))
        #expect(next([.squats: 1, .pushups: 2]) == .walk)
        #expect(next([.squats: 1, .pushups: 2, .walk: 3]) == BreakPlan(squats: 20))
        #expect(next([.squats: 4, .pushups: 5, .walk: 3]) == .walk)
        // Without turns the past does not matter.
        #expect(schedule(.walk).nextPlan { _ in .now } == .walk)
    }

    @Test func oneAloneCannotTakeTurns() {
        #expect(!schedule(.turns, turns: [.walk]).hasEnoughMoves)
        #expect(schedule(.turns, turns: [.walk, .pushups]).hasEnoughMoves)
        #expect(schedule(.squats, turns: []).hasEnoughMoves)
    }
}

@Suite struct WorkDaysTests {
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Helsinki")!
        return c
    }

    func date(_ s: String) -> Date { try! Date(s, strategy: .iso8601) }

    @Test func bitZeroIsMonday() {
        #expect(WorkDays(mask: 1)!.weekdays == [.monday])
        #expect(WorkDays(mask: 64)!.weekdays == [.sunday])
        #expect(WorkDays(mask: 31)!.weekdays == [.monday, .tuesday, .wednesday, .thursday, .friday])
        #expect(WorkDays(mask: 0) == nil)
        #expect(WorkDays(mask: 128) == nil)
    }

    @Test func calendarNumberingAgrees() {
        // Calendar: Sunday = 1, Monday = 2
        #expect(WorkDays(mask: 1)!.contains(calendarWeekday: 2))
        #expect(!WorkDays(mask: 1)!.contains(calendarWeekday: 1))
        #expect(WorkDays(mask: 64)!.contains(calendarWeekday: 1))
    }

    @Test func lastOccurrence() {
        let weekdays = WorkDays(mask: 31)!
        // Tuesday 2026-12-22, 10:05 in Helsinki (UTC+2)
        let now = date("2026-12-22T08:05:00Z")
        #expect(weekdays.lastOccurrence(ofMinute: 600, before: now, calendar: calendar)
            == date("2026-12-22T08:00:00Z"))
        // 11:00 has not come yet today, so it was yesterday's
        #expect(weekdays.lastOccurrence(ofMinute: 660, before: now, calendar: calendar)
            == date("2026-12-21T09:00:00Z"))
        // On Sunday the last one was Friday's
        #expect(weekdays.lastOccurrence(
            ofMinute: 600, before: date("2026-12-20T12:00:00Z"), calendar: calendar)
            == date("2026-12-18T08:00:00Z"))
    }
}

@Suite struct RepCounterTests {
    /// depth 0 = standing, 1 = hips at ankle height
    func squat(_ depth: Double, at t: Double, confidence: Double = 0.9) -> PoseFrame {
        let hip = 0.5 + 0.4 * depth
        func j(_ x: Double, _ y: Double) -> Joint { Joint(x: x, y: y, confidence: confidence) }
        return PoseFrame(time: t, joints: [
            .leftHip: j(0.25, hip), .rightHip: j(0.35, hip),
            .leftAnkle: j(0.25, 0.9), .rightAnkle: j(0.35, 0.9),
        ])
    }

    /// 1 s still, then `reps` two-second cosine reps at 30 fps
    func depths(reps: Int, peak: Double) -> [Double] {
        Array(repeating: 0, count: 30)
            + (0..<(reps * 60)).map { peak * (1 - cos(Double($0) / 60 * 2 * .pi)) / 2 }
            + Array(repeating: 0, count: 15)
    }

    func run(_ exercise: Exercise, _ frames: [PoseFrame]) -> RepCounter {
        var counter = RepCounter(exercise)
        frames.forEach { counter.add($0) }
        return counter
    }

    func frames(_ depths: [Double], _ make: (Double, Double) -> PoseFrame) -> [PoseFrame] {
        depths.enumerated().map { make($0.element, Double($0.offset) / 30) }
    }

    @Test func countsFullSquats() {
        #expect(run(.squats, frames(depths(reps: 5, peak: 0.5)) { squat($0, at: $1) }).reps == 5)
    }

    @Test func ignoresPartialSquats() {
        #expect(run(.squats, frames(depths(reps: 5, peak: 0.2)) { squat($0, at: $1) }).reps == 0)
    }

    @Test func jitterAtTheThresholdCountsOnce() {
        var d = depths(reps: 0, peak: 0)
        d += (0..<60).map { 0.30 + ($0 % 2 == 0 ? 0.05 : -0.05) }
        d += Array(repeating: 0, count: 20)
        #expect(run(.squats, frames(d) { squat($0, at: $1) }).reps == 1)
    }

    @Test func lowConfidencePauses() {
        let c = run(.squats, frames(depths(reps: 3, peak: 0.5)) { squat($0, at: $1, confidence: 0.1) })
        #expect(c.reps == 0)
        #expect(c.guidance == .showLegs)
    }

    @Test func leavingTheFrameHalfwayIsNotARep() {
        let down = frames(Array(repeating: 0, count: 30) + Array(repeating: 0.5, count: 15)) {
            squat($0, at: $1)
        }
        let back = (0..<30).map { squat(0, at: 5 + Double($0) / 30) }
        #expect(run(.squats, down + back).reps == 0)
    }

    @Test func framesSurviveJSON() throws {
        let frame = squat(0.3, at: 1)
        let copy = try JSONDecoder().decode(PoseFrame.self, from: JSONEncoder().encode(frame))
        #expect(copy[.leftHip] == frame[.leftHip])
    }
}
