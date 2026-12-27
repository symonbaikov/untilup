import XCTest

/// The first minutes with the app.
@MainActor
final class WelcomeTests: XCTestCase {
    let app = XCUIApplication.atNoon()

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

    func testFromTheWelcomeToTheFirstBreak() {
        launch("welcome")
        see("An alarm for your breaks")
        // The promise, and how to check it, before anything is asked.
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Nothing leaves this phone'")).firstMatch.tap()
        see("An app with a camera has to earn your trust")
        see("App Network Activity")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Get started"].tap()
        see("When do you work?")
        // Every day, or on a weekend it would be a day off.
        for day in ["Sat", "Sun"] { app.buttons[day].tap() }
        app.buttons["Continue"].tap()
        app.buttons["Allow"].firstMatch.tap()
        app.buttons["Allow"].firstMatch.tap()
        app.buttons["Set my alarms"].tap()
        see("Breaks can wait for your meetings")
        // One way on, and the answer is given to the phone.
        XCTAssertEqual(app.buttons.count, 1)
        app.buttons["Continue"].tap()
        see("Your alarms are set")
        app.buttons["Try a break"].tap()
        see("Up you get")
        see("Stand the phone in front of you")
        app.buttons["Start the set"].tap()
        see("Set finished", within: 45)
        see("New medal: 1 break")
        app.buttons["Back to Today"].tap()
        see("10, Reps")
        XCTAssertFalse(app.buttons["Try a break"].exists)
    }

    /// The App Store asks for both inside the app.
    func testSettingsLeadToThePolicyAndToUs() {
        app.launchArguments = ["-demo", "today", "-tab", "settings", "-bottom", "YES"]
        app.launch()
        for name in ["Privacy policy", "Questions and mistakes"] {
            let link = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
            for _ in 0..<6 where !link.exists || !link.isHittable { app.swipeDown(velocity: .slow) }
            XCTAssert(link.isHittable, name)
        }
        see("Version 1.")
    }

    func testStoppingTheTrialCostsNothingAndIsNotOfferedAgain() {
        launch("practice")
        app.buttons["Try a break"].tap()
        app.buttons["Not now"].tap()
        see("Up next")
        see("0/71")
        XCTAssertFalse(app.buttons["Try a break"].exists)
    }

    /// In the middle of a meeting no break can begin, so none is offered.
    func testTheCalendarIsAskedForOnceAndHoldsAtOnce() {
        launch("calendar")
        see("Breaks can wait for your meetings")
        app.buttons["Continue"].tap()
        see("Busy in your calendar")
        XCTAssertFalse(app.buttons["Try a break"].exists)
        app.tabBars.buttons["Settings"].tap()
        XCTAssertEqual(app.switches["Wait for my meetings"].switches.firstMatch.value as? String, "1")
    }

    func testWithoutTheCalendarTheSetupGoesOn() {
        app.launchArguments = ["-demo", "calendar", "-refuse", "YES"]
        app.launch()
        app.buttons["Continue"].tap()
        see("Your alarms are set")
        app.buttons["Later"].tap()
        see("Up next")
        XCTAssertFalse(text("Breaks can wait").exists)
    }

    /// The history says that breaks wait, but this phone was never asked. The alarms come first.
    func testAnotherPhoneIsAskedForTheCalendarAgain() {
        app.launchArguments = ["-demo", "restored", "-waits", "YES"]
        app.launch()
        see("No break can ring until you allow alarms on this phone.")
        app.buttons["Allow"].tap()
        see("Breaks can wait for your meetings")
        app.buttons["Continue"].tap()
        // Not the meeting itself: this history's working day ends at 02:41, it is noon here, and nothing is left to wait.
        app.tabBars.buttons["Settings"].tap()
        XCTAssertEqual(app.switches["Wait for my meetings"].switches.firstMatch.value as? String, "1")
        XCTAssertFalse(text("Breaks can wait").exists)
    }
}
