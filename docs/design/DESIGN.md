# PauseFlow — app design decisions (layer on top of bound ios-native DESIGN.md)

> **1.1.0 update (Duet language)** supersedes the palette and component roles below: warm paper canvas (`#F6F7F4` / `#121513`), grey bubbles on `Surface`, ink (`Ink`/`Ink2`/`Ink3`) text, **primary action = ink capsule (`Cta`/`OnCta`)**, sage accent only for selection, toggles, tags and links, amber `NeedBg`/`NeedInk` for attention tags, hairline `Line`. Components live in `App/DesignSystem/PFComponents.swift`; full handoff: `docs/design/duet-handoff.md`. The "accent = primary action" rule below no longer applies.

Direction: **Dawn Mist**. Misty pale blue-teal canvas, one sage-green accent, a round "breathing" orb motif.
Mood: calm, unhurried, non-judgmental. References by category only (one sec = breath friction, Opal = bold stats, ScreenZen = quiet minimalism, Roots = soft nature). Copy none of them: no leaf, no flame, no gauge, no score, no streak, no gamification.
Anti-patterns rejected up front: purple-blue AI gradient, neon, glow cards, emoji, stat dashboards, guilt copy.

## 1. Seven Design DNA decisions
1. Palette roles: canvas = mist, surface = near-white mist, ink = deep teal-ink, accent = sage (primary action + selection ONLY), danger = system red (destructive only).
2. Type voice: SF Pro, system text styles only. The single hero number and the pause countdown use SF Pro Rounded (`.fontDesign(.rounded)`), weight light/semibold. No serif, no custom font.
3. Density: airy. Max one primary action per screen; grouped inset lists; rows 44+ pt.
4. Signature element: **the Breath Orb** — a soft circle (radial mist -> sage) that scales 0.86 <-> 1.00. Appears at: onboarding hero, Home hero, Pause Session, empty states, app icon.
5. Surfaces: content sits on flat mist; bars, sheets, tab/toolbars are Liquid Glass (system). No custom opaque bars, no drop-shadow cards.
6. Imagery: abstract only — concentric rings, orb, soft horizon bands. No people, no phones-in-hands, no stock.
7. Tone of copy: short, second person, present tense, no exclamation marks, no shame. (Copy itself comes only from strings.md.)

## 2. App token layer (paste AFTER the bound :root block; then var(--token) only)
```css
:root {
  --pf-canvas:        #EAF1F2;  /* grouped background */
  --pf-surface:       #F8FBFB;  /* list rows, panels */
  --pf-mist-fill:     #D5E4E6;  /* secondary fill, orb halo, track */
  --pf-ink:           #14262B;  /* primary label */
  --pf-ink-2:         #46606A;  /* secondary label */
  --pf-separator:     rgba(20,38,43,.14);
  --pf-accent:        #2F6B58;  /* sage; text-on-accent is white */
  --pf-on-accent:     #FFFFFF;
  --pf-accent-soft:   #CFE6DB;  /* selected row tint, accent-at-low-emphasis */
  --pf-danger:        #B3261E;
  --pf-orb-core:      #BFE0D3;
  --pf-orb-edge:      #8DBBC0;
}
:root[data-theme="dark"], .dark {
  --pf-canvas:        #0C1416;
  --pf-surface:       #162124;
  --pf-mist-fill:     #1F2E32;
  --pf-ink:           #E4EFF0;
  --pf-ink-2:         #9FB6BB;
  --pf-separator:     rgba(228,239,240,.16);
  --pf-accent:        #8CCBB0;
  --pf-on-accent:     #0C1416;
  --pf-accent-soft:   #1E3A33;
  --pf-danger:        #FF8A80;
  --pf-orb-core:      #3E6F63;
  --pf-orb-edge:      #2A4B52;
}
```
Measured contrast (WCAG): ink/canvas L 13.68, ink-2/canvas L 5.84, ink-2/surface L 6.42, accent/canvas L 5.46, on-accent/accent L 6.24, accent/surface L 6.00, danger/surface L 6.28; dark: ink/canvas 15.88, ink-2/canvas 8.77, ink-2/surface 7.74, accent/canvas 10.01, accent/surface 8.84, on-accent/accent 10.01, danger/surface 7.20.
Rule: orb colours and mist-fill are decoration, never carry text under 3:1. Accent covers <= 10 % of any viewport.

## 3. Type map (SwiftUI)
Large title `.largeTitle`; screen titles `.navigationTitle`; hero metric = `.system(size: 64, weight: .semibold, design: .rounded)` scaled via `@ScaledMetric` relative to `.largeTitle`; countdown = rounded 96 pt light; list rows `.body`; secondary `.subheadline` + `.secondary`; footers `.footnote`. Dynamic Type up to AX5: hero metric wraps to two lines, rows grow, no truncation.

