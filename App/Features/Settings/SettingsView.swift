import StoreKit
import SwiftUI
import UIKit

/// Settings hub: language, appearance, purchases, support, legal links, about. Lives in a sheet with its own router (Help/About push inside it).
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    @Environment(LanguageSwitch.self) private var language
    @AppStorage(AppAppearance.storageKey) private var appearance = AppAppearance.system.rawValue

    var body: some View {
        Form {
            languageSection
            appearanceSection
            PurchasesSection()
            supportSection
            legalSection
            aboutSection
        }
        .pfList()
        .labelStyle(.pfTile)
        .foregroundStyle(Theme.ink)
        .navigationTitle("settings.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("settings.done") { dismiss() }
                    .accessibilityIdentifier("settings.done")
            }
        }
    }

    private var languageSection: some View {
        Section {
            HStack(spacing: 12) {
                Label("settings.language", systemImage: "globe")
                Spacer(minLength: 0)
                DropdownPicker(
                    title: AppLanguage.text("settings.language"),
                    selection: Binding(get: { language.chosen }, set: { language.choose($0) }),
                    options: AppLanguage.allCases.map { item in
                        .init(
                            value: item, title: item.name,
                            detail: item == .system ? AppLanguage.phone?.name : nil,
                            badge: item.letter, symbol: item == .system ? "iphone" : nil
                        )
                    }
                )
                .accessibilityIdentifier("settings.language")
            }
        } footer: {
            if language.inUse != language.atStart { Text("settings.language.note") }
        }
        .listRowBackground(Theme.surface)
    }

    private var appearanceSection: some View {
        Section("settings.appearance") {
            Picker("settings.appearance", selection: $appearance) {
                ForEach(AppAppearance.allCases) { item in
                    Text(item.titleKey).tag(item.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .listRowBackground(Theme.surface)
    }

    private var supportSection: some View {
        Section("settings.support") {
            NavigationLink(value: AppRoute.help) {
                Label("settings.help", systemImage: "questionmark.circle")
            }
            .accessibilityIdentifier("settings.help")

            if let email = AppConfiguration.supportEmail, let url = URL(string: "mailto:\(email)") {
                Link(destination: url) {
                    Label("settings.contact", systemImage: "envelope")
                }
            }

            Button {
                requestReview()
            } label: {
                Label("settings.rate", systemImage: "star")
            }

            if let shareURL = AppConfiguration.appStoreURL {
                ShareLink(item: shareURL) {
                    Label("settings.share", systemImage: "square.and.arrow.up")
                }
            }

            Button {
                openSystemSettings()
            } label: {
                Label("settings.systemSettings", systemImage: "gearshape.2")
            }
        }
        .listRowBackground(Theme.surface)
    }

    @ViewBuilder
    private var legalSection: some View {
        if AppConfiguration.privacyURL != nil || AppConfiguration.termsURL != nil {
            Section("settings.legal") {
                if let url = AppConfiguration.privacyURL {
                    Link(destination: url) {
                        Label("settings.privacy", systemImage: "hand.raised")
                    }
                }
                if let url = AppConfiguration.termsURL {
                    Link(destination: url) {
                        Label("settings.terms", systemImage: "doc.text")
                    }
                }
            }
            .listRowBackground(Theme.surface)
        }
    }

    private var aboutSection: some View {
        Section("settings.about") {
            NavigationLink(value: AppRoute.about) {
                Label("settings.about", systemImage: "info.circle")
            }
            .accessibilityIdentifier("settings.about")
        }
        .listRowBackground(Theme.surface)
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LanguageSwitch())
}
