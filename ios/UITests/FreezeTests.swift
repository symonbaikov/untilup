import XCTest

/// Bolts and streak freezes.
@MainActor
final class FreezeTests: XCTestCase {
    let app = XCUIApplication.atNoon()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String, _ more: String...) {
        app.launchArguments = ["-demo", demo] + more
        app.launch()
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func see(_ part: String, within seconds: Double = 8, line: UInt = #line) {
        XCTAssert(text(part).waitForExistence(timeout: seconds), "no \"\(part)\"", line: line)
    }

    private func reach(_ element: XCUIElement, line: UInt = #line) {
        for _ in 0..<9 where !element.exists || element.frame.maxY > app.tabBars.firstMatch.frame.minY {
            app.swipeUp(velocity: .slow)
        }
        XCTAssert(element.isHittable, "cannot reach \(element)", line: line)
    }

    /// Yesterday was missed after 23 good days.
    func testTheIceIsShownOnceAndNeedsNoAnswer() {
        launch("iced")
        see("A freeze kept your streak", within: 20)
        see("Freezes left: 1.")
        // The rest of the page can be used at once.
        XCTAssert(app.buttons["Begin early"].isHittable)
        // The week begins on Monday, and then yesterday is not in it.
        let isMonday = Calendar.current.component(.weekday, from: .now) == 2
        XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH ', frozen'")).firstMatch.exists, !isMonday)
        app.buttons["Close"].tap()
        XCTAssert(text("A freeze kept your streak").waitForNonExistence(timeout: 5))
        see("23, Day streak")
        launch("resume")
        see("23, Day streak")
        XCTAssertFalse(text("A freeze kept your streak").waitForExistence(timeout: 2))
    }

    /// It stays while the app is open, also after a look at another tab, and is gone the next time.
    func testTheIceStaysUntilTheAppIsOpenedAgain() {
        launch("iced")
        see("A freeze kept your streak", within: 20)
        app.tabBars.buttons["Settings"].tap()
        app.tabBars.buttons["Today"].tap()
        see("A freeze kept your streak")
        XCUIDevice.shared.press(.home)
        XCTAssert(app.wait(for: .runningBackground, timeout: 10))
        app.activate()
        XCTAssert(text("A freeze kept your streak").waitForNonExistence(timeout: 8))
        see("23, Day streak")
    }

    func testProgressShowsTheFrozenDayAndTheStock() {
        launch("iced", "-tab", "progress")
        let day = app.buttons["day -1"]
        // On the first of a month yesterday is on the page before.
        if !day.waitForExistence(timeout: 20) { app.buttons["Month before"].tap() }
        reach(day)
        XCTAssert(day.label.hasSuffix(", Frozen"), day.label)
        day.tap()
        reach(text("A freeze kept your streak"))
        reach(text("Freezes in stock"))
        XCTAssert(text("Freezes in stock").label.contains("1 of 2"), text("Freezes in stock").label)
        XCTAssert(text("Freezes in stock").label.contains("0 of 10"), text("Freezes in stock").label)
        let how = app.buttons["How this is counted"]
        reach(how)
        how.tap()
        see("Ten bolts make a freeze")
    }

    func testTheBreakThatFillsTheDayGivesItsBolts() {
        launch("bolt")
        see("Bolts for the next freeze: 6 of 10", within: 45)
        launch("bolt", "-days", "4")
        see("Ten bolts made a freeze. In stock: 2", within: 45)
        app.buttons["Back to Today"].tap()
        see("5, Day streak")
    }
}
