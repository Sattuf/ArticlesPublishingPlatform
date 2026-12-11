# 00 · Plan: Forest Flyer, Step 2

## Goal
Turn the playable Forest prototype (step 1) into a publish-ready Android game: three worlds,
a working store with Google Play Billing, a daily reward, English as the default language
(Arabic as an option), and a professional, consistent layout.

## Users
Casual mobile players (8+), phones from mid-range up. Arabic- and English-speaking.

## MVP (this step)
1. **World 2 · Snowy Mountains**: wind gusts push the flyer sideways (announced 1.5 s ahead
   with blowing-snow streaks and a HUD wind arrow); snow-capped pines, ice cliffs, yetis.
2. **World 3 · Desert Canyons**: mesas and rock pillars replace trees, cacti near the ground,
   **bats** hunt in the middle band (9 to 27 m), sand monsters on the ground.
3. **Difficulty curve with gate levels**: levels 5 and 10 of every world are *gate levels*:
   longer flight, more storms, faster drain, more monsters. They are built to be passed with
   rescue charges. A **Revive** offer appears during the fall ("Use 1 charge to continue").
4. **Store** (Google Play Billing, official Godot plugin): consumables 5 / 15 / 40 charges.
   Handles success, cancel, pending, error, restore of unconsumed purchases, and duplicate
   tokens. Without the plugin (desktop or editor) a **test store** simulates every outcome.
5. **Daily reward**: a 7-day calendar of free charges, with a streak that resets after a missed day.
6. **Languages**: English (default) and Arabic. The language can be switched in Settings; the layout
   mirrors to right-to-left for Arabic. Every string comes from one translation table.
7. **Performance**: 60 fps by default, with a "120 fps" option on high-refresh phones and adaptive
   quality (drops a quality level if the frame rate stays low).
8. **Visual pass**: better flyer model (proportions, goggles, gloves, layered feathers), more tree
   variety, per-world villages (wooden village, snow huts, adobe village), vector icons.
9. **Layout pass**: one spacing scale, one type scale, safe areas, and these screens: Home → World map →
   Level, Store, Daily reward, Settings, Pause, Result, Revive.

## Nice to have (later)
Rewarded ads, cloud save, leaderboards, real music and sound files, more worlds, server-side receipt checks.

## Out of scope
Ads SDK, accounts, any backend server.

## Decisions taken (defaults; change them if you disagree)
| Topic | Default |
|---|---|
| Gate levels | Hard but **never impossible for free players**: free charges come from crystals, wins and the daily reward. Google Play allows paid progress, but "pay or stop" walls cause bad reviews and refunds. Charges are the intended key; buying is the fast way to get them. |
| Prices | 5 charges ≈ $0.99 · 15 ≈ $1.99 · 40 ≈ $3.99 ("Best value"). Prices are set in Play Console; the game shows the localized price returned by Google. |
| Product IDs | `charges_5`, `charges_15`, `charges_40` (these must match Play Console exactly). |
| Daily reward | Day 1: 1, Day 2: 1, Day 3: 2, Day 4: 1, Day 5: 2, Day 6: 2, Day 7: 4 charges. |
| Starting charges | 3 |
| Package name | `com.forestflyer.game` (placeholder; choose before the first upload, it can never change). |

## Risks
- **Billing without a server**: purchases are checked on the device only. This is acceptable for low-price
  consumables; a server check can be added later.
- **The plugin API version**: the code targets the current official plugin (v3, `BillingClient`).
  It is isolated behind one adapter file, so a version change touches only that file.
- **Device clock cheating on the daily reward**: low impact (local, small rewards), so accepted.
- **Repository rename**: blocked from this session. The owner renames it in GitHub Settings.
