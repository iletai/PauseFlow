import SwiftUI
import UIKit

// A dropdown that breathes out: the page opens from its button in a growing circle, every line has a small orb,
// and the chosen orb sends slow rings across its bubble.

@MainActor
enum DropdownLook {
    static let width: CGFloat = 266
    static let inset = EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10)
    static let unfold = Animation.timingCurve(0.3, 0.9, 0.35, 1, duration: 0.55)
    static var scrim: Color { Theme.canvas.opacity(0.78) }
    static var close: String { AppLanguage.text("pause.close") }
    static func tick() { UISelectionFeedbackGenerator().selectionChanged() }
}

/// What the closed dropdown shows in a row.
struct DropdownPill: View {
    let text: String
    let isOpen: Bool

    var body: some View {
        HStack(spacing: 7) {
            Text(text).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.6)
            Image(systemName: "chevron.down").font(.caption2.weight(.semibold)).foregroundStyle(Theme.ink2).rotationEffect(.degrees(isOpen ? 180 : 0))
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Theme.mistFill, in: .capsule)
        .overlay { Capsule().strokeBorder(Theme.orbEdge, lineWidth: isOpen ? 1.5 : 0) }
        .frame(minHeight: Theme.minTarget)
        .contentShape(.rect)
        // One word never breaks in two; the open panel shows it at full size.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

struct DropdownFrame: ViewModifier {
    let isIn: Bool
    let opensDown: Bool
    let pointer: CGFloat
    let isStill: Bool

    func body(content: Content) -> some View {
        // A spoken bubble: the corner next to its button is the tight one.
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: Theme.bubbleRadius, bottomLeadingRadius: Theme.bubbleRadius,
            bottomTrailingRadius: opensDown ? Theme.bubbleRadius : 8, topTrailingRadius: opensDown ? 8 : Theme.bubbleRadius, style: .continuous
        )
        content
            .background(Theme.canvas)
            .clipShape(shape)
            .overlay { shape.stroke(Theme.line, lineWidth: 1).allowsHitTesting(false) }
            .compositingGroup()
            .shadow(color: .black.opacity(0.14), radius: 26, y: 12)
            .mask {
                GeometryReader { page in
                    let reach = 2.3 * hypot(page.size.width, page.size.height)
                    Circle()
                        .frame(width: reach, height: reach)
                        .blur(radius: isStill ? 0 : 18)
                        .scaleEffect(isIn || isStill ? 1 : 0.02)
                        .position(x: pointer, y: opensDown ? 0 : page.size.height)
                }
                .padding(-60)
            }
            .opacity(isIn ? 1 : 0)
    }
}

struct DropdownLine: View {
    let item: DropdownItem
    let index: Int
    let isOn: Bool
    let isLast: Bool
    let isIn: Bool
    let isStill: Bool

    var body: some View {
        HStack(spacing: 13) {
            SmallOrb(item: item, isOn: isOn)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).font(.body.weight(isOn ? .semibold : .regular)).foregroundStyle(item.isDestructive ? Color.red : Theme.ink)
                if let detail = item.detail { Text(detail).font(.footnote).foregroundStyle(Theme.ink2) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 4)
            if isOn { Image(systemName: "checkmark").font(.subheadline.weight(.semibold)).foregroundStyle(Color.accentColor).padding(.trailing, 6) }
        }
        .padding(.horizontal, 9).padding(.vertical, 7)
        .background { if isOn { breath } }
    }

    /// Rings going out from the orb, the way the pause breathes.
    private var breath: some View {
        Theme.accentSoft
            .overlay(alignment: .leading) {
                ZStack {
                    ForEach(1..<5, id: \.self) { ring in
                        Circle().stroke(Theme.orbEdge.opacity(0.62 - Double(ring) * 0.12), lineWidth: 1.5)
                            .frame(width: 34 + CGFloat(ring) * 46, height: 34 + CGFloat(ring) * 46)
                            .scaleEffect(isIn || isStill ? 1 : 0.3)
                            .animation(isStill ? nil : .easeOut(duration: 1.4).delay(0.12 * Double(ring)), value: isIn)
                    }
                }
                .frame(width: 0).offset(x: 26)
            }
            .clipShape(.rect(cornerRadius: 18, style: .continuous))
    }
}

private struct SmallOrb: View {
    let item: DropdownItem
    let isOn: Bool

    var body: some View {
        ZStack {
            if isOn {
                Circle().fill(RadialGradient(colors: [Theme.orbCore, Theme.orbEdge], center: UnitPoint(x: 0.36, y: 0.32), startRadius: 0, endRadius: 27))
            } else {
                Circle().fill(Theme.surface)
            }
            Circle().strokeBorder(isOn ? Theme.orbEdge.opacity(0.5) : Theme.line, lineWidth: 1)
            Group {
                if let badge = item.badge {
                    Text(verbatim: badge).font(.system(size: 15, weight: .semibold))
                } else if let symbol = item.symbol {
                    Image(systemName: symbol).font(.system(size: 14, weight: .medium))
                }
            }
            .foregroundStyle(isOn ? Color.accentColor : Theme.ink)
        }
        .frame(width: 34, height: 34)
        .accessibilityHidden(true)
    }
}

struct DropdownLineStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background { if configuration.isPressed { RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.surface) } }
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
