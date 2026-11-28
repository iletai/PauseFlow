import FamilyControls
import Foundation
import Observation

/// Screen Time (FamilyControls) authorization. Cannot be exercised on the simulator.
@MainActor
@Observable
final class ScreenTimeAccess {
    enum Status { case notDetermined, approved, denied }

    private(set) var status: Status = .notDetermined

    init() {
        refresh()
    }

    func refresh() {
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved: status = .approved
        case .denied: status = .denied
        default: status = .notDetermined
        }
    }

    /// Shows the system prompt when needed. Returns true when access is granted.
    @discardableResult
    func request() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            Log.app.error("Screen Time authorization failed: \(error.localizedDescription)")
        }
        refresh()
        return status == .approved
    }
}
