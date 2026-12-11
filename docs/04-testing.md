# 04 · Test Plan

All tests run in Godot itself. Commands:
- `godot --headless -s tools/unit_tests.gd`: fast logic tests (no rendering)
- `godot --headless --fixed-fps 60 res://scenes/main.tscn -- --autotest`: plays the real game
- `godot --rendering-method mobile res://scenes/main.tscn -- --shots <dir> [--lang ar]`: screenshots and performance

## Pyramid
| Layer | Count | What |
|---|---|---|
| Unit (`tools/unit_tests.gd`) | ~40 checks | pure logic: Daily, Store crediting, save migration, level numbers, translations |
| Integration (`--autotest`) | ~25 checks | real scenes: flight, hazards, revive, store screen, language switch |
| Visual / performance (`--shots`) | 14 screens × 2 languages | layout review, draw-call budget per world and quality |

## Unit tests (business-critical first)
**Store crediting (TestBackend)**
1. A successful purchase of `charges_15` adds +15 and stores the token.
2. The same token delivered again (restore or duplicate) adds nothing.
3. Cancel: no charges change and the `purchase_cancelled` signal fires.
4. Pending: no charges change, `pending` contains the id; when it later completes, +N exactly once.
5. Error code: the `purchase_failed` signal fires with a message key; no charges change.
6. Restore with 2 unconsumed purchases: both credited once, and consume is called for both.
7. The token list is capped at 50 and the newest tokens are kept.

**Daily reward** (the date is injected)
8. First claim: streak 1, +1.
9. Claiming twice on the same day: refused.
10. Consecutive days 1→7: rewards 1,1,2,1,2,2,4; day 8 wraps back to streak 1.
11. A skipped day: streak resets to 1.
12. A month boundary (Jan 31 → Feb 1) counts as consecutive, and Dec 31 → Jan 1 too.

**Save migration**
13. A v1 file (from step 1) loads: stars, best scores and charges are kept, and `daily`, `store` and `stats` are added. Version becomes 2.
14. A corrupted file falls back to the defaults without crashing.
15. Unknown keys are ignored.

**Level numbers**
16. Gate levels (4 and 9) have a longer distance, faster drain and more storms than levels 3 and 5.
17. World offsets: snow is harder than forest at the same index, and desert harder than snow.
18. Storms never exceed 12.

**Translations**
19. Every key has non-empty `en` and `ar` values.
20. Every `tr("KEY")` used in `src/` exists in the CSV (scanned by regex).
21. Placeholders `{x}` match between `en` and `ar`.

## Integration tests (autotest)
22. Forest level 1 with the autopilot: win and stars saved.
23. Snow level 1: at least one gust happens, `runner.wind` is non-zero during the gust, and the warning fires ≥ 1 s before the force starts.
24. Desert level 1: bats spawn only while the player is in the 9–27 m band; a bat hit costs energy; above 27 m there are no dives.
25. Desert level 1 tree collision uses mesa pillars (a forced collision costs 15).
26. Revive with charges: the fall becomes PLAY again, −1 charge, energy ≥ 65.
27. Revive with 0 charges: the Store opens and the game stays paused; a test purchase then revives.
28. Revive timeout: the fall cinematic plays, then the Result screen.
29. The Store screen in test mode: buy, cancel and pending all show the correct message.
30. Switching the language to Arabic and back: the UI root direction flips, and no screen shows a raw KEY.
31. Pause on focus-out during PLAY.
32. Orb pickup test (kept from step 1).

## Visual and performance
- Screens: Home, World map ×3, Level intro (gate), HUD ×3 worlds, wind warning, bats, Revive, Result with
  a gift, Store, Daily, Settings, Pause, each in **English and Arabic**.
- Performance line `[perf] world=… quality=… draw_calls=…`: **budget ≤ 150 on Low, ≤ 250 on Medium/High**.
  The test fails if it is over budget.
- The screenshot pass is reviewed by eye for text overflow, overlap, alignment and safe areas.

## Not automated (needs a real device)
- Real Google Play purchases (license testers in internal testing, see step 4).
- Real frame rate and heat on a mid-range phone.
- Haptics and notch/safe area on real hardware.

## Exit criteria for step 2
All unit and integration checks pass, the performance budget is met for all worlds and quality levels, and the
screenshots are reviewed in both languages with no layout defects.
