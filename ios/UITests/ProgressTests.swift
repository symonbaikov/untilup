import XCTest

/// The Progress tab.
@MainActor
final class ProgressTests: XCTestCase {
    let app = XCUIApplication.atNoon()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String, _ more: String...) {
        app.launchArguments = ["-demo", demo, "-tab", "progress"] + more
        app.launch()
        XCTAssert(app.staticTexts["Progress"].waitForExistence(timeout: 20))
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func see(_ part: String, line: UInt = #line) {
        XCTAssert(text(part).waitForExistence(timeout: 5), "no \"\(part)\"", line: line)
    }

    /// Above the tab bar, where a finger can reach it.
    private func reach(_ element: XCUIElement, line: UInt = #line) {
        for _ in 0..<8 where !element.exists || element.frame.maxY > app.tabBars.firstMatch.frame.minY {
            app.swipeUp(velocity: .slow)
        }
        XCTAssert(element.isHittable, "cannot reach \(element)", line: line)
    }

    private var days: XCUIElementQuery { app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'day '")) }

    func testTodayIsARingInWords() {
        launch("journal")
        XCTAssert(app.descendants(matching: .any)["5 of 8 breaks"].waitForExistence(timeout: 5))
        see("The day counts")
        see("50, Squats")
        see("50, Push-ups")
    }

    func testADayOfTheMonthTellsWhatWasDone() {
        launch("journal")
        let day = days["day 0"]
        reach(day)
        XCTAssert(day.label.hasSuffix(", Counts"), day.label)
        day.tap()
        reach(text("5/8, Breaks"))
        XCTAssert(day.isSelected)
        day.tap()
        XCTAssert(text("5/8, Breaks").waitForNonExistence(timeout: 5))
    }

    /// With the arrows and with a finger. Up and down stay with the page.
    func testTheMonthsBefore() {
        launch("medals")
        let before = app.buttons["Month before"], after = app.buttons["Month after"]
        // The first of a month has no other day to tap yet.
        let today = app.descendants(matching: .any)["day 0"].firstMatch
        reach(today)
        XCTAssertFalse(after.isEnabled)
        before.tap()
        XCTAssert(after.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        XCTAssert(days.firstMatch.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertFalse(today.exists && today.isHittable)
        days.firstMatch.tap()
        XCTAssert(text(", Squats").waitForExistence(timeout: 5))
        days.firstMatch.swipeLeft()
        XCTAssert(after.wait(for: \.isEnabled, toEqual: false, timeout: 5), "a swipe does not turn the month")
        XCTAssert(today.wait(for: \.isHittable, toEqual: true, timeout: 5))
        let place = before.frame.minY
        today.swipeUp()
        XCTAssertLessThan(before.frame.minY, place - 50, "the calendar holds the page")
    }

    func testBarsByWeekAndMonth() {
        launch("journal")
        let month = app.buttons["Month"]
        reach(month)
        see("This week")
        month.tap()
        see("This month")
        XCTAssert(month.isSelected)
        see("Breaks: ")
    }

    func testLastWeekInShort() {
        launch("journal")
        reach(text("Last week"))
        see("Best day")
        see(" floors up")
    }

    func testNothingToLookBackOnYet() {
        launch("today")
        see("Every break you do colours its day.")
        XCTAssertFalse(text("Last week").exists)
        XCTAssertFalse(text("Your 20").exists)
        XCTAssertFalse(app.buttons["Month before"].exists)
        XCTAssertEqual(days.count, 0)
        XCTAssert(app.descendants(matching: .any)["day 0"].label.hasSuffix(", today"))
    }

    func testTheRulesWithoutStreaks() {
        launch("journal", "-hidden", "YES")
        let how = app.buttons["How this is counted"]
        reach(how)
        how.tap()
        see("A full day has every break done or passed.")
        see("at least half of its breaks")
        XCTAssertFalse(app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS[c] 'streak' OR label CONTAINS 'in a row'")).firstMatch.exists)
    }

    func testTheYearPageByPage() throws {
        launch("journal", "-year", "YES")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Your 20'")).firstMatch.tap()
        let next = app.buttons["Continue"]
        XCTAssert(next.waitForExistence(timeout: 5))
        XCTAssert(app.descendants(matching: .any)["Breaks"].exists)
        XCTAssertFalse(text("Best month").exists && text("Best month").isHittable)
        next.tap()
        see("Best month")
        sleep(1)
        try app.audit("year")
        next.tap()
        see("Your squats, stacked up")
        next.tap()
        app.buttons["Got it"].tap()
        XCTAssert(next.waitForNonExistence(timeout: 5))
        XCTAssert(app.tabBars.buttons["Progress"].isHittable)
    }

    func testItIsAccessible() throws {
        continueAfterFailure = true
        launch("journal")
        sleep(1)  // until the numbers stand still
        try app.audit("journal")
        reach(text("Breaks: "))
        sleep(1)
        try app.audit("journal, bars")
        launch("journal", "-bottom", "YES")
        sleep(1)
        try app.audit("journal, below")
    }
}
