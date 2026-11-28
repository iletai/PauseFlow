import Foundation
import SwiftData
import SwiftUI
import AppUpdateKit

@main
struct PauseFlowApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasSubscription = false
    @State private var hasLifetime = false
    @State private var updateAction: AppUpdateAction = .none
    @State private var container = Self.makeContainer()
    @State private var screenTime = ScreenTimeAccess()
    @State private var pauseRequests = PauseRequestCenter()

    init() {
        // UI tests start from a clean first run; a launch argument cannot override writes to the flag.
        if ProcessInfo.processInfo.arguments.contains("-resetOnboarding") {
            UserDefaults.standard.removeObject(forKey: OnboardingView.completedKey)
        }
    }

    var body: some Scene {
        WindowGroup {
            content
                .environment(\.isPro, hasSubscription || hasLifetime)
                .environment(screenTime)
                .environment(pauseRequests)
                .subscriptionStatusTask(for: Store.groupID) { state in
                    guard case .success(let statuses) = state else { return }
                    hasSubscription = statuses.contains { $0.state == .subscribed || $0.state == .inGracePeriod }
                }
                .currentEntitlementTask(for: Store.lifetimeID) { state in
                    guard case .success(let result) = state else { return }
                    if case .verified(let transaction)? = result {
                        hasLifetime = transaction.revocationDate == nil
                    } else {
                        hasLifetime = false
                    }
                }
                .task {
                    pauseRequests.install()
                    await AppUpdateService.shared.check()
                    updateAction = AppUpdateService.shared.action
                }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    screenTime.refresh()
                    ShieldController.endExpiredBreaks()  // the monitor extension may not have run yet
                    pauseRequests.consumePending()
                    Task {
                        await AppUpdateService.shared.check()   // oncePerSession throttles
                        updateAction = AppUpdateService.shared.action
                    }
                }
                .appUpdateSheet(action: $updateAction, accentColor: .accentColor)
        }
    }

    @ViewBuilder
    private var content: some View {
        if let container {
            RootView()
                .modelContainer(container)
        } else {
            RulesErrorView { container = Self.makeContainer() }
        }
    }

    private static func makeContainer() -> ModelContainer? {
        do {
            return try Persistence.makeContainer()
        } catch {
            Log.app.error("Could not open the rule store: \(error.localizedDescription)")
            return nil
        }
    }
}
