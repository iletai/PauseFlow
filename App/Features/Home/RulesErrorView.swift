import SwiftUI

/// Home error state: rules could not be loaded.
struct RulesErrorView: View {
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("home.error.title", systemImage: "exclamationmark.circle")
        } actions: {
            Button("home.error.action", action: retry)
                .pfPrimaryButton()
                .accessibilityIdentifier("home.retry")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.canvas)
    }
}
