import XCTest

/// A copy of the history in a file: saved to the phone, and put back.
@MainActor
final class CopyTests: XCTestCase {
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

    private func reach(_ button: String) -> XCUIElement {
        let found = app.buttons[button]
        for _ in 0..<12 where !found.exists || !found.isHittable || found.frame.maxY > app.tabBars.firstMatch.frame.minY {
            app.swipeUp(velocity: .slow)
        }
        return found
    }

    /// In the system's window for files.
    private func pick() {
        // Those of other days may still be there.
        let today = Date.now.formatted(.iso8601.year().month().day())
        let file = app.collectionViews["File View"].cells.matching(NSPredicate(format: "label BEGINSWITH %@", "Untilup \(today)")).firstMatch
        XCTAssert(file.waitForExistence(timeout: 15), "the copy is not among the files")
        file.tap()
        let open = app.buttons["Open"]
        if open.waitForExistence(timeout: 1.5), open.isHittable { open.tap() }
    }

    func testACopyIsSavedAndPutBack() {
        // How long the streak is depends on the weekday: the old history says it.
        launch("journal")
        see("Day streak")
        let streak = text(", Day streak").label
        XCTAssertNotEqual(streak, "0, Day streak")
        app.tabBars.buttons["Settings"].tap()
        reach("Save a copy").tap()
        let save = app.buttons["DOCPicker.actionButton"]
        XCTAssert(save.waitForExistence(timeout: 15))
        save.tap()
        // One of an earlier run.
        let replace = app.buttons["Replace"]
        if replace.waitForExistence(timeout: 2) { replace.tap() }
        see("The copy is saved.", within: 10)

        // A new app: no question, and Today asks for the alarms.
        launch("welcome")
        app.buttons["Restore from a copy"].tap()
        pick()
        see("No break can ring until you allow alarms on this phone.", within: 10)
        see(streak)
        app.buttons["Allow"].tap()
        XCTAssert(text("No alarm is set").waitForNonExistence(timeout: 5))
        XCTAssertFalse(text("Some alarms").exists)
        app.tabBars.buttons["Settings"].tap()
        see("Alarms set: 8 for breaks, 0 other")

        // In place of another history: only after a question.
        launch("streak")
        see("3, Day streak")
        app.tabBars.buttons["Settings"].tap()
        for answer in ["Cancel", "Replace"] {
            reach("Restore from a copy").tap()
            pick()
            let ask = app.alerts["Replace your history?"]
            XCTAssert(ask.waitForExistence(timeout: 10))
            XCTAssert(ask.staticTexts.matching(NSPredicate(format: "label CONTAINS 'on this iPhone'")).firstMatch.exists)
            ask.buttons[answer].tap()
            XCTAssertEqual(text("Your history is back.").waitForExistence(timeout: 5), answer == "Replace")
        }
        see("Alarms set: 8 for breaks, 0 other")
        app.tabBars.buttons["Today"].tap()
        see(streak)
        XCTAssertFalse(text("Some alarms").exists)
    }
}
