import XCTest

/// The boar. He is hidden from VoiceOver, so the title of the last screen carries the name of his story.
@MainActor
final class BoarTests: XCTestCase {
    let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String, _ more: String...) {
        app.launchArguments = ["-demo", demo] + more
        app.launch()
    }

    private func seesStory(_ id: String, line: UInt = #line) {
        let title = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'done'")).firstMatch
        XCTAssert(title.waitForExistence(timeout: 45), "no end", line: line)
        XCTAssertEqual(title.identifier, id, line: line)
        // He is in nobody's way.
        XCTAssert(app.buttons["Back to Today"].isHittable, line: line)
    }

    func testAFreezeBringsTheSnow() {
        launch("bolt", "-days", "4")
        seesStory("done-snow")
    }

    func testAFullDayIsCelebratedAlsoWithoutStreaks() {
        launch("bolt")
        seesStory("done-perfect")
        launch("bolt", "-days", "4", "-hidden", "YES")
        seesStory("done-perfect")
    }

    func testAMedalIsDugOut() {
        launch("walkAway")
        seesStory("done-medal")
    }

    func testNoBoarAfterAMeetingPass() {
        launch("passed")
        seesStory("done")
    }

    func testSwitchedOffThereIsACheck() {
        launch("rest", "-tab", "settings")
        let toggle = app.switches["Show the boar"]
        for _ in 0..<9 where !toggle.exists || toggle.frame.maxY > app.tabBars.firstMatch.frame.minY { app.swipeUp(velocity: .slow) }
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "0")
        app.tabBars.buttons["Today"].tap()
        app.buttons["Do an extra set"].tap()
        app.buttons["Start the set"].tap()
        seesStory("done")
    }
}
