# Patch proposal — `ios-native` skill

Reason: a frame shipped with an empty 44 pt navigation band holding only a back
chevron. It read as dead space above the title and pushed the first content block
down. The skill has chrome metrics but no rule against a bar that carries nothing.

Paste the block below into the `ios-native` skill (Integration → Skills → `ios-native`
→ edit), under §5 "Chrome and metrics". Everything else in the skill stays as is.

---

## 5a. No empty chrome strips

A bar may exist only if it carries content. A navigation band whose only occupant is
one back chevron, one label, or one divider is a reject: it costs 44 pt of the first
screenful and makes the screen look unfinished.

- **Onboarding is forward-only by default.** Welcome → pick → permission renders no
  navbar. Do not add a back chevron "for symmetry".
- **Back lives in the content flow** when a step must be reversible: leading, on the
  same spine as the title, as a 44 pt target — never inside a full-width glass band
  that holds nothing else.
- **Never reserve `--chrome-nav-h` for a bar that is not rendered.** The first content
  block starts at `--chrome-status-h` + one section gap (`--space-6`).
- **One-control bands get merged, not styled.** A strip holding a single control, a
  single line of meta, or a divider belongs to the group below it.
- **Pre-delivery scan.** In every frame, list bands taller than 32 pt whose only
  content is one control or one label. Collapse or delete each one before the gate;
  record the removal in the frame's caption so the reviewer sees it was deliberate.

Failure mode this prevents: a tall empty band reads as a missing component, not as
breathing room. Breathing room is a margin token, not a rendered surface with a glass
rim and a shadow on it.
