import XCTest

/// The alarm begins to ring while the app is open. The system's banner needs a phone.
@MainActor
final class OpenAppTests: XCTestCase {
    let app = XCUIApplication.atNoon()

    override func setUp() async throws { continueAfterFailure = false }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func see(_ part: String, within seconds: Double = 5, line: UInt = #line) {
        XCTAssert(text(part).waitForExistence(timeout: seconds), "no \"\(part)\"", line: line)
    }

    /// Today first, and then the break without a touch, with the alarm still ringing.
    private func ring(_ demo: String = "ring", line: UInt = #line) {
        app.launchArguments = ["-demo", demo, "-later", "YES"]
        app.launch()
        see("Up next", line: line)
        see("Up you get", within: 90, line: line)
        see("10 squats to do", line: line)
        // It would say so if the alarm had been silenced.
        XCTAssertFalse(text("Alarm returns in").waitForExistence(timeout: 3), line: line)
    }

    private func isSilent(line: UInt = #line) {
        app.tabBars.buttons["Settings"].tap()
        for _ in 0..<12 where !text("Alarms set:").isHittable { app.swipeUp() }
        see(", 0 ringing", line: line)
        see("0 other", line: line)
    }

    func testStartingTheSetSilencesIt() {
        ring()
        app.buttons["Start the set"].tap()
        see("Set finished", within: 45)
        app.buttons["Back to Today"].tap()
        isSilent()
    }

    func testSkippingSilencesIt() {
        ring()
        app.buttons["Stop and skip"].tap()
        app.alerts.buttons["Stop and skip"].firstMatch.tap()
        isSilent()
    }

    func testTheMeetingPassSilencesIt() {
        ring()
        app.buttons.matching(NSPredicate(format: "label CONTAINS \"Can't right now\"")).firstMatch.tap()
        app.buttons["Back to Today"].tap()
        isSilent()
    }

    func testStepsJustWalkedSilenceIt() {
        ring("walkedBefore")
        app.buttons["Count it as my break"].tap()
        app.buttons["Back to Today"].tap()
        isSilent()
    }
}
