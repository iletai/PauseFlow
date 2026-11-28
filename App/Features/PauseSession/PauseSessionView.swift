import SwiftData
import SwiftUI

/// Full-screen friction screen: breath orb with countdown, intention prompt, then Continue starts the break.
struct PauseSessionView: View {
    let ruleID: UUID

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        if let rule = RuleRepository(context: modelContext).rule(id: ruleID) {
            PauseSessionContent(rule: rule)
        } else {
            Color.clear.onAppear { dismiss() }
        }
    }
}

private struct PauseSessionContent: View {
    let rule: Rule

    @Environment(\.dismiss) private var dismiss
    @State private var model: PauseSessionModel
    @State private var completed = false
    @State private var breakFailed = false
    @ScaledMetric(relativeTo: .largeTitle) private var orbSize = 260
    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize = 96

    init(rule: Rule) {
        self.rule = rule
        _model = State(initialValue: PauseSessionModel(
            pauseSeconds: rule.pauseSeconds, requiresReason: rule.intentionPrompt, isLocked: rule.isStrict()
        ))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    orb
                    VStack(spacing: 8) {
                        Text("pause.title")
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text("pause.subtitle")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)

                    if model.requiresReason || model.isLocked {
                        reasons
                    }
                }
                .padding(.horizontal)
            }
            .background(Theme.canvas)
            .safeAreaInset(edge: .bottom) { footer }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        PauseStats().record(skipped: true)
                        dismiss()
                    } label: {
                        Label("pause.close", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                    }
                    .accessibilityIdentifier("pause.close")
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .sensoryFeedback(.success, trigger: completed)
        .alert("pause.break.error", isPresented: $breakFailed) {
            Button("home.error.action") { complete() }
        }
        .task { await model.run() }
        .accessibilityIdentifier("pause.session")
    }

    private var orb: some View {
        BreathOrb(size: min(orbSize, 340), motion: .continuous)
            .overlay {
                Text(verbatim: String(model.remaining))
                    .font(.system(size: countdownSize, weight: .light, design: .rounded))
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.default, value: model.remaining)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel(Text(verbatim: String(model.remaining)))
            }
            .accessibilityElement(children: .combine)
    }

    private var reasons: some View {
        VStack(spacing: 12) {
            ForEach(PauseReason.allCases) { item in
                Button {
                    model.reason = item
                } label: {
                    HStack {
                        Text(LocalizedStringKey(item.titleKey))
                        Spacer(minLength: 0)
                        if model.reason == item {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.horizontal)
                    .frame(maxWidth: .infinity, minHeight: Theme.minTarget, alignment: .leading)
                    .background(Theme.surface, in: .capsule)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .disabled(model.isLocked)
                .accessibilityAddTraits(model.reason == item ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        Group {
            if model.isLocked {
                Label("pause.strict.locked", systemImage: "lock")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
            } else {
                Button { complete() } label: { Text("pause.continue").frame(maxWidth: .infinity) }
                    .pfPrimaryButton()
                    .disabled(!model.canContinue)
                    .accessibilityIdentifier("pause.continue")
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private func complete() {
        guard model.canContinue else { return }
        do {
            try BreakCoordinator.begin(for: rule.planned)
        } catch {
            // Fail-closed: the shield stays on; the user can retry or close.
            Log.app.error("Could not start the break: \(error.localizedDescription)")
            breakFailed = true
            return
        }
        PauseStats().record(skipped: false)
        completed = true
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            dismiss()
        }
    }
}
