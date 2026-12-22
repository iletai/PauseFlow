# PauseFlow 1.1.0 — Duet-language redesign handoff

**Status: decisions final (2026-12-22):** ink CTA with sage only for highlights, toggles, tags and links; warm paper canvas light and dark; proposed copy approved (see §8); the Breath Orb mark sits on the canvas with no enclosing circle. The gear stays as a hairline circle because it is a real control.

Baseline = `develop` ("Dawn Mist": mist canvas, sage accent, Breath Orb; `App/DesignSystem/Theme.swift`, `Colors.xcassets`, `docs/design/DESIGN.md`).
Renderer: OpenDesign MCP was not available in this session, so the frames are self-contained HTML rendered with headless Chrome at 402×874 @3x.

- Frames: `screens/<screen>.<p>.html`, PNGs `png/<screen>.<p>.png` (1206×2622), gallery `index.html`, matrix `states.md`.
- Generator: `~/orca/design-runs/duet-kit/pauseflow.py` + `kit.py`.
- Tokens: `tokens.css`. Contrast receipts: `contrast.txt` (all text pairs ≥ 4.5:1 light/dark on paper, bubble and sunken).

## 1. Language
Taken from Duet: paper canvas, borderless bubbles with radius 26, a calm 20 pt brief sentence, a centred timestamp, a thread label, inline status tags, a hairline circle only for the real gear control, an ink primary action, and a sparing accent.
PauseFlow keeps its own identity: the sage accent, the **Breath Orb** as the header mark (44 pt, directly on the canvas, no circle container) and as the signature on Pause Session, onboarding and the shield. It has no avatar (zero-account app) and no composer. The right header circle is the existing `gearshape` → Settings sheet. Single NavigationStack, no tab bar (unchanged).

## 2. Token diff (Colors.xcassets / Theme)
| Asset | Current light / dark | New light / dark | Note |
|---|---|---|---|
| Canvas | EAF1F2 / 0C1416 | F6F7F4 / 121513 | paper with a faint sage cast; dark is a warm green-black |
| Surface | F8FBFB / 162124 | EBEEE8 / 1E2320 | **role change**: rows and cards become grey bubbles |
| MistFill | D5E4E6 / 1F2E32 | E0E4DD / 282E2A | sunken: segmented track, secondary button, app tile |
| ink / ink-2 | system `.primary` / `.secondary` | **new assets** Ink 1B201D / EEF1EE, Ink2 56605A / AEB7B1, Ink3 5E6660 / 98A19B | system secondary is blue-grey and clashes with paper |
| AccentColor | 2F6B58 / 8CCBB0 | **unchanged** | links, tag labels, selection, toggles |
| AccentSoft | CFE6DB / 1E3A33 | D6E8DE / 1F3A32 | tag tiles, icon tiles |
| OnAccent, OrbCore, OrbEdge | — | unchanged | |
| **new** Cta / OnCta | — | 1B201D on F6F7F4 / EEF1EE on 121513 | primary buttons become ink (was sage glass) |
| **new** NeedBg / NeedInk | — | FBEFCB, 7A4F00 / 3A3016, F2C14E | strict, denied and error tags |
| **new** Line | — | DEE2DB / 2E3430 | hairline on circle buttons |
| Radius | rect 8/28, system list | bubble/list **26**, tag 10, circle 48, mark 44 (no container), plan row 22 | `.continuous` |
Type: system text styles with SF Pro. **New** brief = `.title3` regular for the Home sentence and onboarding bodies. Onboarding headlines use `.title` weight `.medium`. The countdown stays SF Pro Rounded light 96 (`@ScaledMetric`). The large "PauseFlow" title is removed from Home, replaced by the header mark plus timestamp.
Motion: unchanged (`docs/design/motion.md`). Breath cycle 4 s/6 s, countdown `numericText(countsDown: true)`. New: Home bubbles use stagger reveal (rise 12 pt, 80 ms), and the header orb does one slow cycle on appear. Reduce Motion gives a static orb at 0.93 and crossfades.

