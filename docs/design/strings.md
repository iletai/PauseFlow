# strings.md — the ONLY visible copy (en). Anything else rendered is a defect.
Tags: [SPEC] verbatim from SPEC.md · [SCAFFOLD] existing key in Localizable.xcstrings · [proposed] missing, needs owner sign-off · [system] rendered by iOS, not by us.
Sample user data (app names) uses the SPEC examples: TikTok, Instagram, YouTube — rendered as `Label` system tokens, no third-party logos (draw a neutral rounded-square placeholder with SF Symbol `app.dashed`).

## Onboarding
| key | text | tag |
|---|---|---|
| onboarding.skip | Skip | SCAFFOLD |
| onboarding.continue | Continue | SCAFFOLD |
| onboarding.getStarted | Get Started | SCAFFOLD |
| onboarding.title.1 | Private, on-device, no account | proposed (from SPEC "Private, zero-account, 100% on-device") |
| onboarding.body.1 | 100% on-device. Zero account required. | proposed (from SPEC one-liner) |
| onboarding.title.2 | Allow Screen Time access | proposed |
| onboarding.body.2 | PauseFlow uses Apple Screen Time to pause the apps you choose. Nothing leaves your iPhone. | proposed |
| onboarding.allow | Allow Screen Time Access | proposed |
| onboarding.title.3 | Choose 3–5 apps | proposed (SPEC: pick 3–5 distracting apps) |
| onboarding.body.3 | Pick the apps you open on autopilot. | proposed |
| onboarding.chooseApps | Choose Apps | proposed |
| onboarding.selected | 3 apps selected | proposed (count is sample) |
| onboarding.apps.error.title | Couldn't open your app list | [copy: proposed] added for the FamilyActivityPicker failure path (batch A), pattern matches home.error.title |
| onboarding.apps.error.body | Something interrupted the app picker. Try again. | [copy: proposed] added for batch A, P4 |
| onboarding.apps.error.action | Try Again | [copy: proposed] added for batch A, reuses home.error.action wording |

| onboarding.apps.genericLabel.1 | Social Media App | [copy: proposed] generic placeholder Label used only in P3 dense density tests (4th/5th slot), standing in for a real FamilyActivityPicker-selected app without inventing a specific brand |
| onboarding.apps.genericLabel.2 | Video Sharing App | [copy: proposed] generic placeholder Label, same rule as above |

## Home
| key | text | tag |
|---|---|---|
| home.navigationTitle | PauseFlow | SCAFFOLD |
| home.hero.title | Paused 14 times today | SPEC |
| home.hero.subtitle | ~1h 20m saved | SPEC |
| home.rules.header | Active rules | SPEC ("Active rules list") |
| home.rule.summary | Pause 10s · Break 3m | proposed (SPEC: Pause duration 10s, Break timer 3m) |
| home.strict | Strict Mode | SPEC |
| home.editApps | Edit Blocked Apps | SPEC |
| home.startStrict | Start Strict Focus | SPEC |
| home.empty.title | No apps paused yet | proposed |
| home.empty.body | Choose apps to pause before you open them. | proposed |
| home.empty.action | Choose Apps | proposed |
| home.loading | (system ProgressView only, no text) | — |
| home.error.title | Couldn't load your rules | proposed |
| home.error.action | Try Again | proposed |
| home.denied.title | Screen Time access is off | proposed |
| home.denied.body | PauseFlow needs Screen Time access to pause apps. | proposed |
| home.denied.action | System Settings | SCAFFOLD (settings.systemSettings) |

## Rule Editor
| key | text | tag |
|---|---|---|
| rule.title | Rule | proposed |
| rule.apps | Blocked apps | proposed |
| rule.pauseDuration | Pause duration | SPEC |
| rule.pause.10 / .15 | 10s / 15s | SPEC |
| rule.intention | Intention prompt | SPEC |
| rule.breakTimer | Break timer | SPEC |
| rule.break.2 / .3 / .5 | 2m / 3m / 5m | SPEC |
| rule.strict | Strict Mode | SPEC |
| rule.bedtime | Bedtime window | SPEC ("bedtime strict window") |
| rule.bedtime.value | After 10 PM | SPEC (example "after 10 PM") |
| rule.done | Done | SCAFFOLD (settings.done) |
| rule.cancel | Cancel | proposed (system) |
| rule.gate.title | Unlock Unlimited Apps | SPEC |
| rule.gate.body | The free plan includes 1 active rule. | proposed |