## 4. Spacing / radius
Margins 16 (bound token). Section gap 35. Row min height 44. Orb sizes: hero 220, pause 260, empty 120, icon-scale n/a. Corners: use bound tokens + `ConcentricRectangle`; primary buttons `.buttonStyle(.glassProminent)` (iOS 26+; fallback `.borderedProminent` + `.buttonBorderShape(.capsule)`).

## 5. Motion (all in motion.md)
- Breath cycle: 4 s in, 6 s out, ease-in-out, orb scale 0.86 <-> 1.00 and halo opacity .5 <-> .9. Continuous only on Pause Session, onboarding hero, Home hero (Home hero: one slow cycle on appear, then rest).
- Countdown tick: `.contentTransition(.numericText(countsDown: true))`, 1 s.
- Reduce Motion: orb static at 0.93, halo static; crossfade 0.2 s between states; countdown still ticks (numeric swap without slide). No parallax anywhere.
- Haptics: `.sensoryFeedback(.success)` when pause completes, `.impact(weight: .light)` on Strict toggle, `.warning` on strict-lock denied.

## 6. Icons (SF Symbols only)
Home `pause.circle`, blocked apps `square.grid.2x2`, rule `slider.horizontal.3`, strict `lock`, bedtime `moon`, timer `timer`, permission `hourglass`, privacy `lock.shield`, help `questionmark.circle`, about `info.circle`, restore `arrow.clockwise`, close `xmark`, checkmark `checkmark`. No custom glyphs except the Breath Orb artwork.

## 7. Navigation
Single `NavigationStack` (BaseNavigationStack), no tab bar. Home large title "PauseFlow"; toolbar trailing `gearshape` -> Settings (sheet, `AppSheet`). Rule Editor = sheet (medium + large detents). Pause Session = full-screen cover. Paywall = sheet (onboarding step: full screen with close X). FamilyActivityPicker = system sheet (not designable, show as placeholder frame labelled only in states.md).

## 8. Platform limits (design must respect)
- Shield (ManagedSettings ShieldConfiguration) renders ONLY: icon image, title Label, subtitle Label, primary + secondary button label, primary button background colour, background blur style, background colour. NO countdown, NO text input, NO custom views, NO animation, NO links. Button taps handled by ShieldActionDelegate (close / defer); the extension cannot open the main app [unverified: notification route]. So the intention prompt + 10 s countdown lives in the in-app Pause Session screen; the Shield is the doorway.
- DeviceActivity schedules have a platform minimum interval; a 2-5 min break re-lock may need a threshold-event approach [unverified] — engineer to verify.
- FamilyActivityPicker is system UI; app can style only the surrounding screen.
- App names/icons of blocked apps render via `Label(token)` system views; never draw third-party logos.

## 9. Layout rule — no empty chrome strips
A bar may exist only if it carries content. A navigation band whose only occupant is one back chevron (or one label, or one divider) is a reject: it eats 44 pt of the first screenful and makes the screen look unfinished.

- Onboarding steps are forward-only unless the flow genuinely needs rewinding. They render no navbar at all.
- When a back affordance is required, it sits in the content flow, aligned to the same leading spine as the title — never inside a full-width glass band that holds nothing else.
- The first content block starts at `--chrome-status-h` + one section gap (`--space-6`). Never reserve `--chrome-nav-h` for a bar that is not rendered.
- A strip that holds a single control, a single line of meta, or a divider belongs to the group below it. Merge it; do not give it its own band.
- Pre-delivery scan: in every frame, list bands taller than 32 pt whose only content is one control or one label. Collapse or delete each one before the gate.

## 9. Token -> SwiftUI map (engineer)
| Design token | SwiftUI |
|---|---|
| --pf-canvas / --pf-surface | `Color("Canvas")` / `Color("Surface")` in Assets.xcassets (light+dark pairs from section 2); grouped lists use `.scrollContentBackground(.hidden)` + `.background(Color("Canvas"))` |
| --pf-ink / --pf-ink-2 | `.primary` / `.secondary` (do not hard-code; tune only if system contrast fails) |
| --pf-accent / --pf-on-accent | `AccentColor.colorset` light `#2F6B58`, dark `#8CCBB0`; `.tint(.accentColor)`; button label on accent uses `Color("OnAccent")` |
| --pf-danger | `.red` system |
| Breath Orb | `Circle().fill(RadialGradient(...orbCore->orbEdge))` + `.scaleEffect(breathing ? 1 : 0.86)`, `.animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value:)`; guard with `@Environment(\.accessibilityReduceMotion)` |
| Hero metric | `.font(.system(.largeTitle, design: .rounded, weight: .semibold))` |
| Countdown | `.font(.system(size: 96, weight: .light, design: .rounded)).contentTransition(.numericText(countsDown: true))`, `@ScaledMetric` |
| Primary button | `.buttonStyle(.glassProminent)` (iOS 26+) with fallback `.buttonStyle(.borderedProminent).buttonBorderShape(.capsule)`; availability check `if #available(iOS 26, *)` |
| Nav / sheets | `NavigationStack`, `.presentationDetents([.medium, .large])`, `.fullScreenCover` for Pause Session; bars are system glass, never custom |
| Segmented | `Picker(...).pickerStyle(.segmented)` |
| Intention rows | `List` single selection / `Button` rows, NOT custom chips |

