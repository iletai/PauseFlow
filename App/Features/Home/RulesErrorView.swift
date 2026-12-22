import SwiftUI

/// Rules could not be loaded (Home, or the SwiftData container failed to open at launch).
struct RulesErrorView: View {
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PFStatusTag(title: "home.error.title", systemImage: "exclamationmark.triangle", kind: .needsYou)
                .pfBubble(brief: true)
            Button("home.error.action", action: retry)
                .pfSecondaryButton()
                .accessibilityIdentifier("home.retry")
            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.canvas)
    }
}
