import XCTest

/// What goes wrong around the flows.
@MainActor
final class EdgeCaseTests: XCTestCase {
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

    /// Nothing is left that could ring for a break that is over.
    private func onlySlotAlarms(_ count: Int, line: UInt = #line) {
        app.tabBars.buttons["Settings"].tap()
        let wanted = "Alarms set: \(count) for breaks, 0 other"
        if !text(wanted).waitForExistence(timeout: 5) {
            XCTFail("\(text("Alarms set").label), not \(count) and 0", line: line)
        }
    }

    // MARK: First run

    /// The real alarm service and database. The simulator refuses alarms without asking.
    func testAFreshInstallWithoutDemoMode() {
        app.resetAuthorizationStatus(for: .camera)
        app.launchArguments = []
        app.launch()
        see("An alarm for your breaks")
        app.buttons["Get started"].tap()
        see("When do you work?")
        app.buttons["Continue"].tap()
        see("Two permissions")
        app.buttons["Allow"].firstMatch.tap()
        see("Alarms are off, so no break can ring", within: 10)
        XCTAssertFalse(app.buttons["Set my alarms"].isEnabled)
        XCTAssertFalse(app.alerts.firstMatch.exists)
        // The phone's own question about the camera would lie over the next test.
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["kTCCServiceCamera-allow-button"].firstMatch
        if allow.waitForExistence(timeout: 5) { allow.tap() }
    }

    /// A new phone, filled from the backup of the old one.
    func testARestoredPhoneKeepsItsHistoryAndAsksForAlarms() {
        // How long the streak is depends on the weekday: the old phone says it.
        launch("journal")
        see("Day streak")
        let streak = text(", Day streak").label
        XCTAssertNotEqual(streak, "0, Day streak")
        launch("restored")
        see("No break can ring until you allow alarms on this phone.")
        see(streak)
        app.buttons["Allow"].tap()
        XCTAssert(text("No alarm is set").waitForNonExistence(timeout: 5))
        XCTAssertFalse(text("Some alarms").exists)
        see(streak)
        onlySlotAlarms(8)
    }

    /// The same, allowed in Settings.
    func testAlarmsAllowedInSettingsAreSetAtOnce() {
        launch("restored", ["-tab", "settings"])
        let allow = app.buttons["Allow"].firstMatch
        for _ in 0..<6 where !allow.exists || allow.frame.maxY > app.tabBars.firstMatch.frame.minY { app.swipeUp(velocity: .slow) }
        allow.tap()
        XCTAssert(allow.waitForNonExistence(timeout: 5))
        app.tabBars.buttons["Today"].tap()
        see("Some alarms were missing")
        onlySlotAlarms(8)
    }

