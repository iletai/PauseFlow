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
        ScrollView {
            VStack(spacing: 24) {
                orb
                VStack(spacing: 8) {
                    Text("pause.title")
                        .font(.title.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text("pause.subtitle")
                        .font(.title3)
                        .foregroundStyle(Theme.ink2)
                }
                .multilineTextAlignment(.center)

                if model.requiresReason || model.isLocked {
                    reasons
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.canvas)
        .safeAreaInset(edge: .bottom) { footer }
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
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.default, value: model.remaining)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel(Text(verbatim: String(model.remaining)))
            }
            .accessibilityElement(children: .combine)
    }

    private var reasons: some View {
        VStack(spacing: 0) {
            ForEach(Array(PauseReason.allCases.enumerated()), id: \.element) { index, item in
                if index > 0 { Divider().padding(.leading, 20) }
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
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(model.isLocked)
                .accessibilityAddTraits(model.reason == item ? .isSelected : [])
            }
        }
        .background(Theme.surface, in: .rect(cornerRadius: Theme.bubbleRadius, style: .continuous))
    }

    private var footer: some View {
        VStack(spacing: 0) {
            if model.isLocked {
                Label("pause.strict.locked", systemImage: "lock")
                    .font(.headline)
                    .foregroundStyle(Theme.ink2)
                    .padding(.vertical, 12)
            } else {
                Button { complete() } label: { Text("pause.continueWithBreak \(breakText)") }
                    .pfPrimaryButton()
                    .disabled(!model.canContinue)
                    .accessibilityIdentifier("pause.continue")
            }
            Button("pause.close") {
                PauseStats().record(skipped: true)
                dismiss()
            }
            .pfLinkButton()
            .accessibilityIdentifier("pause.close")
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
        .background(Theme.canvas)
    }

    private var breakText: String {
        let key = "rule.break.\(rule.breakMinutes)"  // plain String, so the key is looked up verbatim
        return String(localized: String.LocalizationValue(key))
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
