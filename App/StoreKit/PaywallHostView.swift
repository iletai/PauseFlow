import SwiftUI

/// Paywall as a sheet / onboarding cover: close X in the toolbar, closes itself once the user is Pro.
struct PaywallHostView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPro) private var isPro

    var body: some View {
        NavigationStack {
            PaywallView()
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Label("paywall.close", systemImage: "xmark")
                                .labelStyle(.iconOnly)
                        }
                        .accessibilityIdentifier("paywall.close")
                    }
                }
                .toolbarBackground(.hidden, for: .navigationBar)
        }
        .onChange(of: isPro) { _, newValue in
            if newValue { dismiss() }
        }
    }
}
