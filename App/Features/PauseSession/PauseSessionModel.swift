import Foundation
import Observation

enum PauseReason: String, CaseIterable, Identifiable {
    case reply, lookup, bored

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .reply: "pause.reason.1"
        case .lookup: "pause.reason.2"
        case .bored: "pause.reason.3"
        }
    }
}

/// State of the in-app friction screen: a countdown plus an optional intention.
@MainActor
@Observable
final class PauseSessionModel {
    let totalSeconds: Int
    let requiresReason: Bool
    /// Strict Mode / bedtime: the session offers no way to continue.
    let isLocked: Bool
    private(set) var remaining: Int
    var reason: PauseReason?

    init(pauseSeconds: Int, requiresReason: Bool, isLocked: Bool) {
        totalSeconds = pauseSeconds
        remaining = pauseSeconds
        self.requiresReason = requiresReason
        self.isLocked = isLocked
    }

    var canContinue: Bool {
        !isLocked && remaining == 0 && (!requiresReason || reason != nil)
    }

    func tick() {
        if remaining > 0 { remaining -= 1 }
    }

    /// Counts down once per second until zero or cancellation.
    func run() async {
        while remaining > 0 {
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            tick()
        }
    }
}
