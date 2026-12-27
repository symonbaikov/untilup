import XCTest

/// Apple's accessibility audit on every component: contrast, touch size, text size, labels.
@MainActor
final class CatalogAuditTests: XCTestCase {
    func testPages0To3() throws { try audit(0...3) }
    // 7 is Apple's own alert, whose text the audit also reports.
    func testPages4To13() throws { try audit([4, 5, 6, 8, 9, 10, 11, 12, 13]) }

    private func audit(_ pages: some Sequence<Int>) throws {
        continueAfterFailure = true
        let app = XCUIApplication.atNoon()
        for page in pages {
            app.launchArguments = ["-catalog", "\(page)"]
            app.launch()
            try app.audit("page \(page)")
        }
    }
}

extension XCUIApplication {
    /// The app where it is noon now. Late in the evening no break is left, and after midnight none was yet.
    @MainActor static func atNoon() -> XCUIApplication {
        let app = XCUIApplication(), hours = 12 - Int(Date.now.timeIntervalSince1970) / 3600 % 24
        // These names count the other way round.
        app.launchEnvironment["TZ"] = "Etc/GMT\(hours > 0 ? "-" : "+")\(abs(hours))"
        return app
    }

    /// Until the scene of a new medal is over.
    @MainActor func waitForTheMedal() {
        XCTAssert(staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'New medal: '")).firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 6)
    }

    /// Until two pictures are the same: a page that was swiped runs on for a while.
    @MainActor func waitUntilStill() {
        let end = Date.now.addingTimeInterval(15)
        var last = screenshot().pngRepresentation, same = 0
        while same < 2, Date.now < end {
            Thread.sleep(forTimeInterval: 0.5)
            let now = screenshot().pngRepresentation
            same = now == last ? same + 1 : 0
            last = now
        }
    }

    @MainActor func audit(_ name: String, for types: XCUIAccessibilityAuditType = .all) throws {
        let titles = ["When do you work?", "Two permissions", "Back to your meeting", "Set finished", "Time off", "Walk finished", "Take a walk",
            "An alarm for your breaks", "Your alarms are set", "Breaks can wait for your meetings"]
        try performAccessibilityAudit(for: types) { issue in
            // Inactive controls are exempt from contrast rules.
            if issue.auditType == .contrast, issue.element?.isEnabled == false { return true }
            // A widget cannot grow with the text: its words get smaller instead, on a picture (screenshots, 2026-12-25).
            if ["page 12", "page 13"].contains(name), [.dynamicType, .textClipped].contains(issue.auditType) { return true }
            // The count on its dark pill is reported now and then. It has 11 to 1 there, and 5.7 to 1 where a picture is white (measured, 2026-12-25).
            if name == "page 12", issue.auditType == .contrast, issue.element?.label == "3 of 8" { return true }
            // A button in the system's bar grows only a little. At the large sizes it stands in the page instead (2026-12-26).
            if name == "welcome", issue.auditType == .dynamicType, issue.element?.label == "Restore from a copy" { return true }
            // Titles that wrap are reported although they show in full at the largest size
            // (screenshots, 2026-12-23). Their line height is tighter than the font's own.
            // The same for the name of a new medal (screenshots, 2026-12-26).
            // "Time off" does not wrap and shows in full too.
            if issue.auditType == .textClipped, let label = issue.element?.label, titles.contains(label) || label.hasPrefix("New medal: ") { return true }
            // Text scrolled behind the see-through tab bar. The bar's own items are buttons.
            let bar = self.tabBars.firstMatch
            if issue.auditType == .contrast, bar.exists, let text = issue.element,
                text.elementType == .staticText || !bar.buttons[text.label].exists, text.frame.maxY > bar.frame.minY { return true }
            // On two phones the audit of Progress reports something without saying what. It is gone when either the
            // calendar or the bars are left out, and in the catalog, without a tab bar, both pass (2026-12-24).
            if issue.auditType == .contrast, issue.element == nil, bar.exists { return true }
            // The same at the top, where a scrolled page fades out under the clock (62 points on these phones).
            if issue.auditType == .contrast, let text = issue.element, text.elementType == .staticText, text.frame.minY < 62 { return true }
            // Cut by the lower edge of the screen: what is measured then is half a line.
            if issue.auditType == .contrast, let text = issue.element, text.elementType == .staticText, text.frame.maxY > self.frame.maxY { return true }
            // On the smallest phone the button at the bottom cuts the words under the numbers in half, and one of the two is
            // reported without its name. Scrolled up they pass, and the test looks at them there too (2026-12-26).
            let way = self.buttons["Back to Today"]
            if issue.auditType == .contrast, ["medal", "climb", "distance", "longneck"].contains(name), way.exists,
                issue.element.map({ $0.elementType == .staticText && $0.frame.maxY > way.frame.minY - 24 }) ?? true { return true }
            // A square of the calendar and the ring do not grow without end. The whole day is spoken, and
            // written in full below the calendar and next to the ring. Of the days without breaks a few
            // are also reported for contrast, always others: muted text on the surface has 6.4 to 1.
            if [.dynamicType, .contrast].contains(issue.auditType), let element = issue.element,
                element.identifier.hasPrefix("day ") || element.label.wholeMatch(of: /(of )?[0-9]{1,2}/) != nil { return true }
            print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-") | \(issue.element?.frame ?? .zero)")
            return false
        }
    }
}