    func testAnAlarmRefusedWhileSavingIsSaidAndCanBeRepaired() {
        launch("refused")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Change schedule"].tap()
        app.buttons["45 min"].tap()
        app.buttons["Save"].tap()
        XCTAssert(app.alerts["That did not work"].waitForExistence(timeout: 5))
        app.alerts.buttons["OK"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.tabBars.buttons["Today"].tap()
        see("Some alarms are not set")
        app.buttons["Set them again"].tap()
        XCTAssert(text("Some alarms are not set").waitForNonExistence(timeout: 5))
        onlySlotAlarms(32)
    }

    func testAStartThatFailedOnceCanBeTriedAgain() {
        launch("broken")
        see("Cannot start")
        sleep(3)
        app.buttons["Try again"].tap()
        see("Up next")
    }

    func testTheDayCannotEndBeforeItStarts() {
        launch("setup", ["-AppleLocale", "en_GB"])
        see("When do you work?")
        app.datePickers.element(boundBy: 1).buttons.firstMatch.tap()
        let hour = app.pickerWheels.element(boundBy: 0)
        XCTAssert(hour.waitForExistence(timeout: 5))
        hour.adjust(toPickerWheelValue: "08")
        // A tap beside the wheels closes them.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        see("The end has to be after the start.")
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
    }

    // MARK: A break

    func testNothingIsLeftToRingAfterASet() {
        launch("mission")
        see("Set finished", within: 45)
        app.buttons["Back to Today"].tap()
        onlySlotAlarms(71)
    }

    func testNothingIsLeftToRingAfterAPassOrASkip() {
        launch("ring")
        app.buttons["Can't right now (2 left)"].tap()
        app.buttons["Back to Today"].tap()
        onlySlotAlarms(71)
        launch("ring")
        app.buttons["Stop and skip"].tap()
        app.alerts.buttons["Stop and skip"].tap()
        onlySlotAlarms(71)
    }

    /// It rang nine minutes ago: no countdown to the next one, the break itself.
    func testABreakNobodyAnsweredIsOnScreenAndWaits() {
        launch("waiting")
        see("Up you get")
        see("Waiting since")
        XCTAssertFalse(text("Up next").exists)
        // Still there after another look.
        XCUIDevice.shared.press(.home)
        app.activate()
        see("Waiting since")
        app.buttons["Start the set"].tap()
        see("Set finished", within: 45)
        app.buttons["Back to Today"].tap()
        // A full interval, and not eleven minutes.
        see("Up next")
        XCTAssert(text("19:").waitForExistence(timeout: 3) || text("20:").exists, "the next one is not a full interval away")
    }

    func testABreakCanBePostponed() throws {
        launch("ring")
        app.buttons["Postpone…"].tap()
        see("this break waits")
        app.buttons["30 minutes"].tap()
        see("Quiet until")
        see("Then your break comes")
        XCTAssertFalse(text("What about your last break?").exists)
    }

    /// Work is over in ten minutes: the app says so, and does what it is told.
    func testALastBreakIsNotPostponedPastTheEndOfWorkWithoutAWord() throws {
        for answer in ["Back", "Do it at", "Skip it and end the day"] {
            launch("lastOne")
            app.buttons["Postpone…"].tap()
            app.buttons["60 minutes"].tap()
            see("is later than the end of your work day")
            app.alerts.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", answer)).firstMatch.tap()
            switch answer {
            case "Back": see("Up you get")
            case "Do it at":
                see("Quiet until")
                see("Then your break comes")
            default: see("That's it for today")
            }
        }
    }

    func testAfterWorkTheLastBreakIsAskedAbout() throws {
        launch("waitingLate")
        see("Your work day is over")
        XCTAssertFalse(app.buttons["Postpone…"].exists)
        XCTAssertFalse(text("Alarm returns").exists)
        try app.audit("after work")
        app.buttons["End the day"].tap()
        see("That's it for today")
        launch("waitingLate")
        app.buttons["Do the last one"].tap()
        see("Set finished", within: 45)
        see("That was the last break today")
    }

    func testACameraThatStopsIsSaidAndGoesOn() {
        launch("frozen")
        see("2 of 10", within: 15)
        see("The camera", within: 12)
        XCTAssert(app.buttons["Stop and skip"].exists)
        see("Set finished", within: 45)
        XCTAssertFalse(text("The camera").exists)
    }

    func testACameraThatDoesNotStartCanBeTriedAgain() {
        launch("noCamera")
        app.buttons["Start the set"].tap()
        see("The camera did not start")
        XCTAssert(app.buttons["Can't right now (2 left)"].exists)
        app.buttons["Try again"].tap()
        see("2 of 10", within: 15)
    }

    /// Very large text scrolls. What is wrong and the way out of it come before the counts.
    func testCameraTroubleIsInViewAtTheLargestText() {
        launch("noCamera", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.buttons["Start the set"].tap()
        see("The camera did not start")
        // On the smallest phone the message alone is taller than the space, so it starts there.
        XCTAssertLessThan(text("The camera did not start").frame.minY, text("Squats").frame.minY)
        XCTAssertLessThan(text("The camera did not start").frame.minY, app.frame.height / 4)
        app.buttons["Try again"].tap()
        see("2 of 10", within: 15)
    }

    func testLeavingTheAppDuringASet() {
        launch("mission")
        see("2 of 10", within: 15)
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.activate()
        see("Set finished", within: 45)
        see("10 squats logged")
    }

    func testDoubleTaps() {
        launch("ring")
        app.buttons["Start the set"].doubleTap()
        see("2 of 10", within: 15)
        app.buttons["Can't right now (2 left)"].doubleTap()
        see("Passes left today: 1")
        app.buttons["Back to Today"].doubleTap()
        see("0/71")
        app.buttons["Begin early"].doubleTap()
        XCTAssert(app.buttons["Not now"].waitForExistence(timeout: 5))
        app.buttons["Not now"].doubleTap()
        // The tab bar appears under the button: on a slow machine the second touch opens another tab.
        app.tabBars.buttons["Today"].tap()
        see("Up next")
        XCTAssertFalse(app.alerts.firstMatch.exists)
        onlySlotAlarms(71)
    }

    func testOneRepIsOneSquat() {
        launch("almost")
        see("1 squat to do")
        XCTAssertFalse(text("1 squats").exists)
    }

    // MARK: Schedule

    func testOneBreakADay() {
        launch("noneLeft")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Change schedule"].tap()
        see("1 break a day")
    }

    func testAFinishedDayKeepsItsStreakWhenTheHoursGrow() {
        app.launchArguments = ["-demo", "finished", "-AppleLocale", "en_GB"]
        app.launch()
        see("1/1")
        see("1, Day streak")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Change schedule"].tap()
        see("Today is done and counts")
        app.datePickers.element(boundBy: 1).buttons.firstMatch.tap()
        let hour = app.pickerWheels.element(boundBy: 0)
        XCTAssert(hour.waitForExistence(timeout: 5))
        hour.adjust(toPickerWheelValue: "23")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        see("70 breaks a day")
        app.buttons["Save"].tap()
        see("every 20 min")
        app.tabBars.buttons["Today"].tap()
        see("Your new schedule starts tomorrow")
        see("1/1")
        see("1, Day streak")
        XCTAssert(app.buttons["Do an extra set"].exists)
    }

    func testTurningTimeOffOnAndOffQuickly() {
        launch("today")
        app.tabBars.buttons["Settings"].tap()
        let timeOff = app.switches.firstMatch.switches.firstMatch
        for _ in 0..<5 { timeOff.tap() }
        see("Alarms set: 0 for breaks, 0 other", within: 10)
        timeOff.tap()
        see("Alarms set: 71 for breaks, 0 other", within: 10)
    }
}
