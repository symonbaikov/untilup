import XCTest

/// The core loop with pretend alarms and a stick figure for a camera (see `Demo`).
/// Real alarms and the real camera need a phone.
@MainActor
final class CoreLoopTests: XCTestCase {
    let app = XCUIApplication()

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

    func testASetFromAlarmToToday() {
        launch("ring")
        see("Up you get")
        see("10 squats to do")
        app.buttons["Start the set"].tap()
        see("Set finished", within: 45)
        see("10 squats logged")
        app.buttons["Back to Today"].tap()
        see("Up next")
        // Slots before now were recorded as missed, so the day still has all 71.
        see("1/71")
        see("10, Reps")
        see("0, Day streak")
    }

    func testOpeningTheAppAnswersARingingAlarm() {
        launch("ringing")
        see("Up you get")
        see("Alarm returns in")
    }

    func testSetupLeadsToToday() {
        launch("setup")
        see("When do you work?")
        let save = app.buttons["Continue"]
        for day in ["Mon", "Tue", "Wed", "Thu", "Fri"] { app.buttons[day].tap() }
        see("Pick at least one day.")
        XCTAssertFalse(save.isEnabled)
        for day in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] { app.buttons[day].tap() }
        app.buttons["60 min"].tap()
        app.buttons["Both"].tap()
        // From nine to five. The first rings at nine.
        see("8 breaks a day with 10 squats and 10 push-ups")
        save.tap()
        see("Two permissions")
        let start = app.buttons["Set my alarms"]
        XCTAssertFalse(start.isEnabled)
        app.buttons["Allow"].firstMatch.tap()  // alarms
        XCTAssertFalse(start.isEnabled)
        app.buttons["Allow"].firstMatch.tap()  // the only one left: camera
        start.tap()
        see("Your alarms are set")
        app.buttons["Later"].tap()
        see("Up next")
        see("10 squats and 10 push-ups every 60 minutes")
    }

    func testBothExercisesInOneBreak() {
        launch("both")
        see("3 of 10", within: 15)
        see("Next: Push-ups", within: 30)
        see("Set finished", within: 45)
        see("10 squats logged")
        see("10 push-ups logged")
        see("20, Reps today")
    }

    /// What Today says comes next is what the break asks for, and it stays so when the break is given back.
    func testBreaksThatTakeTurns() {
        launch("turns")
        // Before "or" some regions write a comma.
        see("10 squats, 5 push-ups")
        see("or 100 steps every 20 minutes")
        let next = ["10 squats", "5 push-ups", "100 steps"].first { app.staticTexts[$0].exists }
        guard let next else { return XCTFail("Today does not say what comes next") }
        for _ in 0..<2 {
            app.buttons["Begin early"].tap()
            see(next + (next == "100 steps" ? " to walk" : " to do"))
            app.buttons["Not now"].tap()
            XCTAssert(app.staticTexts[next].waitForExistence(timeout: 5))
        }
    }

    func testASetOfFive() {
        launch("five")
        see("5 squats to do")
        app.buttons["Start the set"].tap()
        see("2 of 5", within: 20)
        see("Set finished", within: 30)
        see("5 squats logged")
    }

    func testSetupWithTurnsAndOwnNumbers() {
        launch("setup")
        app.buttons["15"].tap()
        see("with 15 squats")
        app.buttons["A different one each time"].tap()
        see("with 15 squats, 10 push-ups")
        see("or 100 steps")
        // The first is the choice above, the second what takes turns.
        let pushups = app.buttons.matching(identifier: "Push-ups").element(boundBy: 1)
        let walk = app.buttons.matching(identifier: "Walk").element(boundBy: 1)
        pushups.tap()
        see("with 15 squats or 100 steps")
        XCTAssertFalse(text("Push-ups in one break").exists)
        walk.tap()
        see("Pick at least two.")
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
        walk.tap()
        app.buttons["Continue"].tap()
        see("Three permissions")
        let start = app.buttons["Set my alarms"]
        for _ in 0..<3 {
            XCTAssertFalse(start.isEnabled)
            app.buttons["Allow"].firstMatch.tap()
        }
        start.tap()
        see("Your alarms are set")
        app.buttons["Later"].tap()
        see("15 squats or 100 steps every 45 minutes")
        app.tabBars.buttons["Settings"].tap()
        see("15 squats or 100 steps")
        app.buttons["Change schedule"].tap()
        XCTAssert(app.buttons["15"].isSelected)
        XCTAssert(app.buttons["A different one each time"].isSelected)
        XCTAssertFalse(pushups.isSelected)
    }

    /// Push-ups done while the camera waited for squats counted for nothing, and nothing said so.
    func testPushupsCanComeFirst() {
        launch("pushupsFirst")
        see("10 squats to do")
        see("In any order")
        app.buttons["Start the set"].tap()
        func row(_ parts: String...) -> XCUIElement {
            app.staticTexts.matching(NSCompoundPredicate(andPredicateWithSubpredicates: parts.map { NSPredicate(format: "label CONTAINS %@", $0) })).firstMatch
        }
        XCTAssert(row("Push-ups", "Counting now", "3 of 10").waitForExistence(timeout: 20))
        XCTAssert(row("Squats", "0 of 10").exists)
        see("Next: Squats", within: 30)
        XCTAssert(row("Squats", "Counting now", "3 of 10").waitForExistence(timeout: 20))
        see("Set finished", within: 45)
        see("10 squats logged")
        see("10 push-ups logged")
    }

    func testAMeetingPassEndsTheBreakWithoutASet() {
        launch("ring")
        app.buttons["Meeting pass (2 left)"].tap()
        see("Meeting pass used")
        see("Passes left today: 1")
        app.buttons["Back to Today"].tap()
        see("0/71")
    }

    func testNoThirdMeetingPass() {
        // Three breaks have to be behind us today. Shortly after midnight it is noon elsewhere.
        if Calendar.current.component(.hour, from: .now) < 1 {
            let hours = TimeZone.current.secondsFromGMT() / 3600 + (TimeZone.current.secondsFromGMT() > 0 ? -12 : 12)
            // These names count the other way round.
            app.launchEnvironment["TZ"] = "Etc/GMT\(hours > 0 ? "-" : "+")\(abs(hours))"
        }
        launch("noPass")
        see("Up you get")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Meeting pass'")).firstMatch.exists)
        XCTAssert(app.buttons["Stop and skip"].exists)
    }

    func testAMeetingPassDuringTheSet() {
        launch("mission")
        see("2 of 10", within: 15)
        app.buttons["Meeting pass (2 left)"].tap()
        see("Meeting pass used")
        see("0, Reps today")
    }

    /// The pretend alarms start a second repair during the first and refuse doubles.
    func testLostAlarmsAreSetAgainAndSaid() {
        launch("lost")
        see("Some alarms were missing")
        app.buttons["Got it"].tap()
        see("Up next")
        XCTAssertFalse(text("Some alarms").exists)
    }

    func testStreakOnTodayAndProgress() {
        launch("streak")
        see("3, Day streak")
        app.tabBars.buttons["Progress"].tap()
        see("3, Current")
        see("3, Best")
    }

    func testLeavingABreakStartedEarlyCostsNothing() async throws {
        // Once a break is due, "Not now" rightly becomes "Stop and skip". One is due every 20 minutes.
        let left = 1200 - Date.now.timeIntervalSince(Calendar.current.startOfDay(for: .now)).truncatingRemainder(dividingBy: 1200)
        if left < 30 { try await Task.sleep(for: .seconds(left + 1)) }
        launch("today")
        app.buttons["Begin early"].tap()
        see("Up you get")
        XCTAssertFalse(text("Meeting pass").exists)
        XCTAssertFalse(app.buttons["Meeting pass (2 left)"].exists)
        app.buttons["Not now"].tap()
        see("Up next")
        see("0/71")
        XCTAssertFalse(text("Some alarms").exists)
        app.buttons["Begin early"].tap()
        see("Up you get")
        app.buttons["Start the set"].tap()
        app.buttons["Not now"].tap()
        see("0/71")
    }

    func testABreakDoneEarlyCounts() {
        launch("today")
        app.buttons["Begin early"].tap()
        app.buttons["Start the set"].tap()
        see("Set finished", within: 45)
        app.buttons["Back to Today"].tap()
        see("1/71")
        XCTAssertFalse(text("Some alarms").exists)
        XCTAssert(app.buttons["Begin early"].exists)
        app.tabBars.buttons["Progress"].tap()
        XCTAssert(app.descendants(matching: .any)["1 of 71 breaks"].waitForExistence(timeout: 5))
        see("10, Squats")
        see("0, Push-ups")
    }

    func testAnExtraSetOnADayOff() {
        launch("rest")
        app.buttons["Do an extra set"].tap()
        app.buttons["Start the set"].tap()
        see("Set finished", within: 45)
        app.buttons["Back to Today"].tap()
        see("Rest day")
        see("10, Reps")
        XCTAssertFalse(text("Breaks").exists)
    }

    func testAMedalIsShownWithTheBreakThatEarnedIt() {
        launch("medal")
        see("New medal: 100 reps", within: 45)
        app.buttons["Back to Today"].tap()
        app.tabBars.buttons["Awards"].tap()
        // The tenth break, all rung once: three medals came with it.
        see("Medals: 4")
        XCTAssert(app.buttons["100 reps, earned"].exists)
        XCTAssertFalse(app.buttons["500 reps, earned"].exists)
    }

    func testRefusedPermissionsAreExplained() {
        launch("setupDenied")
        app.buttons["Continue"].tap()
        app.buttons["Allow"].firstMatch.tap()
        see("Alarms are off, so no break can ring")
        app.buttons["Allow"].firstMatch.tap()
        see("you have to count your reps yourself")
        XCTAssertFalse(app.buttons["Set my alarms"].isEnabled)
    }

    func testStopAndSkipAsksFirst() {
        launch("ring")
        app.buttons["Stop and skip"].tap()
        app.alerts.buttons["Keep going"].tap()
        see("Up you get")
        app.buttons["Stop and skip"].tap()
        app.alerts.buttons["Stop and skip"].tap()
        see("0/71")
    }

    func testRepsSurviveTheAppBeingKilled() {
        launch("mission")
        see("3 of 10", within: 15)
        app.terminate()
        launch("resume")
        see("squats to do")
        XCTAssertFalse(text("10 squats to do").exists)
    }

    func testTimeOffAndBack() {
        launch("history")
        see("0/71")
        let streak = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", ", Day streak")).firstMatch.label
        app.tabBars.buttons["Settings"].tap()
        app.switches.firstMatch.switches.firstMatch.tap()
        app.tabBars.buttons["Today"].tap()
        see("Your day streak waits")
        see(streak)
        XCTAssertFalse(app.buttons["Begin early"].exists)
        XCTAssertFalse(text(", Breaks").exists)
        app.buttons["I'm back"].tap()
        see("0/71")
        see(streak)
        see("Up next")
        XCTAssertFalse(text("Nothing rings").exists)
    }

    func testChangingTheSchedule() {
        launch("today")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Change schedule"].tap()
        app.buttons["60 min"].tap()
        app.buttons["Save"].tap()
        see("every 60 min")
        app.tabBars.buttons["Today"].tap()
        // The day keeps the breaks that have passed, so the total depends on the time.
        see("every 60 minutes")
        XCTAssertFalse(text("0/71").exists)
    }

    func testCameraBenchExplainsAMissingCamera() throws {
        #if !targetEnvironment(simulator)
        throw XCTSkip("Simulator only")
        #else
        app.resetAuthorizationStatus(for: .camera)
        launch("today")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Count squats"].tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        see("No front camera here")
        #endif
    }
}

