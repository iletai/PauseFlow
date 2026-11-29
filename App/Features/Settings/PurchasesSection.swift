import StoreKit
import SwiftUI

/// Restore Purchases is required by App Review 3.1.1. When purchases are off the rows are disabled and a banner explains why.
struct PurchasesSection: View {
    @Environment(\.isPro) private var isPro

    private var available: Bool { Store.purchasesAvailable }

    var body: some View {
        Section {
            if !available {
                Label("paywall.unavailable", systemImage: "info.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("settings.purchases.unavailable")
            }
            if !isPro {
                NavigationLink("settings.viewPlans") {
                    PaywallView()
                }
                .disabled(!available)
            }
            Button("settings.restorePurchases") {
                Task { try? await AppStore.sync() }
            }
            .disabled(!available)
            if isPro, let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                Link("settings.manageSubscription", destination: url)
                    .disabled(!available)
            }
        } header: {
            Text("settings.purchases")
        }
        .listRowBackground(Theme.surface)
    }
}
