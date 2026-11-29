import XCTest

/// App Store screenshots (`bundle exec fastlane screenshots`); devices/languages in fastlane/Snapfile.
/// Not MainActor: default isolation would change the XCTestCase inits, which are nonisolated.
final nonisolated class SnapshotUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCaptureScreenshots() throws {
        // Skip onboarding: store screenshots show the app, not the first-run tour.
        // A seeded rule keeps the home screen from showing an empty state.
        capture("01-home", arguments: ["-debugResetRules", "YES", "-debugSeedRule", "YES"]) { app in
            XCTAssertTrue(app.descendants(matching: .any)["home.rules"].waitForExistence(timeout: 10))
        }
        capture("02-paywall", arguments: ["-debugSeedRule", "YES"], debugRoute: "paywall") { app in
            XCTAssertTrue(app.buttons["paywall.close"].waitForExistence(timeout: 15))
            // StoreKit needs a moment to resolve products; capturing early shows "Loading Subscription".
            let price = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "29.99")).firstMatch
            for _ in 0..<30 where !price.exists { Thread.sleep(forTimeInterval: 1) }
        }
        capture("03-settings") { app in
            app.buttons["home.settings"].tap()
            XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: 10))
        }
        capture("04-help") { app in
            app.buttons["home.settings"].tap()
            app.buttons["settings.help"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["help.root"].waitForExistence(timeout: 10))
        }
    }

    /// Fresh launch per screenshot so no state leaks between shots; `navigate` drives the app to the screen.
    @MainActor
    private func capture(
        _ name: String,
        arguments: [String] = [],
        debugRoute: String? = nil,
        navigate: (XCUIApplication) -> Void
    ) {
        let app = XCUIApplication()
        setupSnapshot(app)
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launchArguments += arguments
        if let debugRoute { app.launchArguments += ["-debugRoute", debugRoute] }
        app.launch()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        navigate(app)
        snapshot(name)
    }
}
