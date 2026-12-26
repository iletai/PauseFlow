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
                thread {
                    PFStatusTag(title: "home.error.title", systemImage: "exclamationmark.triangle", kind: .needsYou)
                        .pfBubble(brief: true)
                    .pfReveal(0)
                    Button("home.error.action") { Task { await load() } }
                        .pfSecondaryButton()
                        .accessibilityIdentifier("home.retry")
                        .pfReveal(1)
                }
            case .ready:
                readyContent
            }
        }
        .background(Theme.canvas)
        .toolbar(.hidden, for: .navigationBar)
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
            rulesThread
        }
    }

    // MARK: Thread

    /// Header (orb mark + gear), centred timestamp, then the bubbles of the current state.
    private func thread(@ViewBuilder _ content: () -> some View) -> some View {
        ScrollView {
            VStack(spacing: 12) {
                PFHeaderBar {
                    Button {
                        router.present(sheet: .settings)
                    } label: {
                        Image(systemName: "gearshape")
                            .accessibilityLabel(Text("settings.title"))
                    }
                    .buttonStyle(PFCircleButtonStyle())
                    .accessibilityIdentifier("home.settings")
                }
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink3)
                    .padding(.bottom, 4)
                content()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    // MARK: States

    private var emptyView: some View {
        thread {
            Text("home.empty.title")
                .font(.title3)
                .pfBubble(brief: true)
            .pfReveal(0)
            Text("home.empty.body")
                .font(.body)
                .foregroundStyle(Theme.ink2)
                .pfBubble(brief: true)
                .pfReveal(1)
            BreathOrb(size: 120, motion: .continuous)
                .padding(.vertical, 32)
        }
        .safeAreaInset(edge: .bottom) {
            Button("home.empty.action") {
                Task { await startNewRule() }
            }
            .pfPrimaryButton()
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .accessibilityIdentifier("home.empty.action")
        }
        .accessibilityIdentifier("home.empty")
    }

    private var deniedView: some View {
        thread {
            VStack(alignment: .leading, spacing: 12) {
                PFStatusTag(title: "home.denied.title", systemImage: "hourglass", kind: .needsYou)
                Text("home.denied.body").font(.title3)
            }
            .pfBubble(brief: true)
            .pfReveal(0)
        }
        .safeAreaInset(edge: .bottom) {
            Button("home.denied.action") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .pfPrimaryButton()
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .accessibilityIdentifier("home.denied")
    }

    private var rulesThread: some View {
        thread {
            HomeHero(pausedToday: PauseStats().pausedToday(), saved: PauseStats().savedToday())
                .pfBubble(brief: true)
                .pfReveal(0)

            PFThreadLabel(title: "home.rules.header")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)
                .pfReveal(1)

            ForEach(Array(rules.enumerated()), id: \.element.id) { index, rule in
                ruleBubble(rule).pfReveal(index + 2)
                Toggle(isOn: strictBinding(for: rule)) {
                    Label("home.strict", systemImage: "lock")
                        .labelStyle(.pfTile)
                }
                .tint(Color.accentColor)
                .frame(minHeight: Theme.minTarget)
                .pfBubble()
                .pfReveal(index + 2)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                Button { startStrictFocus() } label: { Text("home.startStrict") }
                    .pfPrimaryButton()
                    .accessibilityIdentifier("home.startStrict")
                Button {
                    if let first = rules.first { router.present(sheet: .ruleEditor(first.id)) }
                } label: {
                    Text("home.editApps")
                }
                .pfLinkButton()
                .accessibilityIdentifier("home.editApps")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 4)
        }
        .accessibilityIdentifier("home.rules")
    }

    private func ruleBubble(_ rule: Rule) -> some View {
        Button {
            router.present(sheet: .ruleEditor(rule.id))
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    AppTokenLabels(selection: rule.selection, limit: 3, titleOnly: true)
                        .font(.body.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                    Text("home.rule.summary \(rule.pauseSeconds) \(rule.breakMinutes)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink3)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Theme.minTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .pfBubble()
        .contextMenu {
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

/// Brief sentence: "Paused 14 times today" with the number emphasised, plus "~1h 20m saved".
private struct HomeHero: View {
    let pausedToday: Int
    let saved: Duration

    private var title: AttributedString {
        var text = AttributedString(AppLanguage.text("home.hero.title \(pausedToday)"))
        if let range = text.range(of: String(pausedToday)) {
            text[range].font = .title3.bold()
        }
        return text
    }

    private var savedText: String {
        let formatted = saved.formatted(.units(allowed: [.hours, .minutes], width: .narrow).locale(AppLanguage.locale))
        return AppLanguage.text("home.hero.subtitle \(formatted)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title3)
            Text(savedText)
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.hero")
    }
}
