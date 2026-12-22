import XCTest

/// Baseline flow: onboarding is first-run only; Settings reaches Help and About.
final nonisolated class OnboardingUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// App Review 5.1.1(iv): no skip/later before the system Screen Time prompt.
    @MainActor
    func testNoSkipBeforeScreenTimePrompt() throws {
        let app = XCUIApplication()
        // Clears the persisted flag so the app starts on the first-run tour.
        app.launchArguments += ["-resetOnboarding"]
        app.launch()

        XCTAssertTrue(app.buttons["onboarding.primary"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["onboarding.skip"].exists)
        app.buttons["onboarding.primary"].tap()

        XCTAssertTrue(app.buttons["onboarding.allow"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["onboarding.skip"].exists)
    }

    /// Skip is offered only on the apps step, after access was granted.
    @MainActor
    func testSkipOnAppsStepReachesHome() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-resetOnboarding", "-debugRoute", "onboarding-apps"]
        app.launch()

        XCTAssertTrue(app.buttons["onboarding.skip"].waitForExistence(timeout: 10))
        app.buttons["onboarding.skip"].tap()
        XCTAssertTrue(app.buttons["home.settings"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testSettingsOpensHelpAndAbout() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launch()

        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 10))

        app.buttons["settings.help"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["help.root"].waitForExistence(timeout: 10))

        app.buttons["BackButton"].tap()
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 10))
        if !app.buttons["settings.about"].waitForExistence(timeout: 2) { app.swipeUp() }  // About is the last row
        app.buttons["settings.about"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["about.root"].waitForExistence(timeout: 10))
    }
}
