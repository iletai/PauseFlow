import FamilyControls
import SwiftData
import SwiftUI
import UIKit

/// First-run flow: welcome -> Screen Time access -> choose apps -> soft paywall. No login wall.
/// The permission pre-prompt has one neutral action and no skip/later (App Review 5.1.1(iv)); Skip is offered
/// only once access is granted (apps step). The system prompt only appears after the user taps the action.
struct OnboardingView: View {
    /// Persisted by RootView; UI tests override it with `-hasCompletedOnboarding NO`.
    static let completedKey = "hasCompletedOnboarding"

    enum Step { case welcome, permission, apps }

    let onFinish: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.isPro) private var isPro
    @Environment(\.openURL) private var openURL
    @Environment(ScreenTimeAccess.self) private var screenTime
    @Environment(PauseRequestCenter.self) private var pauseRequests
    @State private var step = Step.welcome
    @State private var permissionFailed = false
    @State private var selection = FamilyActivitySelection()
    @State private var isPickingApps = false
    @State private var pickerReturnedEmpty = false
    @State private var showPaywall = false
    @State private var saveFailed = false

    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "debugRoute") {
        case "onboarding-permission": _step = State(initialValue: .permission)
        case "onboarding-denied": _step = State(initialValue: .permission)
                                  _permissionFailed = State(initialValue: true)
        case "onboarding-apps": _step = State(initialValue: .apps)
        default: break
        }
        #endif
    }

    var body: some View {
        VStack(spacing: 0) {
            if step == .apps {
                HStack {
                    Spacer()
                    Button("onboarding.skip") { onFinish() }
                        .font(.body)
                        .foregroundStyle(Color.accentColor)
                        .frame(minWidth: Theme.minTarget, minHeight: Theme.minTarget)
                        .accessibilityIdentifier("onboarding.skip")
                }
                .padding(.horizontal)
            }

            Group {
                switch step {
                case .welcome: welcome
                case .permission: permission
                case .apps: apps
                }
            }
            .transition(.opacity)
        }
        .animation(.easeInOut(duration: 0.2), value: step)
        .background(Theme.canvas)
        .familyActivityPicker(isPresented: $isPickingApps, selection: $selection)
        .onChange(of: isPickingApps) { _, isPicking in
            if !isPicking { pickerReturnedEmpty = selection.itemCount == 0 }
        }
        .onChange(of: screenTime.status) { _, status in
            if status == .approved, step == .permission { step = .apps }
        }
        .fullScreenCover(isPresented: $showPaywall, onDismiss: onFinish) { PaywallHostView() }
        .alert("rule.save.error", isPresented: $saveFailed) {
            Button("rule.done", role: .cancel) {}
        }
    }

    // MARK: Steps

    private var welcome: some View {
        OnboardingPage(primary: OnboardingAction(title: "onboarding.getStarted", id: "onboarding.primary") { step = .permission }) {
            BreathOrb(size: 220, motion: .continuous)
            Text("home.navigationTitle")
                .font(.subheadline)
                .foregroundStyle(Theme.ink3)
            OnboardingTitle(key: "onboarding.title.1")
            Text("onboarding.body.1")
                .font(.title3)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .pfBubble()
        }
    }

    @ViewBuilder
    private var permission: some View {
        if permissionFailed || screenTime.status == .denied {
            OnboardingPage(primary: OnboardingAction(title: "home.denied.action", id: "onboarding.settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }) {
                OnboardingGlyph()
                OnboardingTitle(key: "home.denied.title")
                Text("home.denied.body").font(.title3).pfBubble()
            }
            .accessibilityIdentifier("onboarding.denied")
        } else {
            OnboardingPage(primary: OnboardingAction(title: "onboarding.continue", id: "onboarding.allow") {
                Task { await requestAccess() }
            }) {
                OnboardingGlyph()
                OnboardingTitle(key: "onboarding.title.2")
                Text("onboarding.body.2").font(.title3).pfBubble()
            }
        }
    }

    private var apps: some View {
        OnboardingPage(
            primary: OnboardingAction(title: "onboarding.continue", id: "onboarding.apps.continue", disabled: selection.itemCount == 0) {
                Task { await saveAndContinue() }
            },
            secondary: OnboardingAction(title: "onboarding.chooseApps", id: "onboarding.secondary") { isPickingApps = true },
            topAligned: true
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Text("onboarding.title.3")
                    .font(.title.weight(.medium))
                    .accessibilityAddTraits(.isHeader)
                Text("onboarding.body.3")
                    .font(.title3)
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if pickerReturnedEmpty {
                VStack(spacing: 8) {
                    Text("onboarding.apps.error.title").font(.headline)
                    Text("onboarding.apps.error.body")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                    Button("onboarding.apps.error.action") { isPickingApps = true }
                        .frame(minHeight: Theme.minTarget)
                }
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("onboarding.apps.error")
            } else if selection.itemCount > 0 {
                PFStatusTag(title: "onboarding.selected \(selection.itemCount)", systemImage: "checkmark")
                    .frame(maxWidth: .infinity, alignment: .leading)
                AppTokenLabels(selection: selection, limit: 5)
                    .pfBubble()
            }
        }
    }

    // MARK: Actions

    private func requestAccess() async {
        let granted = await screenTime.request()
        // Not granted (denied, or unavailable such as on the simulator): show the recovery state.
        permissionFailed = !granted
    }

    private func saveAndContinue() async {
        let repository = RuleRepository(context: modelContext)
        var draft = RuleDraft()
        draft.selection = selection
        do {
            if let existing = try repository.allRules().first {
                try repository.update(existing, with: draft)
            } else {
                try repository.add(draft)
            }
        } catch {
            saveFailed = true
            return
        }
        await pauseRequests.requestNotificationAuthorization()
        if isPro { onFinish() } else { showPaywall = true }
    }
}

struct OnboardingAction {
    let title: LocalizedStringKey
    let id: String
    var disabled = false
    let run: () -> Void
}

private struct OnboardingTitle: View {
    let key: LocalizedStringKey

    var body: some View {
        Text(key)
            .font(.title.weight(.medium))
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct OnboardingGlyph: View {
    var body: some View {
        Image(systemName: "hourglass")
            .font(.system(.largeTitle, weight: .regular))
            .foregroundStyle(Theme.ink)
            .accessibilityHidden(true)
    }
}

/// Shared layout: scrolling content (centred, or top-aligned), buttons pinned to the bottom (one primary action per screen).
private struct OnboardingPage<Content: View>: View {
    let primary: OnboardingAction
    var secondary: OnboardingAction?
    var topAligned = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 24) {
                        content
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, topAligned ? 24 : 0)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: topAligned ? .top : .center)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            VStack(spacing: 0) {
                Button(action: primary.run) { Text(primary.title) }
                    .pfPrimaryButton()
                    .disabled(primary.disabled)
                    .accessibilityIdentifier(primary.id)
                if let secondary {
                    Button(action: secondary.run) { Text(secondary.title) }
                        .pfLinkButton()
                        .accessibilityIdentifier(secondary.id)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }
}

#Preview {
    OnboardingView {}
        .environment(ScreenTimeAccess())
        .environment(PauseRequestCenter())
}
