import BaseNavigationStack
import SwiftData
import SwiftUI

/// One router per navigation stack; screens read it with `@Environment(AppRouter.self)`.
struct RootView: View {
    @State private var router = AppRouter()
    @State private var language = LanguageSwitch()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(PauseRequestCenter.self) private var pauseRequests
    @Environment(\.modelContext) private var modelContext
    @AppStorage(OnboardingView.completedKey) private var hasCompletedOnboarding = false
    @AppStorage(AppAppearance.storageKey) private var appearance = AppAppearance.system.rawValue

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                BaseNavigationContainer(
                    router: router,
                    content: { HomeView().id(language.inUse) },
                    destination: { AppRouteView(route: $0) },
                    sheet: { AppSheetView(sheet: $0).environment(language).environment(\.locale, AppLanguage.locale) },
                    cover: { AppCoverView(cover: $0).environment(\.locale, AppLanguage.locale) }
                )
                .onChange(of: pauseRequests.requestedRuleID, initial: true) { _, ruleID in
                    presentPauseSession(for: ruleID)
                }
                #if DEBUG
                .task { DebugRoute.apply(to: router, context: modelContext) }
                #endif
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
        .environment(language)
        .environment(\.locale, AppLanguage.locale)
        .onChange(of: scenePhase, initial: true) { if scenePhase == .active { language.refresh() } }
        .tint(.accentColor)
        .preferredColorScheme(AppAppearance(rawValue: appearance)?.colorScheme)
    }

    private func presentPauseSession(for ruleID: UUID?) {
        guard let ruleID else { return }
        pauseRequests.requestedRuleID = nil
        router.dismissModals()
        router.present(cover: .pauseSession(ruleID))
    }
}
