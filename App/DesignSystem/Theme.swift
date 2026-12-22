import SwiftUI

/// Duet tokens (docs/design/DESIGN.md): warm paper canvas, grey bubbles, ink primary action, sage only for highlights.
/// Light/dark pairs live in Shared/Resources/Colors.xcassets; accent is `Color.accentColor`.
enum Theme {
    static let canvas = Color("Canvas")
    static let surface = Color("Surface")
    static let mistFill = Color("MistFill")
    static let accentSoft = Color("AccentSoft")
    static let onAccent = Color("OnAccent")
    static let orbCore = Color("OrbCore")
    static let orbEdge = Color("OrbEdge")
    static let ink = Color("Ink")
    static let ink2 = Color("Ink2")
    static let ink3 = Color("Ink3")
    static let cta = Color("Cta")
    static let onCta = Color("OnCta")
    static let needBg = Color("NeedBg")
    static let needInk = Color("NeedInk")
    static let line = Color("Line")

    static let bubbleRadius: CGFloat = 26

    static let minTarget: CGFloat = 44
}

extension View {
    /// Grouped list on the mist canvas (system bars stay Liquid Glass).
    func pfList() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.canvas)
    }

    /// Primary action: ink capsule (sage is reserved for highlights).
    func pfPrimaryButton() -> some View { buttonStyle(PFPrimaryButtonStyle()) }

    /// Secondary action next to a primary one: sunken capsule.
    func pfSecondaryButton() -> some View { buttonStyle(PFSecondaryButtonStyle()) }

    /// Borderless accent link under a primary action.
    func pfLinkButton() -> some View { buttonStyle(PFLinkButtonStyle()) }
}

/// Small rounded tile behind a row icon (rule, strict, bedtime...).
struct IconTile: View {
    let systemName: String
    @ScaledMetric(relativeTo: .body) private var size = 30

    var body: some View {
        Image(systemName: systemName)
            .font(.subheadline)
            .foregroundStyle(Color.accentColor)
            .frame(width: size, height: size)
            .background(Theme.accentSoft, in: .rect(cornerRadius: 9, style: .continuous))
            .accessibilityHidden(true)
    }
}
