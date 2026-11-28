import XCTest

/// Feeds the CI "UI Screenshot Gallery" (`.github/workflows/ui-gallery.yml`): every screen in light and dark,
/// attached as `<screen>--<variant>` (parsed by `scripts/ui-gallery/gallery.py`).
/// Add one `shoot("name")` per screen you want to see on every run page; keep the list short.
/// Skipped unless `TEST_RUNNER_UI_GALLERY=1` is set, so the normal unit/UI test run does not pay for it.
/// Not MainActor: default isolation would change the XCTestCase inits, which are nonisolated.
final nonisolated class UIGalleryTests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = true  // a missing anchor still leaves the screenshot showing the bug
        try XCTSkipUnless(ProcessInfo.processInfo.environment["UI_GALLERY"] == "1", "gallery runs only in ui-gallery.yml")
    }

    @MainActor
    func testOnboardingWelcome() {
        shoot("onboarding-welcome", completedOnboarding: false) { app in
            XCTAssertTrue(app.buttons["onboarding.primary"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testOnboardingPermission() {
        shoot("onboarding-permission", completedOnboarding: false, debugRoute: "onboarding-permission") { app in
            XCTAssertTrue(app.buttons["onboarding.allow"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testOnboardingApps() {
        shoot("onboarding-apps", completedOnboarding: false, debugRoute: "onboarding-apps") { app in
            XCTAssertTrue(app.buttons["onboarding.secondary"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testHome() {
        shoot("home", extraArguments: ["-debugResetRules", "YES"]) { app in
            XCTAssertTrue(app.descendants(matching: .any)["home.empty"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testHomeRules() {
        shoot("home-rules", extraArguments: ["-debugResetRules", "YES", "-debugSeedRule", "YES"]) { app in
            XCTAssertTrue(app.descendants(matching: .any)["home.rules"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testRuleEditor() {
        shoot("rule-editor", extraArguments: ["-debugResetRules", "YES", "-debugSeedRule", "YES"], debugRoute: "rule") { app in
            XCTAssertTrue(app.buttons["rule.done"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testPauseSession() {
        shoot("pause-session", extraArguments: ["-debugResetRules", "YES", "-debugSeedRule", "YES"], debugRoute: "pause") { app in
            XCTAssertTrue(app.buttons["pause.close"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testPaywall() {
        shoot("paywall", debugRoute: "paywall") { app in
            XCTAssertTrue(app.buttons["paywall.close"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testSettings() {
        shoot("settings") { app in
            app.buttons["home.settings"].tap()
            XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testHelp() {
        shoot("help") { app in
            app.buttons["home.settings"].tap()
            app.buttons["settings.help"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["help.root"].waitForExistence(timeout: 10))
        }
    }

    @MainActor
    func testAbout() {
        shoot("about") { app in
            app.buttons["home.settings"].tap()
            if !app.buttons["settings.about"].waitForExistence(timeout: 2) { app.swipeUp() }  // About is the last row
            app.buttons["settings.about"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["about.root"].waitForExistence(timeout: 10))
        }
    }

    /// Fresh launch per variant so no state leaks between shots; `navigate` drives the app to the screen.
    @MainActor
    private func shoot(
        _ screen: String,
        completedOnboarding: Bool = true,
        extraArguments: [String] = [],
        debugRoute: String? = nil,
        navigate: (XCUIApplication) -> Void
    ) {
        let locale = ProcessInfo.processInfo.environment["UI_GALLERY_LOCALE"] ?? "vi"
        for variant in ["light", "dark"] {
            let app = XCUIApplication()
            app.launchArguments += [
                "-hasCompletedOnboarding", completedOnboarding ? "YES" : "NO",  // YES skips the first-run tour
                "-appAppearance", variant,         // AppAppearance.storageKey
                "-AppleLanguages", "(\(locale))",
                "-AppleLocale", locale
            ]
            app.launchArguments += extraArguments
            if let debugRoute { app.launchArguments += ["-debugRoute", debugRoute] }  // DEBUG-only hook, see DebugRoute
            app.launch()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
            navigate(app)
            _ = XCTWaiter.wait(for: [XCTestExpectation(description: "settle")], timeout: 1)  // bounded, lets transitions end

            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = "\(screen)--\(variant)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }
}
