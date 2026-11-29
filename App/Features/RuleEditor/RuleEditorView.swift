import FamilyControls
import SwiftData
import SwiftUI

/// Sheet to create or edit a rule. Works on a draft; Cancel drops it, Done saves and re-syncs the shields.
struct RuleEditorView: View {
    let ruleID: UUID?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.isPro) private var isPro
    @Environment(PauseRequestCenter.self) private var pauseRequests
    @Query private var rules: [Rule]
    @State private var draft = RuleDraft()
    @State private var loaded = false
    @State private var isPickingApps = false
    @State private var showPaywall = false
    @State private var strictToggled = 0
    @State private var strictDenied = 0
    @State private var saveFailed = false

    private var repository: RuleRepository { RuleRepository(context: modelContext) }

    /// Free plan: a second active rule needs the paywall.
    private var isGated: Bool {
        ruleID == nil && !PlanGate.canActivateRule(activeRuleCount: rules.filter(\.isActive).count, isPro: isPro)
    }

    var body: some View {
        NavigationStack {
            List {
                appsSection
                timingSection
                strictSection
            }
            .pfList()
            .navigationTitle("rule.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("rule.cancel") { dismiss() }
                        .accessibilityIdentifier("rule.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("rule.done") { save() }
                        .disabled(!draft.canSave || isGated)
                        .accessibilityIdentifier("rule.done")
                }
            }
        }
        .familyActivityPicker(isPresented: $isPickingApps, selection: $draft.selection)
        .sheet(isPresented: $showPaywall) { PaywallHostView() }
        .sensoryFeedback(.impact(weight: .light), trigger: strictToggled)
        .sensoryFeedback(.warning, trigger: strictDenied)
        .alert("rule.save.error", isPresented: $saveFailed) {
            Button("rule.done", role: .cancel) {}
        }
        .task { loadIfNeeded() }
        .accessibilityIdentifier("rule.editor")
    }

    // MARK: Sections

    private var appsSection: some View {
        Section("rule.apps") {
            if draft.selection.itemCount > 0 {
                AppTokenLabels(selection: draft.selection)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: Theme.minTarget)
            }
            if isGated {
                Button {
                    showPaywall = true
                } label: {
                    HStack(spacing: 12) {
                        IconTile(systemName: "lock")
                        VStack(alignment: .leading, spacing: 4) {
                            Text("rule.gate.title").font(.headline)
                            Text("rule.gate.body")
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
                .accessibilityIdentifier("rule.gate")
            }
            Button("onboarding.chooseApps") { isPickingApps = true }
                .frame(minHeight: Theme.minTarget, alignment: .leading)
                .accessibilityIdentifier("rule.chooseApps")
        }
        .listRowBackground(Theme.surface)
    }

    private var timingSection: some View {
        Section {
            LabeledContent("rule.pauseDuration") {
                Picker("rule.pauseDuration", selection: $draft.pauseSeconds) {
                    ForEach(RuleOptions.pauseSeconds, id: \.self) { seconds in
                        Text(LocalizedStringKey("rule.pause." + String(seconds))).tag(seconds)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            .frame(minHeight: Theme.minTarget)

            Toggle("rule.intention", isOn: $draft.intentionPrompt)
                .frame(minHeight: Theme.minTarget)

            LabeledContent("rule.breakTimer") {
                Picker("rule.breakTimer", selection: $draft.breakMinutes) {
                    ForEach(RuleOptions.breakMinutes, id: \.self) { minutes in
                        Text(LocalizedStringKey("rule.break." + String(minutes))).tag(minutes)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            .frame(minHeight: Theme.minTarget)
        }
        .listRowBackground(Theme.surface)
    }

    private var strictSection: some View {
        Section {
            Toggle(isOn: strictBinding) {
                Label("rule.strict", systemImage: "lock")
            }
            .frame(minHeight: Theme.minTarget)
            .accessibilityIdentifier("rule.strict")

            Toggle(isOn: $draft.bedtime) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("rule.bedtime")
                        Text("rule.bedtime.value")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "moon")
                }
            }
            .frame(minHeight: Theme.minTarget)
        }
        .listRowBackground(Theme.surface)
    }

    // MARK: Logic

    private var strictBinding: Binding<Bool> {
        Binding(
            get: { draft.strict },
            set: { newValue in
                guard PlanGate.canUseStrict(isPro: isPro) else {
                    strictDenied += 1
                    showPaywall = true
                    return
                }
                strictToggled += 1
                draft.strict = newValue
            }
        )
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        if let ruleID, let rule = repository.rule(id: ruleID) {
            draft = RuleDraft(rule)
        }
    }

    private func save() {
        do {
            if let ruleID, let rule = repository.rule(id: ruleID) {
                try repository.update(rule, with: draft)
            } else {
                try repository.add(draft)
                Task { await pauseRequests.requestNotificationAuthorization() }
            }
            dismiss()
        } catch {
            Log.app.error("Could not save the rule: \(error.localizedDescription)")
            saveFailed = true
        }
    }
}
