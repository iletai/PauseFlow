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
                ContentUnavailableView {
                    Label("paywall.error.title", systemImage: "exclamationmark.circle")
                } actions: {
                    Button("paywall.error.action") { Task { await load() } }
                        .pfPrimaryButton()
                }
            case .unavailable:
                ContentUnavailableView {
                    Label("paywall.unavailable", systemImage: "info.circle")
                }
            case .ready:
                store
            }
        }
        .background(Theme.canvas)
        .task { await load() }
        .accessibilityIdentifier("paywall.root")
    }

    private var store: some View {
        VStack(spacing: 0) {
            SubscriptionStoreView(groupID: Store.groupID) {
                VStack(spacing: 16) {
                    BreathOrb(size: 120)
                    Text("paywall.title")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.top)
            }
            .subscriptionStoreControlStyle(.picker)
            // PaywallHostView already draws the close X in the toolbar; hide Apple's own dismiss button.
            .storeButton(.hidden, for: .cancellation)
            .storeButton(.visible, for: .restorePurchases)

            Divider().padding(.horizontal)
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