## 10. Shield (ManagedSettingsUI ShieldConfiguration) spec
`ShieldConfiguration(backgroundBlurStyle: .systemUltraThinMaterial, backgroundColor: canvas(light/dark), icon: orb 120x120 UIImage (docs/brand/art/shield-icon.svg rasterised, template-friendly), title: .init(text: "Take a breath.", color: .label), subtitle: .init(text: "Why are you opening this right now?", color: .secondaryLabel), primaryButtonLabel: .init(text: "Close", color: onAccent), primaryButtonBackgroundColor: accent, secondaryButtonLabel: .init(text: "Pause First", color: accent))`.
Strict Mode variant: pass `secondaryButtonLabel: nil`.
API limits (hard): only icon, title, subtitle, two button labels, primary button colour, blur style, background colour. No countdown, no text field, no custom view, no animation, no link, no image beyond the icon slot. Buttons are handled by `ShieldActionDelegate` (`.close` / `.defer`); the delegate cannot open PauseFlow [unverified: only a local notification can bring the user into the app]. The intention prompt + 10 s countdown therefore live in the in-app Pause Session screen, the Shield is the doorway. Appearance (light/dark) follows the system; supply dynamic UIColors.
Risks for the engineer [unverified]: DeviceActivity schedule minimum interval vs 2-5 min break re-lock; FamilyActivityPicker selection tokens only (no app names readable by the host app, names/icons render via `Label(token)`).

## 11. Measured chrome (from bound design system)
Status 62 (island frames 402x874) / 47 (notch 390x844, no cutout); time x 57 (41 on notch); island 126 x 37.33 at y=11; home indicator 134 x 5 at 8; bottom safe 34. Frames in frames/screens use the shared `.status` block from assets/components.css.

## 12. Accessibility map
Dynamic Type through AX5 (P5 frames, wraps, no truncation); Reduce Motion: orb static at 0.93 scale, cross-fade 0.2 s; Increase Contrast: ink-2 -> ink, separators opaque; Bold Text honoured by system text styles; every icon-only button (gear, close X) has an accessibility label; VoiceOver order documented inside each P5 frame comment; tap targets >= 44.

## 13. API notes (newer than iOS 18 -> fallback)
`.buttonStyle(.glassProminent)` iOS 26 -> `.borderedProminent`; `ConcentricRectangle` iOS 26 -> `RoundedRectangle(cornerRadius:style:.continuous)`; `tabBarMinimizeBehavior` n/a (no tab bar); Liquid Glass bars are automatic when built with Xcode 27. Forbidden APIs list applies (NavigationView, foregroundColor, cornerRadius, tabItem, etc.).

## 14. App icon brief (Icon Composer)
Master: docs/brand/app-icon.svg (1024, opaque, no text, no mask). Rationale: one Breath Orb with two faint rings on a mist gradient = "one calm circle", reads at 60 pt as a sage orb on pale mist. Icon Composer layers: background mist gradient, rings (secondary layer), orb (primary layer, liquid-glass specular on). Dark appearance: use the dark palette (canvas #0C1416, orb core #3E6F63 / edge #2A4B52); tinted: monochrome orb. Known weakness: light icon on a light home screen has low edge contrast, consider darker background stop (open question).
Accent for AccentColor.colorset: light #2F6B58, dark #8CCBB0.

## 15. Paywall spec (StoreKit 2)
- Auto-renewable tiers (Weekly $2.99 with 3-day free trial, Annual $29.99 Best Value) are rendered by `SubscriptionStoreView(groupID:)` with `.subscriptionStoreControlStyle(.picker)` / marketing content = Breath Orb + "Unlock Unlimited Apps"; `.subscriptionStorePolicyDestination` for Privacy Policy / Terms of Use; `.storeButton(.visible, for: .restorePurchases)`.
- Lifetime $49.99 is a non-consumable and is NOT listed by SubscriptionStoreView: render it as a separate `ProductView(id:)` row (custom `ProductViewStyle`) directly under the store view, separated by a hairline (as in frames/screens/paywall.p2). Selecting it switches the CTA to "Get Lifetime Access"; purchase via `Product.purchase()`; entitlement via `Transaction.currentEntitlements`.
- Close X is a toolbar glass button (`ToolbarItem(.cancellationAction)`), required in the onboarding paywall.
