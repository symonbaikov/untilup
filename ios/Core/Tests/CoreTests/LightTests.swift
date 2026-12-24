import Testing
@testable import Core

@Suite struct LightTests {
    func isDark(after light: [Double?]) -> Bool {
        var meter = LightMeter()
        for (i, value) in light.enumerated() {
            meter.add(PoseFrame(time: Double(i) / 30, joints: [:], light: value))
        }
        return meter.isDark
    }

    @Test func darknessHasToLast() {
        #expect(!isDark(after: Array(repeating: -4, count: 20)))
        #expect(isDark(after: Array(repeating: -4, count: 30)))
        #expect(!isDark(after: Array(repeating: -4, count: 20) + [0] + Array(repeating: -4, count: 20)))
    }

    @Test func aLampEndsItAndInBetweenNothingFlickers() {
        let dark = Array(repeating: -4.0, count: 30)
        #expect(!isDark(after: dark + Array(repeating: -0.2, count: 30)))
        #expect(isDark(after: dark + Array(repeating: -1.8, count: 60)))
        #expect(!isDark(after: Array(repeating: -1.8, count: 60)))
    }

    /// Recordings from before this have no light in them.
    @Test func unknownIsNotDark() { #expect(!isDark(after: Array(repeating: nil, count: 60))) }
}
