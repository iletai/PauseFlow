# Open questions (copy and product) — status after user review 2026-11-28 — nothing here was invented silently; every item is tagged [proposed] in strings.md
1. Onboarding copy (titles/bodies for welcome, Screen Time, Choose Apps) and buttons "Allow Screen Time Access", "Choose Apps", "3 apps selected": SPEC gives only value keyphrases.
2. Home empty / error / denied strings (home.empty.*, home.error.*, home.denied.*), and the label "Rule" (title in editor).
3. Rule editor: "Blocked apps", "Cancel", gate body "The free plan includes 1 active rule.".
4. Pause Session reasons ("Reply to a message", "Look something up", "Just bored"), "Close", "Strict Mode is on".
5. Shield buttons: primary "Close", secondary "Pause First" (title/subtitle are SPEC).
6. Paywall error copy "Plans couldn't load", "Try Again".
7. FAQ answers are generic scaffold text (help.answer.1-4): need PauseFlow-specific answers (what Strict Mode does, how to remove a block).
8. Vietnamese (vi) strings: SPEC is English only; vi catalog needs a source.
9. Platform: how the Pause Session is reached from the Shield (notification route [unverified]) and the DeviceActivity minimum interval for the 2-5 min break [unverified].
10. Lifetime ($49.99) is a non-consumable: SubscriptionStoreView cannot list it, confirm separate ProductView row.
11. The OpenDesign agent proposed a patch to the ios-native skill (docs/design/qa/rejected-proposals/RULE-PATCH-ios-native.md); not applied, user decision.

## Status
- Items 1-7: RESOLVED, "draft accepted" by the user (English draft copy in strings.md stands; tags in strings.md stay [proposed] until the xcstrings keys are created).
- Item 8 (Vietnamese): left to the engineer.
- Item 9 (Shield -> app route, DeviceActivity minimum interval): stays [unverified] for the engineer.
- Item 10: RESOLVED, Lifetime is a separate ProductView row under SubscriptionStoreView (DESIGN.md section 15).
- Item 11 (skill patch): NOT applied by user decision; kept in qa/rejected-proposals/.
