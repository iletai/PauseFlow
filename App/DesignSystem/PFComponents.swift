import SwiftUI

// MARK: Buttons

struct PFPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.onCta)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Theme.cta, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .contentShape(.capsule)
    }
}

struct PFSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(minHeight: 48)
            .background(Theme.mistFill, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .contentShape(.capsule)
    }
}

struct PFLinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.accentColor)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: Theme.minTarget)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect)
    }
}

/// Real control in a hairline circle (the Home gear).
struct PFCircleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3)
            .foregroundStyle(Theme.ink)
            .frame(width: 48, height: 48)
            .background(Theme.canvas, in: .circle)
            .overlay(Circle().strokeBorder(Theme.line, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.circle)
    }
}

// MARK: Thread components

extension View {
    /// Borderless grey bubble; `brief` leaves a right margin so it reads as a spoken sentence.
    func pfBubble(brief: Bool = false) -> some View {
        padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.bubbleRadius, style: .continuous))
            .padding(.trailing, brief ? 28 : 0)
    }

    /// Stagger reveal: rises 12 pt, 80 ms per index. Reduce Motion: appears at once.
    func pfReveal(_ index: Int) -> some View { modifier(PFReveal(index: index)) }
}

private struct PFReveal: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 12)
            .onAppear {
                withAnimation(.easeOut(duration: 0.35).delay(Double(index) * 0.08)) { shown = true }
            }
    }
}

/// Inline status: icon tile + label in a sunken capsule. `needsYou` is the amber "attention" kind.
struct PFStatusTag: View {
    enum Kind { case needsYou, running, done, pro }

    let title: LocalizedStringKey
    let systemImage: String
    var kind = Kind.running

    private var tile: (bg: Color, fg: Color) {
        kind == .needsYou ? (Theme.needBg, Theme.needInk) : (Theme.accentSoft, Color.accentColor)
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.footnote.weight(.medium))
                .foregroundStyle(tile.fg)
                .frame(width: 26, height: 26)
                .background(tile.bg, in: .rect(cornerRadius: 10, style: .continuous))
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(kind == .needsYou ? Theme.ink : Color.accentColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(4)
        .padding(.trailing, 8)
        .background(Theme.mistFill, in: .rect(cornerRadius: 14, style: .continuous))
    }
}

/// Small thread heading, e.g. "Active rules".
struct PFThreadLabel: View {
    let title: LocalizedStringKey
    var systemImage = "checkmark"

    var body: some View {
        Label {
            Text(title).font(.subheadline).foregroundStyle(Theme.ink2)
        } icon: {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.ink2)
        }
        .accessibilityAddTraits(.isHeader)
    }
}

/// Home/Paywall header row: the Breath Orb mark straight on the canvas, an optional trailing control.
struct PFHeaderBar<Trailing: View>: View {
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ZStack {
            BreathOrb(size: 44, motion: .once)
            HStack {
                Spacer()
                trailing
            }
        }
        .frame(minHeight: 48)
    }
}

/// Icon in a soft accent tile (30 pt, radius 9) before the title; used by Settings and rule rows.
struct PFTileLabelStyle: LabelStyle {
    @ScaledMetric(relativeTo: .body) private var size = 30

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.icon
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
                .frame(width: size, height: size)
                .background(Theme.accentSoft, in: .rect(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            configuration.title
        }
    }
}

extension LabelStyle where Self == PFTileLabelStyle {
    static var pfTile: PFTileLabelStyle { PFTileLabelStyle() }
}
