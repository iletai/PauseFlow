import Foundation
import Testing
@testable import PauseFlow

struct PauseRequestCenterTests {
    private func makeStore() -> ShieldPlanStore {
        ShieldPlanStore(defaults: UserDefaults(suiteName: "pf.tests." + UUID().uuidString) ?? .standard)
    }

    /// The system delivers the tap on any thread; UIKit aborts unless the completion runs on the main one.
    @Test func notificationTapCompletesOnMainThread() async {
        let center = await PauseRequestCenter()
        let id = UUID()
        let onMain = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
            DispatchQueue.global().async {
                center.open(ruleID: id, store: makeStore()) { done.resume(returning: Thread.isMainThread) }
            }
        }
        #expect(onMain)
        #expect(await center.requestedRuleID == id)
    }

    @Test func unknownNotificationStillCompletes() async {
        let center = await PauseRequestCenter()
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            center.open(ruleID: nil, store: makeStore()) { done.resume() }
        }
        #expect(await center.requestedRuleID == nil)
    }
}
