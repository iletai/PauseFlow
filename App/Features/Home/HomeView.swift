import BaseNavigationStack
import SwiftData
import SwiftUI
import UIKit

/// Home: hero metric, active rules, quick actions. Phases: loading, error, Screen Time denied, empty, list.
struct HomeView: View {
    private enum Phase { case loading, ready, error }

    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Environment(\.isPro) private var isPro
    @Environment(\.openURL) private var openURL
    @Environment(ScreenTimeAccess.self) private var access
    @Query(sort: \Rule.createdAt) private var rules: [Rule]
    @State private var phase = Phase.loading
    @State private var strictToggled = 0
    @State private var strictDenied = 0

    private var repository: RuleRepository { RuleRepository(context: modelContext) }

    var body: some View {
        Group {
            switch phase {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .error:
                RulesErrorView { Task { await load() } }
            case .ready:
                readyContent
            }
        }
        .background(Theme.canvas)
        .navigationTitle("home.navigationTitle")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    router.present(sheet: .settings)
                } label: {
                    Label("settings.title", systemImage: "gearshape")
                }
                .accessibilityIdentifier("home.settings")
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: strictToggled)
        .sensoryFeedback(.warning, trigger: strictDenied)
        .task { await load() }
    }

    @ViewBuilder
    private var readyContent: some View {
        if access.status == .denied {
            deniedView
        } else if rules.isEmpty {
            emptyView
        } else {
            rulesList
        }
    }

    // MARK: States

    private var emptyView: some View {
        ContentUnavailableView {
            VStack(spacing: 16) {
                BreathOrb(size: 120)
                Text("home.empty.title")
                    .font(.title3.bold())
            }
        } description: {
            Text("home.empty.body")
        } actions: {
            Button("home.empty.action") {
                Task { await startNewRule() }
            }
            .pfPrimaryButton()
            .accessibilityIdentifier("home.empty.action")
        }
        .accessibilityIdentifier("home.empty")
    }

    private var deniedView: some View {
        ContentUnavailableView {
            Label("home.denied.title", systemImage: "hourglass")
        } description: {
            Text("home.denied.body")
        } actions: {
            Button("home.denied.action") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .pfPrimaryButton()
        }
        .accessibilityIdentifier("home.denied")
    }

    private var rulesList: some View {
        List {
            Section {
                HomeHero(pausedToday: PauseStats().pausedToday(), saved: PauseStats().savedToday())
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            ForEach(Array(rules.enumerated()), id: \.element.id) { index, rule in
                Section {
                    ruleRow(rule)
                    Toggle(isOn: strictBinding(for: rule)) {
                        Label("home.strict", systemImage: "lock")
                    }
                    .frame(minHeight: Theme.minTarget)
                } header: {
                    if index == 0 { Text("home.rules.header") }
                }
                .listRowBackground(Theme.surface)
            }

            Section {
                Button {
                    if let first = rules.first { router.present(sheet: .ruleEditor(first.id)) }
                } label: {
                    Text("home.editApps").frame(maxWidth: .infinity)
                }
                .pfSecondaryButton()
                .accessibilityIdentifier("home.editApps")

                Button { startStrictFocus() } label: { Text("home.startStrict").frame(maxWidth: .infinity) }
                    .pfPrimaryButton()
                    .accessibilityIdentifier("home.startStrict")
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .pfList()
        .accessibilityIdentifier("home.rules")
    }

    private func ruleRow(_ rule: Rule) -> some View {
        Button {
            router.present(sheet: .ruleEditor(rule.id))
        } label: {
            HStack(spacing: 12) {
                IconTile(systemName: "slider.horizontal.3")
                VStack(alignment: .leading, spacing: 4) {
                    AppTokenLabels(selection: rule.selection, limit: 3, titleOnly: true)
                        .font(.body)
                    Text("home.rule.summary \(rule.pauseSeconds) \(rule.breakMinutes)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Theme.minTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .swipeActions {
            Button(role: .destructive) {
                try? repository.delete(rule)
            } label: {
                Label("rule.delete", systemImage: "trash")
            }
        }
        .accessibilityIdentifier("home.rule")
    }

    // MARK: Actions

    private func strictBinding(for rule: Rule) -> Binding<Bool> {
        Binding(
            get: { rule.strict },
            set: { newValue in
                guard PlanGate.canUseStrict(isPro: isPro) else {
                    strictDenied += 1
                    router.present(sheet: .paywall)
                    return
                }
                strictToggled += 1
                try? repository.setStrict(newValue, for: [rule])
            }
        )
    }

    private func startStrictFocus() {
        guard PlanGate.canUseStrict(isPro: isPro) else {
            strictDenied += 1
            router.present(sheet: .paywall)
            return
        }
        strictToggled += 1
        try? repository.setStrict(true, for: rules)
    }

    private func startNewRule() async {
        if access.status != .approved {
            guard await access.request() else { return }
        }
        router.present(sheet: .ruleEditor(nil))
    }

    private func load() async {
        phase = .loading
        access.refresh()
        do {
            try repository.syncShields()
            phase = .ready
        } catch {
            Log.app.error("Could not load rules: \(error.localizedDescription)")
            phase = .error
        }
    }
}

/// "Paused 14 times today / ~1h 20m saved" with the number set large.
private struct HomeHero: View {
    let pausedToday: Int
    let saved: Duration

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var title: AttributedString {
        var text = AttributedString(String(localized: "home.hero.title \(pausedToday)"))
        if let range = text.range(of: String(pausedToday)) {
            text[range].font = .system(.largeTitle, design: .rounded, weight: .semibold)
        }
        return text
    }

    private var savedText: String {
        let formatted = saved.formatted(.units(allowed: [.hours, .minutes], width: .narrow))
        return String(localized: "home.hero.subtitle \(formatted)")
    }

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(spacing: 16))
        layout {
            BreathOrb(size: 88, motion: .once)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3)
                Text(savedText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.hero")
    }
}
