# 05 — Release checklist & tech debt (step 2)

## Before every release build

- [ ] `godot --headless --import` then unit tests: `-- --unit` → `fails=0`
- [ ] Autotest: `--fixed-fps 60 ... -- --autotest` → `DONE fails=0`
- [ ] Screenshots in `en` and `ar` reviewed (`-- --shots <dir> --lang en|ar`); every `[perf]` line says `OK`
- [ ] `application/config/version` bumped in `project.godot` (and Android version code in the export preset)
- [ ] All new text has both `en` and `ar` in `assets/i18n/strings.csv` (unit test checks this)
- [ ] Save schema changed? Bump `SaveData.VERSION` and add a migration + test in `tools/unit_tests.gd`

## Google Play Billing

- [x] Plugin installed at `addons/GodotGooglePlayBilling/` (v3.3.0, built from source) and enabled
- [ ] Export: Gradle build ON, Internet + Vibrate permissions, final package name
- [ ] Play Console products `charges_5`, `charges_15`, `charges_40` exist, are **active**, type consumable
- [ ] Internal testing track: a license tester buys each pack → charges arrive once
- [ ] Test card "Slow test card, approves after a few minutes" → shows *pending*, charges arrive later (also after app restart)
- [ ] Test card "declines" → error toast, no charges
- [ ] Kill the app right after paying → reopen → charges delivered (restore on start)

## Signing & upload (Play Console)

- [ ] Godot → Export → Android: *Install Android Build Template* once, Gradle build ON, format **AAB**
- [ ] Keystore → Release = `forestflyer-upload.jks`, user `upload` (kept outside Git; Godot saves it in `.godot/export_credentials.cfg`)
- [ ] Export with **Export With Debug OFF** → `build/ForestFlyer.aab`
- [ ] Play Console → app → *Play App Signing* on (Google keeps the app key; our key is only the upload key)
- [ ] A release build without the billing plugin shows the store as unavailable (never the test store)

## Build on GitHub Actions

`.github/workflows/android-release.yml` builds the signed AAB on every push to `main` (and on tags `v*`, which also make a GitHub release).
It installs Godot, the export templates and the Android SDK (the billing plugin is committed in `addons/`), runs the unit tests, then exports and verifies the signature.
Needs three repository secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`.
Download the AAB from the run's *Artifacts*.

## Refunds (what Google allows)

- Players can ask Google for a refund in the first 48 hours; Google decides and the developer cannot turn this off.
- After 48 hours refunds are the developer's choice (Order management in Play Console).
- Charges are credited locally, so a refunded purchase keeps its charges. To take them back later we would need a server reading the Voided Purchases API.

## Device checks (mid-range phone)

- [ ] 60 fps in all three worlds on Medium; Auto quality lowers if not
- [ ] 120 fps option on a 120 Hz phone
- [ ] Notch / gesture bar: nothing hidden (safe area)
- [ ] Home button during flight → paused on return; Back button closes panels, pauses, then quits from Home
- [ ] Arabic: every screen right-to-left, no clipped text

## Rollback plan

- Play Console → Release → halt the staged rollout, or promote the previous release again.
- Saves are forward-compatible only: a build must never lower `SaveData.VERSION`.
- Purchases are consumed and credited locally; tokens are kept (last 50) so a re-sent purchase is never credited twice.

## Tech debt (later)

| Priority | Item | Why |
|---|---|---|
| High | Server-side purchase verification (optional) | Today purchases are trusted on device. Fine for a small game; add a backend if fraud appears. |
| Medium | Real audio files (`.ogg`) instead of synthesized tones | Better feel; `Sfx.play()` is the only place to change. |
| Medium | Autopilot loses gate levels | Expected (gates are hard), but a smarter bot could measure gate balance automatically. |
| Medium | Wind/bat tuning from real players | Numbers come from the design doc, not playtests yet. |
| Low | `Panels` is a large static class | Split into one file per panel if it keeps growing. |
| Low | Icons drawn in code | Fine and light; swap for an SVG atlas if an artist joins. |
| Low | Cloud save (Play Games) | Progress is device-local only. |
