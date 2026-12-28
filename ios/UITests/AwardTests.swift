import XCTest

/// The sheet of a medal, records, the softer streak and hiding it.
@MainActor
final class AwardTests: XCTestCase {
    let app = XCUIApplication.atNoon()

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ demo: String, tab: String = "today") {
        app.launchArguments = ["-demo", demo, "-tab", tab]
        app.launch()
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func see(_ part: String, within seconds: Double = 5, line: UInt = #line) {
        XCTAssert(text(part).waitForExistence(timeout: seconds), "no \"\(part)\"", line: line)
    }

    func testAMedalTellsWhenAndWhatFor() {
        launch("medals", tab: "awards")
        let record = app.buttons["best day, 5 breaks, earned"]
        XCTAssert(record.waitForExistence(timeout: 20))
        record.tap()
        see("Best day, 5 breaks")
        see("More breaks in one day than ever before.")
        see("Earned on ")
        app.buttons["Got it"].tap()
        XCTAssert(text("Earned on ").waitForNonExistence(timeout: 5))
        app.buttons["Eiffel Tower, earned"].tap()
        see("at about 40 cm each")
    }

    /// Half a turn shows the back, another one the front again. Both come to rest, and down is still the way out.
    func testAMedalTurnsUnderTheFinger() throws {
        app.launchArguments = ["-demo", "medals", "-tab", "awards", "-open", "best_day"]
        let front = atRestAfterItsTurn()
        turn()
        let back = atRest()
        XCTAssertGreaterThan(difference(front, back), 0.02, "the medal did not turn")
        turn()
        XCTAssertLessThan(difference(front, atRest()), 0.01, "two halves are not a whole turn")
        // Down from the medal itself: the sheet goes.
        point(0.5, 0.2).press(forDuration: 0.05, thenDragTo: point(0.5, 0.95), withVelocity: .default, thenHoldForDuration: 0)
        XCTAssert(text("Earned on ").waitForNonExistence(timeout: 5), "the medal keeps the sheet from closing")
    }

    /// With very large text the sheet is longer than the screen. The medal must not hold the page.
    func testThePageScrollsUnderTheMedal() {
        app.launchArguments = [
            "-demo", "medals", "-tab", "awards", "-open", "best_day",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()
        see("Earned on ", within: 20)
        let before = text("Earned on ").frame.minY
        point(0.5, 0.35).press(forDuration: 0.05, thenDragTo: point(0.5, 0.15), withVelocity: .default, thenHoldForDuration: 0)
        XCTAssertLessThan(text("Earned on ").frame.minY, before - 50)
    }

    private func point(_ x: Double, _ y: Double) -> XCUICoordinate { app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }

    /// Slowly, and held at the end: it goes exactly as far as the finger.
    private func turn() {
        point(0.2, 0.25).press(forDuration: 0, thenDragTo: point(0.85, 0.25), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// The still picture rests too, until the model is there and goes once around. On a busy Mac that can be over before
    /// the first look at it, so there are three chances to see it (2026-12-26).
    private func atRestAfterItsTurn() -> [UInt8] {
        for _ in 0..<3 {
            app.launch()
            see("Earned on ", within: 20)
            let still = medal()
            let end = Date(timeIntervalSinceNow: 12)
            while end > .now { if difference(still, medal()) >= 0.02 { return atRest() } }
        }
        XCTFail("the medal never turned by itself")
        return atRest()
    }

    /// The part of the screen with the medal, once two pictures of it are the same.
    private func atRest() -> [UInt8] {
        var last: [UInt8] = []
        for _ in 0..<15 {
            let now = medal()
            if !last.isEmpty, difference(last, now) < 0.001 { return now }
            last = now
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCTFail("the medal never comes to rest")
        return last
    }

    private func medal() -> [UInt8] {
        let screen = XCUIScreen.main.screenshot().image.cgImage!
        let w = CGFloat(screen.width), h = CGFloat(screen.height)
        let part = screen.cropping(to: CGRect(x: w * 0.12, y: h * 0.13, width: w * 0.76, height: h * 0.28))!
        var gray = [UInt8](repeating: 0, count: 100 * 100)
        let c = CGContext(
            data: &gray, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 100, space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        c.draw(part, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        return gray
    }

    /// 0 when equal, 1 when black meets white everywhere.
    private func difference(_ a: [UInt8], _ b: [UInt8]) -> Double {
        zip(a, b).reduce(0.0) { $0 + abs(Double($1.0) - Double($1.1)) } / 255 / Double(a.count)
    }

    func testANextMedalTellsWhatIsLeft() {
        launch("today", tab: "awards")
        see("Next")
        XCTAssertFalse(text("Medals:").exists)
        let first = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "1 break,")).firstMatch
        XCTAssert(first.label.contains("1 break to go"), first.label)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Eiffel Tower")).firstMatch.tap()
        see("About 330 m to go")
        app.buttons["Got it"].tap()
        // Nobody is asked to walk or to beat what is not there yet.
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "on foot")).firstMatch.exists)
    }

    func testWhoWalksIsOfferedDistance() {
        launch("walked", tab: "awards")
        see("Medals: 1")
        XCTAssert(app.buttons["1 break, earned"].exists)
        XCTAssert(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "10 km on foot")).firstMatch.exists)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Eiffel")).firstMatch.exists)
    }

    /// Ten weeks, and none of the breaks done three days ago.
    func testAFreezeCoversAMissedDayAndStreaksCanBeHidden() {
        launch("medals")
        XCTAssert(text("69, Day streak").waitForExistence(timeout: 20))
        app.tabBars.buttons["Progress"].tap()
        let how = app.buttons["How this is counted"]
        for _ in 0..<8 where !how.exists || how.frame.maxY > app.tabBars.firstMatch.frame.minY { app.swipeUp() }
        how.tap()
        see("A missed work day uses one by itself")
        app.tabBars.buttons["Settings"].tap()
        let shows = app.switches["Show streaks"]
        for _ in 0..<4 where !shows.isHittable { app.swipeUp() }
        shows.switches.firstMatch.tap()
        XCTAssertFalse(text("Your day streak").waitForExistence(timeout: 1))
        app.tabBars.buttons["Today"].tap()
        see("0/71")
        XCTAssertFalse(text("streak").exists)
        app.tabBars.buttons["Progress"].tap()
        see("All time")
        XCTAssertFalse(text("streak").exists)
        // Kept when the app starts again, and nothing is lost.
        app.launchArguments = ["-demo", "resume"]
        app.launch()
        see("Today")
        XCTAssertFalse(text("Day streak").exists)
        app.tabBars.buttons["Settings"].tap()
        for _ in 0..<4 where !shows.isHittable { app.swipeUp() }
        shows.switches.firstMatch.tap()
        app.tabBars.buttons["Today"].tap()
        see("69, Day streak")
    }

    /// Hidden is hidden everywhere: only the switch itself says the word.
    func testNoScreenSpeaksOfAHiddenStreak() {
        func open(_ demo: String, _ sign: String, within seconds: Double = 8, line: UInt = #line) {
            app.launchArguments = ["-demo", demo, "-hidden", "YES"]
            app.launch()
            see(sign, within: seconds, line: line)
            XCTAssertFalse(app.descendants(matching: .any).matching(
                NSPredicate(format: "(label CONTAINS[c] 'streak' AND label <> 'Show streaks') OR label MATCHES[c] '.*(freeze|frozen|bolts).*'")).firstMatch.exists, demo, line: line)
        }
        open("timeOff", "Nothing rings until you are back.")
        open("iced", "0/71")
        open("bolt", "Set finished", within: 45)
        open("passed", "Passes left today")
        open("ring", "Up you get")
        open("walkRing", "Up you get")
        open("mission", "Set finished", within: 45)
        open("uncounted", "3 of 10", within: 15)
        XCTAssert(app.buttons["Count it myself"].waitForExistence(timeout: 40))
        app.buttons["Count it myself"].tap()
        see("Tap after every rep")
        XCTAssertFalse(text("streak").exists)
        for _ in 0..<7 { app.buttons["Squat done"].tap() }
        see("yourself", within: 10)
        XCTAssertFalse(text("streak").exists)
    }

    /// The step of the phone checklist: a break comes after the hold.
    func testTheDebugHoldLeavesABreak() {
        launch("today", tab: "settings")
        let button = app.buttons["Hold a break for 3 minutes"]
        for _ in 0..<8 where !button.isHittable { app.swipeUp() }
        button.tap()
        app.tabBars.buttons["Today"].tap()
        see("As you asked")
        see("Then your break comes")
    }
}
