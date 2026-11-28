import FamilyControls
import ManagedSettings
import SwiftUI

/// Names/icons of the selected apps. Tokens are opaque: the system renders them through `Label(token)`.
struct AppTokenLabels: View {
    let selection: FamilyActivitySelection
    var limit: Int?
    var titleOnly = false

    private var applications: [ApplicationToken] { Array(selection.applicationTokens) }
    private var categories: [ActivityCategoryToken] { Array(selection.categoryTokens) }
    private var domains: [WebDomainToken] { Array(selection.webDomainTokens) }

    var body: some View {
        let shown = limit ?? selection.itemCount
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(applications.prefix(shown)), id: \.self) { token in
                label(Label(token))
            }
            ForEach(Array(categories.prefix(max(0, shown - applications.count))), id: \.self) { token in
                label(Label(token))
            }
            ForEach(Array(domains.prefix(max(0, shown - applications.count - categories.count))), id: \.self) { token in
                label(Label(token))
            }
        }
    }

    @ViewBuilder
    private func label(_ label: some View) -> some View {
        if titleOnly {
            label.labelStyle(.titleOnly)
        } else {
            label
        }
    }
}