## 3. Components
1. `PFBubble` (+ `.brief`), 2. `PFStatusTag` (Label in a capsule; kinds needsYou / running / done / pro), 3. `PFThreadLabel`, 4. `PFHeaderBar` content row (spacer · 44 pt orb on the canvas · 48 pt hairline gear circle), with `.toolbar(.hidden)` on Home only because the row scrolls with content.
5. `pfPrimaryButton()`: keep the iOS 26 `.glassProminent` / fallback `.borderedProminent` path, change the tint to `Theme.cta`. `pfSecondaryButton()` becomes the sunken capsule or the borderless accent link.
6. `IconTile`: radius 9, 30 pt. `pfList()`: paper background, surface rows, radius 26.
7. Paywall plan rows: the restyled `SubscriptionStoreView(.picker)`, plus a separate Lifetime `ProductView` under a hairline. Rows wrap with no lineLimit (`paywall.p5`).
8. Shield (`ShieldConfiguration`): background colour = Canvas, icon = orb image, title/subtitle = Ink/Ink2, primary background = Cta with OnCta label, secondary label = accent. Slots only; Strict passes `secondaryButtonLabel: nil`.

## 4. Screens → code
| Frames | Code | Change |
|---|---|---|
| onboarding-welcome p2 p3(en) p5 p6 | Features/Onboarding | Orb hero, title, brief bubble, ink CTA |
| onboarding-permission p2–p6 | Onboarding | One neutral action and **no "Bỏ qua"** before the FamilyControls sheet (5.1.1(iv)). p4 = denied → System Settings |
| onboarding-apps p1–p6 | Onboarding | Selected-count tag plus grouped list of `Label(token)` rows |
| home p1 p2 p3 p4-denied p4-error p5 p6 | ContentView / Features/Home | Brief thread: "Đã tạm dừng 14 lần hôm nay" bubble, "Quy tắc đang bật" thread with rule tags, Strict toggle bubble, ink CTA "Bắt đầu tập trung nghiêm ngặt", link "Sửa ứng dụng bị chặn" |
| rule-editor p1–p6 | Features/RuleEditor | Sheet: glass capsules Huỷ / Xong, segmented pickers, bubble groups, Pro gate tag |
| pause-session p2–p6 | Features/PauseSession | Orb with countdown inside, brief question, reasons list, "Tiếp tục · 3 phút" enabled at 0 |
| shield p2 p3 p6 | Extensions/Shield* | Colours only |
| paywall p2 p3 p4-loading p4-failed p4-unavailable p5 p6 | StoreKit/PaywallView | Orb, title, plan rows, restore, legal links |
| settings p2 p3 p5 p6 | Features/Settings | Grouped list on paper, segmented Appearance |

## 5. Implementation order
1. Colour assets (new and changed) plus `Theme` additions; button tint. Build and check previews light and dark.
2. Components 1–4.
3. Home (all 4 states), then Pause Session, then Rule Editor.
4. Onboarding (keep the no-skip rule), then Paywall, then Settings/Help/About (Help and About follow the Settings list style; no new frames).
5. Shield colours last; it needs a device check because extensions do not render in previews.

## 6. Unverified / open
- Sample data: 14 / ~1 h 20 m (from SPEC), 38 / ~3 h 10 m (P3), the date, app names (SPEC examples, placeholder icons). The prices are the SPEC USD values (already in the catalog).
- New string approved, see §8. The vi duration format "~1 giờ 20 phút" depends on the formatter.
- The shield layout is approximated; the system controls placement and Dynamic Type `[unverified]`.
- The P5 frames simulate AX1 by scaling type 1.65×. SF Symbols are SVG stand-ins.
- The previous DESIGN.md rule "accent = primary action" is replaced: the primary action is ink, and sage is for selection, links and tags.

## 7. API notes (deployment target iOS 18.0, from project.yml)
- `.glassProminent` (iOS 26) is already behind `#available` in `pfPrimaryButton()`; only the tint changes. Header circles on iOS 18 use `.background(.ultraThinMaterial, in: .circle)`.
- `ConcentricRectangle` (iOS 26) → `RoundedRectangle(cornerRadius: 26, style: .continuous)`.

## 8. New strings (approved; add to Localizable.xcstrings, vi source + en)
| Key | vi | en | Where |
|---|---|---|---|
| pause.continueWithBreak %@ | Tiếp tục · %@ | Continue · %@ | Pause Session CTA; %@ = the existing rule.break.* value (3 phút / 3m) |
Every other visible string in the frames already exists in the catalog (home.*, rule.*, pause.*, paywall.*, settings.*, onboarding.*).