## Pause Session (in-app friction screen)
| key | text | tag |
|---|---|---|
| pause.title | Take a breath. | SPEC |
| pause.subtitle | Why are you opening this right now? | SPEC |
| pause.countdown | 10 | sample number (rounded numeral) |
| pause.reason.1 | Reply to a message | proposed (research example) |
| pause.reason.2 | Look something up | proposed |
| pause.reason.3 | Just bored | proposed |
| pause.continue | Continue | SCAFFOLD |
| pause.close | Close | proposed |
| pause.break | 3m | SPEC |
| pause.strict.locked | Strict Mode is on | proposed |

## System Shield (ShieldConfiguration — only these slots exist)
| slot | text | tag |
|---|---|---|
| title | Take a breath. | SPEC |
| subtitle | Why are you opening this right now? | SPEC |
| primaryButton | Close | proposed |
| secondaryButton | Pause First | proposed |
| icon | Breath Orb template image 120x120 | design asset |
Strict Mode variant: secondaryButton = nil (no skip), subtitle unchanged.

## Paywall
| key | text | tag |
|---|---|---|
| paywall.title | Unlock Unlimited Apps | SPEC |
| paywall.weekly | Weekly | SPEC |
| paywall.weekly.price | $2.99 | SPEC |
| paywall.weekly.trial | 3-day free trial | SPEC |
| paywall.annual | Annual | SPEC |
| paywall.annual.price | $29.99 | SPEC |
| paywall.annual.badge | Best Value | SPEC |
| paywall.lifetime | Lifetime | SPEC |
| paywall.lifetime.price | $49.99 | SPEC |
| paywall.cta.trial | Start 3-Day Free Trial | SPEC |
| paywall.cta.lifetime | Get Lifetime Access | SPEC |
| paywall.close | (xmark, accessibility label "Close") | system |
| paywall.restore | Restore Purchases | SCAFFOLD |
| paywall.privacy | Privacy Policy | SCAFFOLD |
| paywall.terms | Terms of Use | SCAFFOLD |
| paywall.unavailable | Purchases are not enabled in this build. | SCAFFOLD |
| paywall.loading | (ProgressView only) | — |
| paywall.error.title | Plans couldn't load | proposed |
| paywall.error.action | Try Again | proposed |

## Settings (all SCAFFOLD, verbatim)
Settings (title) · Done · Appearance (System / Light / Dark) · Purchases · View Plans · Restore Purchases · Manage Subscription · Support · Help & FAQ · Contact Support · Rate the App · Share the App · Legal · Privacy Policy · Terms of Use · About · System Settings.

## Help (SCAFFOLD verbatim)
Help · Frequently Asked Questions · Q1 How do I get started? / A1 "Open the main screen and follow the prompts. You can revisit this guide in Settings." · Q2 Where is my data stored? / A2 "Data is stored on your device. See the privacy policy for details." · Q3 How do I change the appearance? / A3 "Open Settings and choose Appearance." · Q4 How do I request a refund? / A4 "App Store purchases are handled by Apple. Use the Request a Refund link below." · Contact · Email Support · Support Website · Request a Refund · Legal · Privacy Policy · Terms of Use.

## About (SCAFFOLD verbatim)
About · Version · Legal · Privacy Policy · Terms of Use · Acknowledgments · "Built with Apple SwiftUI and SF Symbols." Version value: render "1.0 (1)" as sample data. App name "PauseFlow".

## Marketing (screenshots)
Headlines use SPEC phrases only: "Take a breath." · "Paused 14 times today" · "Private, zero-account, 100% on-device" · "Unlock Unlimited Apps". Subtitles: none beyond SPEC.