@MainActor
final class ScreenAuditTests: XCTestCase {
    private func audit(_ demos: [String]) throws {
        continueAfterFailure = true
        let app = XCUIApplication()
        for demo in demos {
            app.launchArguments = ["-demo", demo]
            app.launch()
            try app.audit(demo)
        }
    }

    func testSetup() throws { try audit(["welcome", "practice", "setup", "today", "turns", "iced"]) }
    func testTodayWithoutBreaks() throws { try audit(["rest", "denied", "finished", "timeOff"]) }
    func testAlarm() throws { try audit(["ring", "noPass"]) }
    func testDuringTheSet() throws { try audit(["both", "early"]) }

    func testAwardsAndHistory() throws {
        continueAfterFailure = true
        let app = XCUIApplication()
        for tab in ["today", "awards", "progress"] {
            app.launchArguments = ["-demo", "history", "-tab", tab]
            app.launch()
            try app.audit("history \(tab)")
        }
        for open in ["best_day", "climb_mont"] {
            app.launchArguments = ["-demo", "medals", "-tab", "awards", "-open", open]
            app.launch()
            XCTAssert(app.buttons["Got it"].waitForExistence(timeout: 20))
            try app.audit("medal sheet \(open)")
        }
        // In the second one the name stands on the foot of a mountain.
        for demo in ["medal", "climb", "distance", "longneck"] {
            app.launchArguments = ["-demo", demo]
            app.launch()
            XCTAssert(app.staticTexts[demo == "distance" ? "Walk finished" : "Set finished"].waitForExistence(timeout: 45))
            app.waitForTheMedal()
            try app.audit(demo)
            // And what the button cut off before.
            app.swipeUp()
            app.waitUntilStill()
            // Contrast by itself: on a busy Mac the whole audit measured beside the words here, eleven of them, although the
            // pictures it took show them well. By itself it does not, under the same load (2026-12-26).
            try app.audit("\(demo), scrolled", for: .contrast)
            try app.audit("\(demo), scrolled", for: XCUIAccessibilityAuditType.all.subtracting(.contrast))
        }
    }

