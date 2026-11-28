import FamilyControls
import SwiftData
import SwiftUI
import UIKit

/// First-run flow: welcome -> Screen Time access -> choose apps -> soft paywall. Skippable at every step, no login wall.
/// The system permission prompt only appears after the user taps "Allow Screen Time Access".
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
            HStack {
                Spacer()
                Button("onboarding.skip") { onFinish() }
                    .frame(minWidth: Theme.minTarget, minHeight: Theme.minTarget)
                    .accessibilityIdentifier("onboarding.skip")
            }
            .padding(.horizontal)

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
        OnboardingPage(primary: OnboardingAction(title: "onboarding.continue", id: "onboarding.primary") { step = .permission }) {
            BreathOrb(size: 220, motion: .continuous)
            Text("onboarding.title.1")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Label("onboarding.body.1", systemImage: "lock.shield")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var permission: some View {
        if permissionFailed || screenTime.status == .denied {
            OnboardingPage(primary: OnboardingAction(title: "home.denied.action", id: "onboarding.settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }) {
                IconTile(systemName: "hourglass", large: true)
                Text("home.denied.title")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("home.denied.body")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .accessibilityIdentifier("onboarding.denied")
        } else {
            OnboardingPage(primary: OnboardingAction(title: "onboarding.allow", id: "onboarding.allow") {
                Task { await requestAccess() }
            }) {
                IconTile(systemName: "hourglass", large: true)
                Text("onboarding.title.2")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("onboarding.body.2")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var apps: some View {
        OnboardingPage(
            primary: OnboardingAction(title: "onboarding.continue", id: "onboarding.apps.continue", disabled: selection.itemCount == 0) {
                Task { await saveAndContinue() }
            },
            secondary: OnboardingAction(title: "onboarding.chooseApps", id: "onboarding.secondary") { isPickingApps = true }
        ) {
            Text("onboarding.title.3")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("onboarding.body.3")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if pickerReturnedEmpty {
                VStack(spacing: 8) {
                    Text("onboarding.apps.error.title").font(.headline)
                    Text("onboarding.apps.error.body")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("onboarding.apps.error.action") { isPickingApps = true }
                        .frame(minHeight: Theme.minTarget)
                }
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("onboarding.apps.error")
            } else if selection.itemCount > 0 {
                AppTokenLabels(selection: selection, limit: 5)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: .rect(cornerRadius: 20, style: .continuous))
                Text("onboarding.selected \(selection.itemCount)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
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

/// Shared layout: scrolling content centred, buttons pinned to the bottom (one primary action per screen).
private struct OnboardingPage<Content: View>: View {
    let primary: OnboardingAction
    var secondary: OnboardingAction?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 24) {
                        content
                    }
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            VStack(spacing: 12) {
                if let secondary {
                    Button(action: secondary.run) { Text(secondary.title).frame(maxWidth: .infinity) }
                        .pfSecondaryButton()
                        .accessibilityIdentifier(secondary.id)
                }
                Button(action: primary.run) { Text(primary.title).frame(maxWidth: .infinity) }
                    .pfPrimaryButton()
                    .disabled(primary.disabled)
                    .accessibilityIdentifier(primary.id)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
}

#Preview {
    OnboardingView {}
        .environment(ScreenTimeAccess())
        .environment(PauseRequestCenter())
}
