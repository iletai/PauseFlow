import SwiftUI

/// Dawn Mist tokens (docs/design/DESIGN.md). Light/dark pairs live in Shared/Resources/Colors.xcassets;
/// ink and secondary ink are the system `.primary` / `.secondary`; accent is `Color.accentColor`.
enum Theme {
    static let canvas = Color("Canvas")
    static let surface = Color("Surface")
    static let mistFill = Color("MistFill")
    static let accentSoft = Color("AccentSoft")
    static let onAccent = Color("OnAccent")
    static let orbCore = Color("OrbCore")
    static let orbEdge = Color("OrbEdge")

    static let minTarget: CGFloat = 44
}

extension View {
    /// Grouped list on the mist canvas (system bars stay Liquid Glass).
    func pfList() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.canvas)
    }

    /// Primary action: glass prominent on iOS 26+, capsule prominent before.
    @ViewBuilder
    func pfPrimaryButton() -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glassProminent)
                .controlSize(.large)
        } else {
            buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
        }
    }

    /// Secondary action next to a primary one.
    func pfSecondaryButton() -> some View {
        buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
    }
}

/// Small rounded tile behind a row icon (rule, strict, bedtime...).
struct IconTile: View {
    let systemName: String
    var large = false
    @ScaledMetric(relativeTo: .body) private var size = 32
    @ScaledMetric(relativeTo: .largeTitle) private var largeSize = 88

    var body: some View {
        Image(systemName: systemName)
            .font(large ? .largeTitle : .subheadline)
            .foregroundStyle(Color.accentColor)
            .frame(width: large ? largeSize : size, height: large ? largeSize : size)
            .background(Theme.accentSoft, in: .rect(cornerRadius: large ? 28 : 8, style: .continuous))
            .accessibilityHidden(true)
    }
}
