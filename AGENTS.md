# AGENTS.md

Single source of truth for AI coding agents (Claude Code, Codex, OpenCode, Cursor, Gemini CLI, Copilot). `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/`, and `.github/copilot-instructions.md` point here; edit this file only.

## What this app is

PauseFlow is a mindful app interceptor for iPhone (18-35 year olds who open TikTok/Instagram/YouTube on autopilot). Apps chosen with `FamilyActivityPicker` are shielded with Screen Time APIs; opening one shows the Dawn Mist shield, and "Pause First" leads to an in-app Pause Session (intention prompt + countdown) that unlocks a 2-5 minute break, after which the shield returns. 100% on-device, no account. Spec: `docs/product/SPEC.md`; design: `docs/design/`.

### Screen Time architecture

- `Shared/` is compiled into the app and the three extensions. Rules live in SwiftData (App Group container); every change writes a `PlannedRule` mirror + break state to the App Group `UserDefaults` (`ShieldPlanStore`), which the extensions read. App Group id: `APP_GROUP_ID` in each target's Info.plist.
- One named `ManagedSettingsStore` per rule (`ShieldController`). Break = shield lifted + a 15 min `DeviceActivity` schedule whose `warningTime` fires `intervalWillEndWarning` at break end (monitor extension re-shields); the app also re-shields on foreground.
- Shield -> app: a `ShieldActionDelegate` cannot open the app, so "Pause First" posts a local notification (and sets `pendingPauseRuleID`); tapping it, or opening the app, presents the Pause Session. [unverified on device]
- Free plan = 1 active rule; Strict Mode needs Pro (`PlanGate`).
- DEBUG-only launch args for the UI gallery: `-debugRoute`, `-debugSeedRule`, `-debugResetRules` (`DebugRoute.swift`).

## Architecture

- `App/` — SwiftUI app target.
  - `Features/<Name>/` — one folder per screen or feature.
  - `Infrastructure/` — configuration, logging, cross-cutting helpers.
  - `StoreKit/` — native StoreKit 2 (`--with storekit`).
- `Packages/` — local Swift packages (add to `project.yml` `packages:` + target `dependencies:`).
- Own libraries (navigation, update prompt, StoreKit): see skill `iletai-libs`.

## Build and test

| Intent | Command |
|---|---|
| Generate the project | `xcodegen generate` |
| Build | `xcodebuild -scheme PauseFlow-Dev -destination 'platform=iOS Simulator,name=iPhone 17' build` |
| Test | `xcodebuild -scheme PauseFlow-Dev -destination 'platform=iOS Simulator,name=iPhone 17' test` |
| Run on the owner's iPhone | `scripts/run-device.sh [dev|staging|prod]` (device name prefix `DEVICE`, default `Tài`) |
| Lint / format | `swiftlint --strict --quiet` · `swiftformat .` |

Heavy builds and screenshots run on GitHub Actions, not locally.

## Non-negotiables

- **Screens:** every app ships onboarding (first run, skippable, no login wall), settings, help/FAQ, about, and legal links (privacy policy + terms). Do not delete these screens.
- **Privacy policy in-app:** the policy must be reachable inside the app, not only in App Store Connect (Guideline 5.1.1(i)).
- **Purchases:** any restorable IAP or subscription needs a visible Restore Purchases action on the paywall and in Settings (Guideline 3.1.1). The paywall shows localized price, duration, renewal terms, and privacy/terms links (Guideline 3.1.2).
- **Accounts:** if the app supports account creation, Settings must offer in-app account deletion (Guideline 5.1.1(v)). Prefer guest access when the core function does not need an account.
- **Permissions:** request at the moment of use with a specific purpose string. A custom pre-permission screen has one button ("Continue"/"Next") and no cancel/close.
- **No placeholder content:** no Lorem Ipsum, "coming soon", dead links, or endless spinners in a submitted build (Guideline 2.1).
- **Accessibility:** Dynamic Type, VoiceOver labels on custom controls, 44×44 pt touch targets, contrast in light/dark/increase-contrast, Reduce Motion respected.
- **Localization:** all user-facing copy goes through `Localizable.xcstrings` (vi, en, es, de, ja, fr, pt-BR); outside of `Text`, use `AppLanguage.text(_:)` so the in-app language choice holds; permission strings through `InfoPlist.xcstrings`.
- **States:** every async screen has loading, empty, error, and offline states.

## Conventions

- iOS 18+, Swift 6 strict concurrency.
- `project.yml` is the source of truth; run `xcodegen generate` after editing it (`*.xcodeproj` is not committed).
- Environments Dev / Staging / Prod (Staging uses the Prod backend): schemes `PauseFlow-Dev`, `PauseFlow-Staging`, `PauseFlow`; configs `{Debug,Release}-{Dev,Staging,Prod}`; per-env values only in `Config/{Dev,Staging,Prod}.xcconfig` (+ `Backend-Prod.xcconfig`). Read the env via `AppConfiguration.environment`. Never add schemes/configs outside this set.
- Secrets only in `.env` (gitignored); non-secret fastlane values in `fastlane/.env.default` + `fastlane/.env.{dev,staging,prod}`.
- Build-time values: xcconfig variable → `project.yml` `info.properties` → `AppConfiguration`. Never `INFOPLIST_KEY_<custom>` (Xcode drops it).
- Log with `Log.<area>` (os.Logger), not `print`.
- Heavy builds/screenshots run on GitHub Actions, not locally.

## Release

Git Flow: `feature/*` → `develop` → `release/x.y.z` → `main` + annotated tag `x.y.z` (no `v`, never moved); `hotfix/x.y.z` from `main`; merge commits only; back-merge `main` into `develop` after every release. Push `develop` → Dev, `release/*`/`hotfix/*` → Staging, tag → Prod (never auto-submits). Build numbers are CI's; never edit them. Trigger table: README. Lanes come from `iletai/ios-shared` (`--env dev|staging|prod`). Workflows: `ci.yml`, `deploy-{dev,staging,prod}.yml`.
Release steps: skill `app-store-release`. Signing: skill `ios-cicd-signing`.