    func testPermissionsAndProgress() throws {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "setup"]
        app.launch()
        app.buttons["Continue"].tap()
        XCTAssert(app.staticTexts["Two permissions"].waitForExistence(timeout: 5))
        try app.audit("permissions")
        app.launchArguments = ["-demo", "welcome"]
        app.launch()
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Nothing leaves this phone'")).firstMatch.tap()
        XCTAssert(app.staticTexts["Privacy"].firstMatch.waitForExistence(timeout: 5))
        try app.audit("privacy")
        app.launchArguments = ["-demo", "streak", "-tab", "progress"]
        app.launch()
        try app.audit("progress")
        app.launchArguments = ["-demo", "ring"]
        app.launch()
        app.buttons["Meeting pass (2 left)"].tap()
        XCTAssert(app.staticTexts["Back to your meeting"].waitForExistence(timeout: 5))
        try app.audit("passed")
    }

    func testSettingsAndDone() throws {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "today"]
        app.launch()
        app.tabBars.buttons["Settings"].tap()
        try app.audit("settings")
        app.buttons["Change sound"].tap()
        XCTAssert(app.staticTexts["Hear it as an alarm"].waitForExistence(timeout: 5))
        try app.audit("sound")
        app.launchArguments = ["-demo", "mission"]
        app.launch()
        XCTAssert(app.staticTexts["Set finished"].waitForExistence(timeout: 45))
        try app.audit("done")
    }
}
