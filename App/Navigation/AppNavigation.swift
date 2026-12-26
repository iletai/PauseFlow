import BaseNavigationStack
import SwiftUI

/// Pushed screens (inside the Settings sheet's own stack).
enum AppRoute: Hashable, Sendable {
    case help
    case about
}

/// Sheets. `ruleEditor(nil)` creates a new rule. Hash by `id`.
enum AppSheet: Identifiable, Hashable, Sendable {
    case settings
    case paywall
    case ruleEditor(UUID?)

    var id: String {
        switch self {
        case .settings: "settings"
        case .paywall: "paywall"
        case .ruleEditor(let ruleID): "ruleEditor-\(ruleID?.uuidString ?? "new")"
        }
    }
}

extension AppSheet: SheetPresentable {
    var sheetOptions: SheetOptions {
        switch self {
        case .ruleEditor: SheetOptions(detents: [.medium, .large], dragIndicator: .visible)
        case .settings: SheetOptions(detents: [.large], dragIndicator: .visible)
        case .paywall: SheetOptions(detents: [.large], dragIndicator: .visible)
        }
    }
}

/// Full-screen covers.
enum AppCover: Identifiable, Hashable, Sendable {
    case pauseSession(UUID)

    var id: String {
        switch self {
        case .pauseSession(let ruleID): "pauseSession-\(ruleID.uuidString)"
        }
    }
}

typealias AppRouter = NavigationRouter<AppRoute, AppSheet, AppCover>

struct AppRouteView: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case .help: HelpView()
        case .about: AboutView()
        }
    }
}

struct AppSheetView: View {
    let sheet: AppSheet

    var body: some View {
        switch sheet {
        case .settings: SettingsContainer()
        case .paywall: PaywallHostView()
        case .ruleEditor(let ruleID): RuleEditorView(ruleID: ruleID)
        }
    }
}

struct AppCoverView: View {
    let cover: AppCover

    var body: some View {
        switch cover {
        case .pauseSession(let ruleID): PauseSessionView(ruleID: ruleID)
        }
    }
}

/// Settings owns a nested router so Help and About push inside the sheet.
struct SettingsContainer: View {
    @Environment(LanguageSwitch.self) private var language
    @State private var router = AppRouter()

    var body: some View {
        BaseNavigationContainer(
            router: router,
            content: { SettingsView() },
            destination: { AppRouteView(route: $0) },
            sheet: { _ in EmptyView() },
            cover: { _ in EmptyView() }
        )
        // Bars are made anew in the new language; the sheet itself stays open.
        .id(language.inUse)
        .dropdownHost()
    }
}
