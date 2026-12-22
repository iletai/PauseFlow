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
                    .foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier("settings.purchases.unavailable")
            }
            if !isPro {
                NavigationLink {
                    PaywallView()
                } label: {
                    Label("settings.viewPlans", systemImage: "lock")
                }
                .disabled(!available)
            }
            Button {
                Task { try? await AppStore.sync() }
            } label: {
                Label("settings.restorePurchases", systemImage: "arrow.clockwise")
            }
            .disabled(!available)
            if isPro, let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                Link(destination: url) {
                    Label("settings.manageSubscription", systemImage: "slider.horizontal.3")
                }
                .disabled(!available)
            }
        } header: {
            Text("settings.purchases")
        }
        .listRowBackground(Theme.surface)
    }
}
