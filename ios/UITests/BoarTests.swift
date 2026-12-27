import XCTest

/// The boar. He is hidden from VoiceOver, so the title of the last screen carries the name of his story.
@MainActor
final class BoarTests: XCTestCase {
    let app = XCUIApplication.atNoon()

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

    private var help: XCUIElement { app.staticTexts["Almost there. You've got this."] }

    /// Ten push-ups, the last four of them slow.
    func testHeHelpsWithTheLastHardPushups() throws {
        launch("tired")
        XCTAssert(app.staticTexts["6 of 10"].waitForExistence(timeout: 30))
        XCTAssertFalse(help.exists, "too early")
        XCTAssert(help.waitForExistence(timeout: 10), "he did not come")
        // Whoever wants out can go at any moment.
        XCTAssert(app.buttons["Stop and skip"].isHittable)
        XCTAssert(app.staticTexts["Last one. You've got this."].waitForExistence(timeout: 15))
        seesStory("done-meteor")
        XCTAssert(app.staticTexts["10 push-ups logged"].exists)
        XCTAssert(app.staticTexts["New medal: pushed through"].waitForExistence(timeout: 10))
    }

    func testHeStaysAwayFromAnEasySetAndWhenHidden() {
        for more in [["-demo", "pushupsFirst"], ["-demo", "tired", "-noboar", "YES"]] {
            app.launchArguments = more
            app.launch()
            let start = app.buttons["Start the set"]
            if start.waitForExistence(timeout: 3) { start.tap() }
            let end = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'done'")).firstMatch
            let last = Date.now.addingTimeInterval(60)
            while !end.exists, Date.now < last { XCTAssertFalse(help.exists, more[1]) }
            XCTAssert(end.exists, "no end: \(more[1])")
        }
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

    func testAMedalComesFromTheSky() {
        launch("walkAway")
        seesStory("done-meteor")
    }

    func testAMedalForRepsIsInARock() {
        launch("medal")
        seesStory("done-rock")
    }

    func testAMedalForHeightIsOnTopOfAMountain() {
        launch("climb")
        seesStory("done-peak")
    }

    func testAMedalForWeightSitsOnHisBack() {
        for (demo, name) in [("car", "car"), ("elephant", "elephant"), ("longneck", "dinosaur"), ("whale", "blue whale")] {
            launch(demo)
            seesStory("done-" + demo)
            XCTAssert(app.staticTexts["New medal: " + name].waitForExistence(timeout: 10))
        }
    }

    func testAQuickStartIsStruckByLightning() {
        launch("thunder")
        seesStory("done-thunder")
        XCTAssert(app.staticTexts["New medal: lightning"].waitForExistence(timeout: 10))
    }

    /// Twenty push-ups, and the last of seven days.
    func testAWeekThatGetsEasierLiftsTheEarth() {
        launch("globe")
        seesStory("done-globe")
        XCTAssert(app.staticTexts["New medal: overcoming"].waitForExistence(timeout: 10))
    }

    func testAMedalForDistanceIsOnTheRoad() {
        launch("distance")
        seesStory("done-road")
        XCTAssert(app.staticTexts["New medal: 10 km on foot"].waitForExistence(timeout: 10))
    }

    func testARecordIsBrokenInTheSky() {
        launch("record")
        seesStory("done-record")
    }

    func testACleanWeekWakesTheTown() {
        launch("week")
        seesStory("done-town")
    }

    func testWithoutTheBoarTheMedalComesAlone() throws {
        launch("walkAway", "-noboar", "YES")
        seesStory("done")
        XCTAssert(app.staticTexts["New medal: 1 break"].waitForExistence(timeout: 10))
        app.waitForTheMedal()
        try app.audit("medal alone")
    }

    /// The first walk brings a medal, the second one nothing but a story that goes with a walk.
    func testAnOrdinaryWalkBringsAStoryForAWalk() {
        launch("walk")
        seesStory("done-meteor")
        app.buttons["Back to Today"].tap()
        let more = app.buttons.matching(NSPredicate(format: "label IN {'Begin early', 'Take an extra walk'}")).firstMatch
        XCTAssert(more.waitForExistence(timeout: 5))
        more.tap()
        let start = app.buttons["Start walking"]
        if start.waitForExistence(timeout: 3) { start.tap() }
        let title = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'done'")).firstMatch
        XCTAssert(title.waitForExistence(timeout: 45), "no end")
        let forSets = ["squat", "upright", "log", "planes", "pump", "pushup", "clap", "onefoot", "stack", "quake", "lift", "meteor", "rock", "peak", "record", "town", "car", "elephant", "longneck", "whale", "thunder", "globe", "bar"]
        XCTAssertFalse(forSets.map { "done-" + $0 }.contains(title.identifier), title.identifier)
        XCTAssert(title.identifier.hasPrefix("done-"), "no boar")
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
