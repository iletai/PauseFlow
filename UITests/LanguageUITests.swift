import XCTest

/// The language is chosen in Settings and every screen follows at once. Pictures of it are attached for a look by eye.
final nonisolated class LanguageUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = true
    }

    @MainActor
    func testEveryScreenFollowsTheChoice() throws {
        let app = launch("light")
        pick("ja", in: app)
        XCTAssertTrue(app.navigationBars["設定"].waitForExistence(timeout: 10), "title")
        keep("02-settings-ja")
        app.buttons["settings.help"].tap()
        XCTAssertTrue(app.navigationBars["ヘルプ"].waitForExistence(timeout: 5), "help")
        keep("03-help-ja")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["settings.done"].tap()
        keep("04-home-ja")
        app.buttons["home.settings"].tap()
        pick("de", in: app)
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 10), "German")
        keep("06-settings-de")
        // The choice is still there after the app was closed.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["home.settings"].waitForExistence(timeout: 20))
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 20), "after a new start")
        pick("system", in: app)
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10), "back to the phone's own")
    }

    @MainActor
    func testDropdownInTheDarkAndLarge() throws {
        let dark = launch("dark")
        openDropdown(dark)
        keep("07-dropdown-dark")
        dark.terminate()
        let large = launch("light", more: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        openDropdown(large)
        keep("08-dropdown-large")
    }

    @MainActor
    private func launch(_ appearance: String, more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-debugResetRules", "YES", "-debugSeedRule", "YES", "-appAppearance", appearance, "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + more
        app.launch()
        XCTAssertTrue(app.buttons["home.settings"].waitForExistence(timeout: 20))
        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.language"].waitForExistence(timeout: 20))
        return app
    }

    @MainActor
    private func openDropdown(_ app: XCUIApplication) {
        app.buttons["settings.language"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["dropdown.panel"].firstMatch.waitForExistence(timeout: 5))
        sleep(1)
    }

    @MainActor
    private func pick(_ language: String, in app: XCUIApplication) {
        openDropdown(app)
        keep("01-dropdown-before-\(language)")
        let line = app.buttons["option.\(language)"]
        for _ in 0..<3 where !line.isHittable { app.descendants(matching: .any)["dropdown.panel"].firstMatch.swipeUp() }
        line.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func keep(_ name: String) {
        sleep(1)
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
