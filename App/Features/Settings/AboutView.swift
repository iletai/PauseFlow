import SwiftUI

/// Version, copyright, legal links, acknowledgments. Reachable from Settings.
struct AboutView: View {
    var body: some View {
        List {
            Section {
                LabeledContent("about.version", value: AppInfo.versionDescription)
                if let copyright = AppInfo.copyright {
                    Text(copyright)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .listRowBackground(Theme.surface)

            legalSection

            Section("about.acknowledgments") {
                Text("about.acknowledgments.body")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Theme.surface)
        }
        .pfList()
        .navigationTitle("about.title")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("about.root")
    }

    @ViewBuilder
    private var legalSection: some View {
        if AppConfiguration.privacyURL != nil || AppConfiguration.termsURL != nil {
            Section("about.legal") {
                if let url = AppConfiguration.privacyURL {
                    Link("about.privacy", destination: url)
                }
                if let url = AppConfiguration.termsURL {
                    Link("about.terms", destination: url)
                }
            }
            .listRowBackground(Theme.surface)
        }
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
