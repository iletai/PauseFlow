import CoreGraphics
import Foundation
import Testing
@testable import PauseFlow

@MainActor
struct LanguageTests {
    @Test func thePhonesFirstKnownLanguageWins() {
        #expect(AppLanguage.best(for: ["pt-PT", "en-US"]) == .pt)
        #expect(AppLanguage.best(for: ["ko-KR", "ja-JP", "en-US"]) == .ja)
        #expect(AppLanguage.best(for: ["ko-KR"]) == .en)
    }

    @Test func aChoiceAppliesAtOnceAndCanBeTakenBack() {
        defer { AppLanguage.choose(.system) }
        for (language, word) in [(AppLanguage.ja, "アプリ"), (.de, "ausgewählt"), (.pt, "escolhidos"), (.vi, "ứng dụng")] {
            AppLanguage.choose(language)
            #expect(AppLanguage.chosen == language)
            #expect(AppLanguage.inUse == language)
            #expect(AppLanguage.text("onboarding.selected \(12)").contains(word), "\(language)")
        }
        AppLanguage.choose(.es)
        #expect(AppLanguage.text("onboarding.selected \(1)") == "1 app elegida")
        #expect(AppGroup.defaults.string(forKey: "appLanguage") == "es")  // what the shield reads
        AppLanguage.choose(.system)
        #expect(AppLanguage.chosen == .system)
        #expect(AppGroup.defaults.string(forKey: "appLanguage") == nil)
    }

    @Test func dropdownStaysOnThePage() {
        let page = CGSize(width: 390, height: 760)
        let under = DropdownPlace(anchor: CGRect(x: 280, y: 200, width: 90, height: 44), page: page, ideal: CGSize(width: 270, height: 420))
        #expect(under.opensDown && under.frame.minY == 252 && under.frame.maxX == 370)
        let over = DropdownPlace(anchor: CGRect(x: 280, y: 600, width: 90, height: 44), page: page, ideal: CGSize(width: 270, height: 420))
        #expect(!over.opensDown && over.frame.maxY == 592 && over.frame.minY >= DropdownPlace.margin)
        let large = DropdownPlace(anchor: CGRect(x: 20, y: 300, width: 90, height: 44), page: page, ideal: CGSize(width: 600, height: 2000))
        #expect(large.frame.minX == DropdownPlace.margin && large.frame.maxY <= page.height - DropdownPlace.margin)
    }
}
