# screens.md — screen -> code map
Frames: PNG references at docs/design/screens/<screen>.<p>.png (1206x2622 for 402x874; 1170x2532 for the 390x844 notch frames, all *.p3 except none hybrid). Editable HTML in docs/design/frames/screens/. Galleries: frames/index-a.html, frames/index-b.html.
| Screen | Feature folder | Route | Frames |
|---|---|---|---|
| onboarding-welcome / permission / apps | App/Features/Onboarding/ | root flow (RootView) | onboarding-welcome p2 p3 p5 p6; onboarding-permission p1-p6; onboarding-apps p1-p6 |
| home | App/ContentView + App/Features/Home/ | root of BaseNavigationStack | home p1 p2 p3 p4-loading p4-error p4-denied p5 p6 |
| rule-editor | App/Features/RuleEditor/ | AppSheet.ruleEditor (detents medium/large) | rule-editor p1-p6 |
| pause-session | App/Features/PauseSession/ | AppCover.pauseSession | pause-session p2-p6 (p1 n/a) |
| shield | Extensions/ShieldConfiguration + ShieldAction | system | shield p2 p3(strict) p6 |
| paywall | App/StoreKit/PaywallView | AppSheet.paywall, onboarding step with close X | paywall p2 p3 p4-loading p4-failed p4-unavailable p5 p6 |
| settings | App/Features/Settings/SettingsView | AppSheet.settings | settings p2-p6 |
| help | App/Features/Help/HelpView | AppRoute.help (push) | help p2 p3 p5 p6 |
| about | App/Features/Settings/AboutView | AppRoute.about (push) | about p2 p3 p5 p6 |
No tab bar (no MainTab).

## Gap table (known defects, NOT accepted)
| # | Where | Defect | Needed |
|---|---|---|---|
| G1 (FIXED run D) | home.* | Nav area is drawn as a solid near-white band with shadow; iOS shows a transparent bar over canvas at scroll top (glass appears on scroll) | build with system toolbar, ignore the band |
| G2 (mostly fixed; presenting label still partly covered; status/island inserted in export) | rule-editor.*, settings.* | Presenting screen's nav bar sits un-dimmed above the sheet scrim and the scrim colour is grey, not a system dim | system sheet handles it; frame is illustrative only |
| G3 (FIXED: 3 frames) | home.p4 | loading / error / denied collapsed into one frame | confirm reading; engineer builds three states from comment |
| G4 (FIXED run D) | art/app-icon.svg | pale icon on pale background: low edge contrast on light wallpapers; rings vanish at 60 pt | optionally darken background stop |
| G5 | strings | 2 placeholder app-category labels used in p3 density frames (proposed) | product sign-off |
| G6 | shield | system limits mean intention prompt + countdown are not in the Shield | accepted design decision, see DESIGN.md section 10 |
| G7 | onboarding-apps.p5, onboarding-permission.p4 | AX5 frames scale less than a real AX5 (rows/icons misaligned vertically); denied state uses a red hourglass tile (danger hue) | verify with real Dynamic Type in SwiftUI previews |
Note: P6 frames of paywall/settings/help/about were light in the OpenDesign output; fixed in the exported copy (see handoff.json postRunEdits).
