import Testing
@testable import PauseFlow

@MainActor
struct SmokeTests {
    @Test func appBuildsHome() {
        _ = HomeView()
    }

    @Test func baselineScreensBuild() {
        _ = SettingsView().environment(LanguageSwitch())
        _ = HelpView()
        _ = AboutView()
        _ = PaywallView()
        _ = OnboardingView {}
    }

    @Test func legalAndSupportLinksAreConfigured() {
        #expect(AppConfiguration.privacyURL != nil)
        #expect(AppConfiguration.supportURL != nil)
        #expect(AppConfiguration.termsURL != nil)
        #expect(AppConfiguration.supportEmail != nil)
    }

    @Test func appearanceHasSystemLightAndDark() {
        #expect(AppAppearance.allCases == [.system, .light, .dark])
    }
}
