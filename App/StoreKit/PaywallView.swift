import StoreKit
import SwiftUI

/// Apple's paywall: subscriptions of the group (+ restore button), Lifetime as a separate ProductView row underneath.
/// Privacy Policy and Terms of Use are required on the paywall by App Review 3.1.2.
struct PaywallView: View {
    private enum Phase { case loading, ready, failed, unavailable }

    @State private var phase = Phase.loading

    var body: some View {
        Group {
            switch phase {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                degraded(tag: PFStatusTag(title: "paywall.error.title", systemImage: "exclamationmark.triangle", kind: .needsYou)) {
                    Button("paywall.error.action") { Task { await load() } }
                        .pfPrimaryButton()
                }
            case .unavailable:
                degraded(tag: PFStatusTag(title: "paywall.unavailable", systemImage: "info.circle", kind: .needsYou)) {
                    EmptyView()
                }
            case .ready:
                store
            }
        }
        .background(Theme.canvas)
        .task { await load() }
        .accessibilityIdentifier("paywall.root")
    }

    private func degraded(tag: some View, @ViewBuilder action: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            BreathOrb(size: 88)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            tag.pfBubble(brief: true)
            Spacer()
            action()
        }
        .padding(20)
    }

    private var store: some View {
        VStack(spacing: 0) {
            SubscriptionStoreView(groupID: Store.groupID) {
                VStack(spacing: 16) {
                    BreathOrb(size: 120)
                    Text("paywall.title")
                        .font(.title.weight(.medium))
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.top)
            }
            .subscriptionStoreControlStyle(.picker)
            // PaywallHostView already draws the close X in the toolbar; hide Apple's own dismiss button.
            .storeButton(.hidden, for: .cancellation)
            .storeButton(.visible, for: .restorePurchases)

            Divider().overlay(Theme.line).padding(.horizontal)
            ProductView(id: Store.lifetimeID)
                .productViewStyle(.compact)
                .padding()
            legalLinks
        }
    }

    @ViewBuilder
    private var legalLinks: some View {
        HStack(spacing: 16) {
            if let url = AppConfiguration.privacyURL {
                Link("settings.privacy", destination: url)
            }
            if let url = AppConfiguration.termsURL {
                Link("settings.terms", destination: url)
            }
        }
        .font(.footnote)
        .frame(minHeight: Theme.minTarget)
        .padding(.bottom, 8)
    }

    private func load() async {
        guard Store.purchasesAvailable else {
            phase = .unavailable
            return
        }
        phase = .loading
        do {
            let products = try await Product.products(for: [Store.lifetimeID])
            phase = products.isEmpty ? .failed : .ready
        } catch {
            Log.store.error("Could not load products: \(error.localizedDescription)")
            phase = .failed
        }
    }
}

#Preview {
    PaywallView()
}
