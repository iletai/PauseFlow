# motion.md — PauseFlow batch A

Per APP-DESIGN.md §5. Easing `cubic-bezier(.2,.8,.2,1)` unless noted. All durations are
the mock's documentation of what SwiftUI should do — the HTML frames are static.

## Animation table

| # | Trigger | Property | From → To | SwiftUI | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|---|
| 1 | Onboarding Welcome appears | orb scale + halo opacity | 0.86→1.00 scale, .5→.9 opacity, continuous | `.animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: breathing)` (4s in / 6s out, two-phase) | 0 | yes, cancels on navigation | none | orb holds static scale 0.93, halo static opacity .7; no loop |
| 2 | Home appears | orb scale + halo opacity | 0.86→1.00, one cycle only, then rest at 1.00 | same curve, `repeatCount(1)` then settle | 0 | yes | none | orb renders static at rest pose (no cycle) |
| 3 | Pause Session appears / persists | orb scale + halo opacity | 0.86↔1.00, continuous while screen is visible | `.repeatForever(autoreverses: true)` | 0 | cancels on dismiss | none | orb static at scale 0.93; countdown still ticks (see #4) |
| 4 | Pause Session countdown tick | numeral swap | N → N-1, 1 s cadence | `.contentTransition(.numericText(countsDown: true))` | 0 | no (countdown is not pausable) | none | numeral swap without slide (`.numericText` honors Reduce Motion by itself — no translation, still readable) |
| 5 | Pause completes (countdown reaches 0, reason confirmed) | — | Pause Session → dismiss to host app | `.sensoryFeedback(.success, trigger: completed)` | 0 | n/a | `.success` | haptic suppressed if System Haptics is off; no visual-only substitute needed |
| 6 | Strict Mode toggle (Rule Editor) | toggle knob | off → on | `.sensoryFeedback(.impact(weight: .light), trigger: strict)` + default `Toggle` animation | 0 | yes | `.impact(weight: .light)` | toggle still animates colour/position per system default (not a custom animation) |
| 7 | Strict-lock denied (user taps a disabled control while Strict Mode blocks it) | — | shake/deny cue on the locked row | `.sensoryFeedback(.warning, trigger: deniedAttempt)` | 0 | n/a | `.warning` | haptic only, no visual shake (avoids motion under Reduce Motion) |
| 8 | Rule Editor sheet presents/dismisses | sheet position | off-screen → medium/large detent | system sheet transition | 0 | yes (drag to dismiss) | none | system already cross-fades instead of sliding when Reduce Motion is on |
| 9 | Segmented control selection (Pause duration / Break timer) | selected pill | slides to new segment | system `Picker(.segmented)` default | 0 | yes | none | system default already respects Reduce Motion |
| 10 | Button press (all primary/secondary buttons) | scale + opacity | 1.0→0.97 scale, 1.0→0.85 opacity | `.buttonStyle` press animation | 0 | yes | none | same (scale/opacity, not translation — allowed under Reduce Motion) |
| 11 | Pause Session → Shield hand-off (ShieldActionDelegate "Pause First") | — | Shield dismisses, Pause Session presents | platform-owned transition; the Shield itself has **no animation API** (ManagedSettings limit) | 0 | n/a | none | n/a — shield cannot animate by platform constraint |

## Haptics map

| Event | `SensoryFeedback` |
|---|---|
| Pause countdown completes | `.success` |
| Strict Mode toggled on/off | `.impact(weight: .light)` |
| Action blocked by Strict Mode / bedtime window | `.warning` |

No haptic on: scroll, segmented-control taps, list-row taps, sheet presentation — reserved
for meaningful state changes only, per APP-DESIGN.md §5.


---
# Batch B (paywall)

# motion-b.md — Batch B (Paywall, Settings, Help, About)

Shares the global motion law in APP-DESIGN.md §5 (durations, easing, Reduce Motion
policy). This file adds the rows specific to Batch B. Haptics use
`.sensoryFeedback`; Reduce Motion fallback is mandatory on every row.

## Paywall

| Trigger | Property | From → To | SwiftUI animation | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|
| Sheet/cover presents | translateY, opacity | 100% → 0, 0 → 1 | `.sheet` / `navigationTransition` default present, 400ms `--motion-slow`, `--ease-standard` | 0 | yes (dismiss gesture) | none | crossfade 0.2s, no slide |
| Tier row tap (selection change) | border-color, background | unselected → selected (`--accent-soft`), radio fill scales in | `.smooth(duration: 0.25)` | 0 | yes | `.selection` | background/border swap instantly, no scale |
| CTA label swap (Lifetime selected ↔ not) | text | "Start 3-Day Free Trial" ↔ "Get Lifetime Access" | `.contentTransition(.opacity)` | 0 | yes | none | instant swap, no cross-dissolve |
| CTA tap → purchase processing | CTA content | label → `ProgressView` | `.smooth(duration: 0.2)`, CTA disabled for duration | 0 | no (StoreKit sheet owns the transaction) | `.impact(weight: .light)` on tap | spinner still shown, no scale-in |
| Purchase completes | CTA content, sheet | `ProgressView` → dismiss | 400ms `--motion-slow` dismiss | 0 | no | `.success` | crossfade dismiss, no slide |
| Purchase fails | tier area → `ContentUnavailableView` | opacity crossfade | `.smooth(duration: 0.25)` | 0 | yes (Try Again) | `.warning` | instant swap |
| Close (xmark) tap | sheet | dismiss | 400ms `--motion-slow` | 0 | yes | none | crossfade, no slide |

## Settings

| Trigger | Property | From → To | SwiftUI animation | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|
| Sheet presents/dismisses (Done) | translateY | 100% → 0 / reverse | `.sheet` default, 400ms | 0 | yes | none | crossfade 0.2s |
| Appearance segment change | selection pill position | prior segment → new segment | `.smooth(duration: 0.25)` | 0 | yes | `.selection` | instant swap, no slide |
| Row tap (push to Help/About, external link) | — (destination owns its own transition) | — | `NavigationStack` push, 400ms | 0 | yes (swipe back) | none | crossfade 0.2s |

## Help / About

| Trigger | Property | From → To | SwiftUI animation | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|
| Push from Settings | translateX | 100% → 0 | `NavigationStack` default push, 400ms `--ease-standard` | 0 | yes (interactive back swipe) | none | crossfade 0.2s, no slide |
| FAQ disclosure row tap | height, caret rotation, opacity | collapsed → expanded | `.smooth(duration: 0.25)` on height/opacity, `.easeInOut(duration: 0.2)` on caret rotation | 0 | yes | `.impact(weight: .light)` | expand/collapse without height animation — content appears/disappears directly, caret still rotates (rotation is not parallax) |
| Acknowledgments row tap (About) | height, chevron rotation | collapsed → expanded | `.smooth(duration: 0.25)` | 0 | yes | `.impact(weight: .light)` | same as FAQ row above |

Reduce Motion policy (restated from APP-DESIGN.md §5): no parallax anywhere;
scale/slide transitions collapse to a 0.2s crossfade; numeric/content swaps still
occur, just without the sliding transition. Haptics are unaffected by Reduce Motion.
