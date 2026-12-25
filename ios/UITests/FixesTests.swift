import XCTest

/// Holds, the calendar, counting by hand, darkness, the test alarm.
@MainActor
final class FixesTests: XCTestCase {
    let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String) {
        app.launchArguments = ["-demo", demo]
        app.launch()
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func see(_ part: String, within seconds: Double = 5, line: UInt = #line) {
        XCTAssert(text(part).waitForExistence(timeout: seconds), "no \"\(part)\"", line: line)
    }

    private func alarms(_ slots: Int, other: Int, line: UInt = #line) {
        app.tabBars.buttons["Settings"].tap()
        see("Alarms set: \(slots) for breaks, \(other) other", line: line)
    }

    // MARK: Hold

    func testAHoldAndItsEarlyEnd() throws {
        // A break every 20 minutes: one that comes during the test is held, and due at once.
        let left = 1200 - Date.now.timeIntervalSince1970.truncatingRemainder(dividingBy: 1200)
        if left < 45 { Thread.sleep(forTimeInterval: left + 1) }
        launch("today")
        app.buttons["I'm in a meeting"].tap()
        see("Nothing rings until then")
        app.buttons["30 minutes"].tap()
        see("Quiet until")
        see("Then your break comes")
        XCTAssertFalse(app.buttons["Begin early"].exists)
        XCTAssertFalse(app.buttons["I'm in a meeting"].exists)
        XCTAssertFalse(text("Some alarms").exists)
        try app.audit("hold")
        // The weekly ones without today, and the one at the end.
        alarms(71, other: 1)
        app.tabBars.buttons["Today"].tap()
        // Nothing was held yet, so nothing is due.
        app.buttons["It's over"].tap()
        see("Up next")
        see("0/71")
        alarms(71, other: 0)
    }

    func testNoHoldOnADayWithoutBreaks() {
        for demo in ["rest", "noneLeft", "timeOff", "denied"] {
            launch(demo)
            see("Day streak")
            XCTAssertFalse(app.buttons["I'm in a meeting"].exists, demo)
        }
    }

    // MARK: Calendar

    func testAMeetingInTheCalendarHoldsTheBreak() {
        launch("today")
        app.tabBars.buttons["Settings"].tap()
        app.switches["Wait for my meetings"].switches.firstMatch.tap()
        see("A meeting added after that can still be interrupted")
        app.tabBars.buttons["Today"].tap()
        see("Busy in your calendar")
        see("Then your break comes")
        app.buttons["It's over"].tap()
        see("Up next")
        // The meeting is still in the calendar, but the user said it is over.
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.activate()
        see("Up next")
        XCTAssertFalse(text("Busy in your calendar").exists)
        alarms(71, other: 0)
    }

    func testACalendarThatIsRefusedLeavesTheSwitchOff() {
        launch("denied")
        app.tabBars.buttons["Settings"].tap()
        app.switches["Wait for my meetings"].switches.firstMatch.tap()
        see("The calendar is off for this app")
        XCTAssertFalse(app.switches["Wait for my meetings"].firstMatch.isEnabled)
    }

    // MARK: The camera cannot count

    func testCountingByHandWhenTheCameraSeesNoReps() throws {
        launch("uncounted")
        see("3 of 10", within: 15)
        XCTAssertFalse(app.buttons["Count it myself"].exists)
        XCTAssert(app.buttons["Count it myself"].waitForExistence(timeout: 35))
        app.buttons["Count it myself"].tap()
        try app.audit("by hand")
        for done in 4...9 {
            app.buttons["Squat done"].tap()
            see("\(done) of 10")
        }
        app.buttons["Squat done"].tap()
        see("Set finished")
        see("10 squats logged")
        see("You counted 7 yourself")
        app.buttons["Back to Today"].tap()
        see("1/71")
        see("10, Reps")
        app.tabBars.buttons["Progress"].tap()
        XCTAssert(app.staticTexts.matching(NSPredicate(format: "label == '3, Reps'")).firstMatch.exists)
    }

    func testCountingByHandWithoutACamera() {
        launch("noCamera")
        app.buttons["Start the set"].tap()
        app.buttons["Count it myself"].tap()
        app.buttons["Squat done"].tap()
        app.buttons["Squat done"].tap()
        see("2 of 10")
        XCTAssertFalse(app.buttons["Let the camera count"].exists)
    }

    /// The camera stops after a few reps, two are counted by hand, and it comes back.
    func testTheCameraGoesOnFromWhatWasCountedByHand() {
        launch("frozen")
        see("The camera", within: 20)
        app.buttons["Count it myself"].tap()
        app.buttons["Squat done"].tap()
        app.buttons["Squat done"].tap()
        XCTAssert(app.buttons["Let the camera count"].waitForExistence(timeout: 20))
        app.buttons["Let the camera count"].tap()
        see("Set finished", within: 45)
        see("You counted 2 yourself")
    }

    func testDarknessIsSaidAndDoesNotTrapAnyone() {
        launch("dark")
        see("Too dark to count")
        XCTAssertFalse(text("Turn the phone").exists)
        XCTAssert(app.buttons["Count it myself"].waitForExistence(timeout: 35))
        app.buttons["Count it myself"].tap()
        app.buttons["Squat done"].tap()
        see("1 of 10")
        app.buttons["Let the camera count"].tap()
        see("Too dark to count")
        see("1 of 10")
    }

    // MARK: Proof

    func testATestAlarmCanBeSet() {
        launch("today")
        app.tabBars.buttons["Settings"].tap()
        see("Next alarm")
        see("None yet")
        app.buttons["Ring in one minute"].tap()
        see("A test alarm rings at")
        XCTAssertFalse(app.buttons["Ring in one minute"].exists)
        see("Alarms set: 71 for breaks, 1 other")
    }
}
