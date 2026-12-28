import XCTest

/// 100 steps instead of a set, with a pretend pedometer.
@MainActor
final class WalkTests: XCTestCase {
    let app = XCUIApplication.atNoon()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String, _ more: [String] = []) {
        app.launchArguments = ["-demo", demo] + more
        app.launch()
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func see(_ part: String, within seconds: Double = 5, line: UInt = #line) {
        XCTAssert(text(part).waitForExistence(timeout: seconds), "no \"\(part)\"", line: line)
    }

    /// Swipes until it is above the tabs, or above what stands at the bottom.
    private func bring(_ element: XCUIElement, above bottom: XCUIElement? = nil) {
        let bottom = bottom ?? app.tabBars.firstMatch
        for _ in 0..<9 where !element.exists || element.frame.maxY > bottom.frame.minY { app.swipeUp(velocity: .slow) }
    }

    private func noAlarmIsLeft(line: UInt = #line) {
        app.tabBars.buttons["Settings"].tap()
        see("Alarms set: 71 for breaks, 0 other", line: line)
    }

    func testAWalkFromAlarmToProgress() {
        launch("walkRing")
        see("Up you get")
        see("to walk")
        XCTAssertFalse(text("camera").exists)
        app.buttons["Start walking"].tap()
        see("Take a walk")
        see("of 100 steps")
        XCTAssertFalse(app.buttons["I have walked"].exists)
        see("Walk finished", within: 30)
        see("100 steps logged")
        see("100, Steps today")
        app.buttons["Back to Today"].tap()
        see("1/71")
        see("100, Steps")
        see("100 steps every 20 minutes")
        app.tabBars.buttons["Progress"].tap()
        see("100, Steps")
        see("0, Reps")
        XCTAssertFalse(text(", Squats").exists)
        noAlarmIsLeft()
    }

    /// The phone was locked: the break was lost by the clock, but the steps were there in time.
    func testStepsWithThePhoneLockedAreFoundOnOpening() {
        launch("walkAway")
        see("Walk finished", within: 10)
        see("100 steps logged")
        app.buttons["Back to Today"].tap()
        noAlarmIsLeft()
        // Ten minutes late: the rest of the day has moved.
        XCTAssertFalse(text(", 0 moved").exists)
    }

    /// No answer is not no steps: the break is not called missed.
    func testAWalkWaitsWhenThePhoneDoesNotAnswer() {
        launch("walkUnknown")
        see("Up you get")
        XCTAssertFalse(text("Up next").waitForExistence(timeout: 4))
        app.buttons["Start walking"].tap()
        see("Walk finished", within: 10)
        app.buttons["Back to Today"].tap()
        noAlarmIsLeft()
    }

    func testAWalkGoesOnAfterLeavingTheApp() {
        launch("walk")
        see("Take a walk")
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()
        see("Walk finished", within: 30)
    }

    func testAPhoneThatDoesNotCountTrapsNobody() throws {
        launch("walkStill")
        see("of 100 steps")
        XCTAssert(app.buttons["I have walked"].waitForExistence(timeout: 40))
        try app.audit("I have walked")
        app.buttons["I have walked"].tap()
        see("Walk finished")
        see("The phone counted 12 steps")
        see("12, Steps today")
        app.buttons["Back to Today"].tap()
        see("1/7")
        noAlarmIsLeft()
    }

    func testRefusedStepCountingIsSaid() throws {
        launch("walkDenied")
        see("you have to say yourself when you have walked")
        XCTAssert(app.buttons["Open Settings"].exists)
        try app.audit("steps refused")
        XCTAssert(app.buttons["I have walked"].waitForExistence(timeout: 40))
        app.buttons["I have walked"].tap()
        see("The phone counted 0 steps")
    }

    func testTheRefusalIsInViewAtTheLargestText() {
        launch("walkDenied", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        see("Motion & Fitness")
        XCTAssertLessThan(text("Motion & Fitness").frame.minY, text("of 100 steps").frame.minY)
        XCTAssertLessThan(text("Motion & Fitness").frame.minY, app.frame.height / 2)
    }

    func testPassAndSkipDuringAWalk() {
        launch("walk")
        app.buttons["Meeting pass (2 left)"].tap()
        see("Meeting pass used")
        app.buttons["Back to Today"].tap()
        noAlarmIsLeft()
        launch("walk")
        app.buttons["Stop and skip"].tap()
        app.alerts.buttons["Stop and skip"].tap()
        see("0/71")
        noAlarmIsLeft()
    }

    func testSetupForWalkingAsksForMotionAndNotForTheCamera() throws {
        launch("setup")
        app.buttons["Walk"].tap()
        see("The phone counts your steps")
        see("with 100 steps")
        app.buttons["Continue"].tap()
        see("Two permissions")
        see("Motion & Fitness")
        XCTAssertFalse(text("Camera").exists)
        try app.audit("motion permission")
        app.buttons["Allow"].firstMatch.tap()
        XCTAssertFalse(app.buttons["Set my alarms"].isEnabled)
        app.buttons["Allow"].firstMatch.tap()
        app.buttons["Set my alarms"].tap()
        app.buttons["Continue"].tap()  // the calendar
        app.buttons["Later"].tap()
        see("100 steps every 45 minutes")
    }

    /// Asked when walking is chosen, not when the first alarm rings.
    func testChangingToWalkingAsksAtOnce() {
        launch("today")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Change schedule"].tap()
        app.buttons["Walk"].tap()
        app.buttons["Save"].tap()
        see("100 steps")
        see("Motion & Fitness")
        XCTAssertFalse(app.buttons["Allow"].exists)
        app.tabBars.buttons["Today"].tap()
        app.buttons["Begin early"].tap()
        app.buttons["Start walking"].tap()
        see("Walk finished", within: 30)
        app.buttons["Back to Today"].tap()
        see("1/71")
    }

    /// 140 steps before an alarm for squats.
    func testAWalkBeforeTheAlarmIsTheBreak() throws {
        launch("walkedBefore")
        see("Up you get")
        see("You have just walked")
        see("140 steps in the last ten minutes")
        XCTAssert(app.buttons["Start the set"].exists)
        try app.audit("walked before")
        app.buttons["Count it as my break"].tap()
        see("Walk finished")
        see("You had just walked, so the break counts. 100 steps logged")
        see("100, Steps today")
        app.waitForTheMedal()
        try app.audit("walked before, done")
        app.buttons["Back to Today"].tap()
        see("1/71")
        noAlarmIsLeft()
        launch("resume", ["-tab", "progress"])
        see("100, Steps")
        try app.audit("walked before, progress")
        launch("resume", ["-tab", "awards", "-open", "breaks_1"])
        XCTAssert(app.buttons["Got it"].waitForExistence(timeout: 20))
        launch("resume")
        see("1/71")
        see("100, Steps")
    }

    /// The set stays possible, and after it was begun nothing is offered.
    func testTheSetCanBeDoneAllTheSame() {
        launch("walkedBefore")
        see("You have just walked")
        app.buttons["Start the set"].tap()
        see("Set finished", within: 40)
        see("10 squats logged")
    }

    func testTooFewStepsOfferNothing() {
        launch("walkedLittle")
        see("Up you get")
        XCTAssertFalse(text("You have just walked").waitForExistence(timeout: 5))
    }

    /// Off at first: nobody is asked for steps who does not want them.
    func testCountingWalksBeforeIsASwitch() {
        launch("ring")
        see("Up you get")
        XCTAssertFalse(text("You have just walked").waitForExistence(timeout: 3))
        launch("today", ["-tab", "settings"])
        let toggle = app.switches["Count a walk just taken"]
        bring(toggle)
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(XCTWaiter().wait(for: [expectation(for: NSPredicate(format: "value == '1'"), evaluatedWith: toggle)], timeout: 5), .completed)
        launch("today", ["-tab", "settings", "-refuse", "YES"])
        bring(toggle)
        toggle.switches.firstMatch.tap()
        see("Step counting is off for this app")
        XCTAssertFalse(toggle.isEnabled)
    }

    func testTheOfferCanBeReachedAtTheLargestText() {
        launch("walkedBefore", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        see("You have just walked")
        bring(app.buttons["Count it as my break"], above: app.buttons["Start the set"])
        app.buttons["Count it as my break"].tap()
        see("Walk finished")
    }

    func testWalkScreensPassTheAudit() throws {
        continueAfterFailure = true
        for (demo, seen) in [("walkRing", "Up you get"), ("walk", "Take a walk"), ("walkAway", "Walk finished")] {
            launch(demo)
            see(seen, within: 10)
            // The first walk brings a medal. Its name fades in, and halfway there it is pale.
            if demo == "walkAway" { app.waitForTheMedal() }
            try app.audit(demo)
        }
        for tab in ["today", "progress"] {
            launch("walked", ["-tab", tab])
            try app.audit("walked \(tab)")
        }
    }
}
