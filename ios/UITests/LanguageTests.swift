import XCTest

/// The app speaks the phone's language, and English where it has no translation.
@MainActor
final class LanguageTests: XCTestCase {
    private struct Words {
        let language: String, region: String
        let next: String, streak: String, squats: String, stop: String, settings: String
    }

    private let app = XCUIApplication.atNoon()

    override func setUp() async throws { continueAfterFailure = false }

    func testSlavic() {
        check(.init(
            language: "ru", region: "ru_RU", next: "Дальше", streak: "Серия дней",
            squats: "Нужно сделать 10 приседаний", stop: "Остановить и пропустить", settings: "Настройки"))
        check(.init(
            language: "uk", region: "uk_UA", next: "Далі", streak: "Серія днів",
            squats: "Треба зробити 10 присідань", stop: "Зупинити й пропустити", settings: "Параметри"))
        check(.init(
            language: "pl", region: "pl_PL", next: "Następna", streak: "Seria dni",
            squats: "Do zrobienia: 10 przysiadów", stop: "Zatrzymaj i pomiń", settings: "Ustawienia"))
    }

    func testGermanic() {
        check(.init(
            language: "de", region: "de_DE", next: "Als Nächstes", streak: "Tagesserie",
            squats: "Noch 10 Kniebeugen", stop: "Stoppen und auslassen", settings: "Einstellungen"))
        check(.init(
            language: "nl", region: "nl_NL", next: "Hierna", streak: "Dagreeks",
            squats: "Nog 10 squats", stop: "Stop en sla over", settings: "Instellingen"))
    }

    func testRomance() {
        check(.init(
            language: "fr", region: "fr_FR", next: "À suivre", streak: "Série de jours",
            squats: "10 squats à faire", stop: "Arrêter et sauter", settings: "Réglages"))
        check(.init(
            language: "es", region: "es_ES", next: "A continuación", streak: "Racha de días",
            squats: "10 sentadillas por hacer", stop: "Parar y saltar", settings: "Ajustes"))
        check(.init(
            language: "it", region: "it_IT", next: "Prossima", streak: "Serie di giorni",
            squats: "10 squat da fare", stop: "Ferma e salta", settings: "Impostazioni"))
        check(.init(
            language: "pt-PT", region: "pt_PT", next: "A seguir", streak: "Dias seguidos",
            squats: "10 agachamentos por fazer", stop: "Parar e saltar", settings: "Definições"))
    }

    /// No translation: English words, with the phone's own dates, digits and calendar.
    func testOtherLanguagesGetEnglish() {
        for (language, region) in [("ar", "ar_SA"), ("th", "th_TH"), ("he", "he_IL@calendar=hebrew")] {
            launch("history", language, region)
            see("Up next")
            see("Day streak")
            keep(region)
            launch("ring", language, region)
            app.buttons["Stop and skip"].tap()
            app.alerts.buttons["Stop and skip"].tap()
            see("Up next")
            XCTAssertFalse(app.alerts.firstMatch.exists)
        }
    }

    /// An alarm keeps the words it was set with, so another language means new alarms.
    func testAlarmsFollowTheLanguage() {
        launch("translated", "de", "de_DE")
        see("Als Nächstes")
        XCTAssertFalse(app.buttons["Verstanden"].exists)
        app.tabBars.buttons["Einstellungen"].tap()
        see("Alarms set: 71 for breaks, 0 other, 0 moved, language de")
    }

    private func check(_ words: Words) {
        launch("history", words.language, words.region)
        see(words.next)
        see(words.streak)
        XCTAssert(app.tabBars.buttons[words.settings].exists, "no tab \"\(words.settings)\"")
        keep(words.region)
        launch("ring", words.language, words.region)
        see(words.squats)
        app.buttons[words.stop].tap()
        app.alerts.buttons[words.stop].tap()
        see(words.next)
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }

    private func launch(_ demo: String, _ language: String, _ region: String) {
        app.launchArguments = ["-demo", demo, "-AppleLanguages", "(\(language))", "-AppleLocale", region]
        app.launch()
    }

    private func see(_ part: String, line: UInt = #line) {
        let found = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
        XCTAssert(found.waitForExistence(timeout: 5), "no \"\(part)\"", line: line)
    }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
