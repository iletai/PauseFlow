import SwiftUI

// The app's own dropdown: a button and a panel that opens over the page next to it. How it is drawn is in DropdownLook.swift.

/// One line of a dropdown.
struct DropdownItem: Identifiable {
    let id: String
    let title: String
    var detail: String?
    /// A letter on the tile in front, for languages.
    var badge: String?
    var symbol: String?
    var isDestructive = false
    let pick: () -> Void
}

/// The dropdown that is open on a page. Whatever is presented by itself (the tabs, a sheet) has its own, from `dropdownHost()`.
@MainActor
@Observable
final class DropdownCenter {
    struct Open: Identifiable {
        let id: UUID
        let title: String
        let anchor: CGRect
        var selected: String?
        var items: [DropdownItem] = []
    }

    private(set) var open: Open?
    /// False while the panel folds away.
    private(set) var isIn = false

    func show(_ next: Open) {
        isIn = false
        open = next
    }

    func unfold(_ animation: Animation) { withAnimation(animation) { isIn = true } }

    func close() {
        guard let id = open?.id else { return }
        withAnimation(.easeIn(duration: 0.14)) { isIn = false }
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            if open?.id == id { open = nil }
        }
    }
}

/// Where the panel goes: under its button when it fits there, over it when there is more room, never past the edges.
struct DropdownPlace: Equatable {
    static let margin: CGFloat = 14
    static let gap: CGFloat = 8

    let frame: CGRect
    let opensDown: Bool

    init(anchor: CGRect, page: CGSize, ideal: CGSize) {
        let width = min(ideal.width, page.width - 2 * Self.margin)
        let wanted = anchor.midX > page.width / 2 ? anchor.maxX - width : anchor.minX
        let below = page.height - Self.margin - anchor.maxY - Self.gap
        let above = anchor.minY - Self.gap - Self.margin
        opensDown = below >= ideal.height || below >= above
        let height = max(min(ideal.height, opensDown ? below : above), 1)
        frame = CGRect(
            x: min(max(wanted, Self.margin), page.width - Self.margin - width),
            y: opensDown ? anchor.maxY + Self.gap : anchor.minY - Self.gap - height,
            width: width, height: height
        )
    }
}

/// Opens a dropdown. `title` and `value` are what VoiceOver reads; the label is only drawn.
struct DropdownButton<Label: View>: View {
    private final class Spot { var frame = CGRect.zero }

    @Environment(DropdownCenter.self) private var center: DropdownCenter?
    let title: String
    var value = ""
    var selected: String?
    let items: () -> [DropdownItem]
    @ViewBuilder let label: (_ isOpen: Bool) -> Label
    @State private var id = UUID()
    @State private var spot = Spot()
    @AccessibilityFocusState private var isFocused: Bool

    private var isOpen: Bool { center?.open?.id == id }

    var body: some View {
        Button {
            DropdownLook.tick()
            center?.show(.init(id: id, title: title, anchor: spot.frame, selected: selected, items: items()))
        } label: {
            label(isOpen && center?.isIn == true)
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { [spot] in spot.frame = $0 }
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityFocused($isFocused)
        .onChange(of: isOpen) { if !isOpen { isFocused = true } }
    }
}

/// One value out of a few: the pill in a settings row, and the lines to choose from.
struct DropdownPicker<Value: Hashable>: View {
    struct Option {
        let value: Value
        let title: String
        var detail: String?
        var badge: String?
        var symbol: String?
    }

    let title: String
    @Binding var selection: Value
    let options: [Option]

    var body: some View {
        let current = options.first { $0.value == selection }?.title ?? ""
        DropdownButton(title: title, value: current, selected: "\(selection)", items: { lines }, label: { DropdownPill(text: current, isOpen: $0) })
            .buttonStyle(.plain)
    }

    private var lines: [DropdownItem] {
        options.map { option in
            DropdownItem(id: "\(option.value)", title: option.title, detail: option.detail, badge: option.badge, symbol: option.symbol) { selection = option.value }
        }
    }
}

extension View {
    /// Lets the dropdowns inside open over everything on this page.
    func dropdownHost() -> some View { modifier(DropdownHost()) }
}

private struct DropdownHost: ViewModifier {
    @State private var center = DropdownCenter()

    func body(content: Content) -> some View {
        content
            .accessibilityHidden(center.open != nil)
            .overlay {
                if let open = center.open {
                    GeometryReader { page in
                        ZStack(alignment: .topLeading) {
                            Button(action: center.close) { DropdownLook.scrim.opacity(center.isIn ? 1 : 0).ignoresSafeArea() }
                                .buttonStyle(.plain)
                                .accessibilityLabel(DropdownLook.close)
                                .accessibilityIdentifier("dropdown.close")
                                .accessibilitySortPriority(-1)
                            DropdownPanel(open: open, page: page.size, origin: page.frame(in: .global).origin).id(open.id)
                        }
                    }
                }
            }
            .environment(center)
    }
}

private struct DropdownPanel: View {
    @Environment(DropdownCenter.self) private var center
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var width = DropdownLook.width
    let open: DropdownCenter.Open
    let page: CGSize
    let origin: CGPoint
    @State private var height: CGFloat = 0
    @AccessibilityFocusState private var focused: String?

    var body: some View {
        let place = DropdownPlace(anchor: open.anchor.offsetBy(dx: -origin.x, dy: -origin.y), page: page, ideal: CGSize(width: width, height: height))
        ScrollViewReader { reader in
            ScrollView {
                lines.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: height) { if let selected = open.selected, place.frame.height < height { reader.scrollTo(selected, anchor: .center) } }
        }
        .frame(width: place.frame.width, height: place.frame.height)
        .modifier(DropdownFrame(isIn: center.isIn, opensDown: place.opensDown, pointer: open.anchor.midX - origin.x - place.frame.minX, isStill: reduceMotion))
        .offset(x: place.frame.minX, y: place.frame.minY)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(open.title)
        .accessibilityIdentifier("dropdown.panel")
        .accessibilityAction(.escape) { center.close() }
        .task {
            center.unfold(reduceMotion ? .easeOut(duration: 0.15) : DropdownLook.unfold)
            try? await Task.sleep(for: .milliseconds(350))
            focused = open.selected ?? open.items.first?.id
        }
    }

    private var lines: some View {
        VStack(spacing: 0) {
            ForEach(Array(open.items.enumerated()), id: \.element.id) { index, item in
                let isOn = item.id == open.selected
                Button {
                    DropdownLook.tick()
                    item.pick()
                    center.close()
                } label: {
                    DropdownLine(item: item, index: index, isOn: isOn, isLast: index == open.items.count - 1, isIn: center.isIn, isStill: reduceMotion)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(DropdownLineStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([item.title, item.detail].compactMap(\.self).joined(separator: ", "))
                .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
                .accessibilityFocused($focused, equals: item.id)
                .accessibilityIdentifier("option.\(item.id)")
                .id(item.id)
            }
        }
        .padding(DropdownLook.inset)
    }
}
