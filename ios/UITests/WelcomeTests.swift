import XCTest

/// The first minutes with the app.
@MainActor
final class WelcomeTests: XCTestCase {
    let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String) {
        app.launchArguments = ["-demo", demo]
        app.launch()
    }

    private func see(_ part: String, within seconds: Double = 5, line: UInt = #line) {
        let found = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
        XCTAssert(found.waitForExistence(timeout: seconds), "no \"\(part)\"", line: line)
    }

    func testFromTheWelcomeToTheFirstBreak() {
        launch("welcome")
        see("An alarm for your breaks")
        see("nothing leaves this phone")
        app.buttons["Get started"].tap()
        see("When do you work?")
        // Every day, or on a weekend it would be a day off.
        for day in ["Sat", "Sun"] { app.buttons[day].tap() }
        app.buttons["Continue"].tap()
        app.buttons["Allow"].firstMatch.tap()
        app.buttons["Allow"].firstMatch.tap()
        app.buttons["Set my alarms"].tap()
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

    func testStoppingTheTrialCostsNothingAndIsNotOfferedAgain() {
        launch("practice")
        app.buttons["Try a break"].tap()
        app.buttons["Not now"].tap()
        see("Up next")
        see("0/71")
        XCTAssertFalse(app.buttons["Try a break"].exists)
    }
}
