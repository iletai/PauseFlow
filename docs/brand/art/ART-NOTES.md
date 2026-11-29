# ART-NOTES.md — PauseFlow brand artwork (Dawn Mist)

## Palette hexes used (all sourced from APP-DESIGN.md §2 / tokens.css — never invented)
Light: canvas `#EAF1F2`, surface `#F8FBFB`, mist-fill `#D5E4E6`, ink `#14262B`, ink-2 `#46606A`,
accent (sage) `#2F6B58`, accent-soft `#CFE6DB`, orb-core `#BFE0D3`, orb-edge `#8DBBC0`.
Dark: canvas `#0C1416`, surface `#162124`, mist-fill `#1F2E32`, ink-2 `#9FB6BB`,
accent `#8CCBB0`, orb-core `#3E6F63`, orb-edge `#2A4B52`.
Raw hex is used directly inside these SVGs only, per the charter's art-asset exception — every screen file still reads tokens only.

## Screenshot headline style (for compositing over screenshot-bg-*.svg at runtime)
SF Pro Display, semibold, centered, max 2 lines, placed inside the top ~28% reserved band.
Size ≈64–72px at 1290 width (scales with headline length), line-height ≈1.15, letter-spacing ≈-0.01em.
Ink colour: `#14262B` on the light backgrounds, `#E4EFF0` on `screenshot-bg-dark.svg`. No text is drawn inside the SVGs themselves — headlines are composited by the screenshot pipeline using strings.md's SPEC phrases only.

## App icon rationale (5 lines)
1. One Breath Orb, centered and dominant (≈54% of the 1024 canvas), so it still reads as a single calm circle at 60pt.
2. Two faint concentric sage rings echo the breathing-halo motif from the in-app signature element without adding visual noise.
3. Orb gradient (core → edge) and a soft upper-left highlight give it dimension without a drop shadow or outline.
4. Background is a vertical mist gradient (canvas → mist-fill) matching the app's calm, non-alerting tone — no purple/blue AI gradient, no gloss.
5. Fully opaque, no text, no rounded-corner mask baked in (iOS applies the icon mask at the system level).

## What each artwork file is for
- `app-icon.svg` — the iOS App Icon source (1024×1024, opaque, no mask baked in).
- `onboarding-1/2/3.svg` (+ `.dark` variants) — hero illustrations for the three onboarding steps (welcome / Screen Time permission / choose apps), transparent background, composited behind each screen's existing copy.
- `shield-icon.svg` (+ `.dark`) — the 120×120 orb mark used as `ShieldConfiguration`'s `UIImage` icon slot; flat enough to read on the system's blurred shield background in either appearance.
- `screenshot-bg-1..4.svg` + `screenshot-bg-dark.svg` — App Store screenshot backgrounds (1290×2796): four light hue/placement variants plus one dark variant, each reserving a clear top ~28% band for a headline and a clear lower band for the device frame mockup.
