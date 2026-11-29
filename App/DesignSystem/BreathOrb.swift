import SwiftUI

/// The Breath Orb: radial mist -> sage circle that scales 0.86 <-> 1.00 (4 s in, 6 s out).
struct BreathOrb: View {
    enum Motion {
        case continuous  // onboarding hero, pause session
        case once        // Home hero: one slow cycle, then rest
        case still
    }

    let size: CGFloat
    var motion: Motion = .still

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    private var animates: Bool { !reduceMotion && motion != .still }
    private var scale: CGFloat {
        if !animates { return reduceMotion ? 0.93 : 1 }
        return expanded ? 1 : 0.86
    }

    var body: some View {
        Circle()
            .fill(RadialGradient(
                colors: [Theme.orbCore, Theme.orbEdge],
                center: UnitPoint(x: 0.36, y: 0.32),
                startRadius: 0,
                endRadius: size * 0.78
            ))
            .overlay(Circle().strokeBorder(Theme.orbEdge.opacity(0.5), lineWidth: 1))
            .frame(width: size, height: size)
            .scaleEffect(scale)
            .opacity(animates ? (expanded ? 1 : 0.8) : 1)
            .accessibilityHidden(true)
            .task(id: animates) {
                guard animates else { return }
                expanded = false
                switch motion {
                case .continuous:
                    withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { expanded = true }
                case .once:
                    withAnimation(.easeInOut(duration: 4)) { expanded = true }
                case .still:
                    break
                }
            }
    }
}

#Preview {
    BreathOrb(size: 220, motion: .continuous)
        .padding()
        .background(Theme.canvas)
}
