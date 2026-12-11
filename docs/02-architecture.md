# 02 · Architecture Decisions

Stack (kept from step 1): Godot 4.8, GDScript, Mobile renderer, Android target, no backend.

---

# ADR-001: Billing through an adapter over the official Godot Google Play Billing plugin

**Status:** Accepted · **Date:** 2026-12-11 · **Deciders:** owner

## Context
We sell three consumable packs. The official plugin (`godot-sdk-integrations/godot-google-play-billing`,
v3, `BillingClient` class) was checked against its source: it has `start_connection`, `query_product_details`,
`query_purchases`, `purchase`, `consume_purchase` and the signals `connected`, `connect_error`,
`query_product_details_response`, `query_purchases_response`, `on_purchase_updated` and
`consume_purchase_response`. Prices are in `product_details[].one_time_purchase_offer_details_list[0].formatted_price`.
The plugin is not installed yet, and it only runs on a real Android device.

## Decision
A `Store` autoload owns the purchase flow (catalog, crediting, de-duplication, UI signals). It talks
to a **backend** with a small interface:
- `PlayBackend` wraps `BillingClient`. It is created only when the plugin's `BillingClient` class exists
  *and* the Android singleton is present.
- `TestBackend` is used everywhere else (editor, desktop, automatic tests). It simulates success,
  cancel, pending→completed, error and restore.

Crediting rule: grant charges **only** when the purchase state is PURCHASED, then call `consume_purchase`.
A token is never granted twice (it is stored in `save.store.tokens`). PENDING purchases are remembered and
shown as "waiting for payment". On every start and resume we run `query_purchases`, so anything paid but
not yet consumed is delivered (restore).

## Options Considered
### A: Adapter + test backend (chosen)
| Dimension | Assessment |
|---|---|
| Complexity | Medium |
| Cost | Free |
| Testability | High (every outcome tested on desktop) |
| Plugin upgrades | One file to change |
**Pros:** the game runs and is fully testable before the plugin is added; billing code is isolated.
**Cons:** one more layer.

### B: Call the plugin directly from the UI
**Pros:** less code. **Cons:** cannot be tested off-device; billing logic would be spread across screens.

### C: Third-party store SDK (RevenueCat and similar)
**Pros:** server-side receipt checks. **Cons:** an account, a fee above a revenue threshold, no official Godot 4 support.

## Consequences
- Easier: adding products (one table), testing, switching plugin versions.
- Harder: nothing significant.
- Revisit: server-side verification if fraud appears.

## Action Items
1. [x] Read the plugin API from its source.
2. [ ] Implement `Store`, `PlayBackend` and `TestBackend`, plus the Store and Revive screens.
3. [ ] Owner: install the plugin from AssetLib and enable it (see the README).

---

# ADR-002: Localization with Godot's CSV translations, English by default, RTL for Arabic

**Status:** Accepted

## Context
Step 1 had Arabic text written in the code. The game needs English (default) and Arabic, and Arabic needs a mirrored layout.

## Decision
- Every string has a key (`MENU_PLAY`) in `assets/i18n/strings.csv` with `en` and `ar` columns. Godot imports
  the CSV into `.translation` files, which are registered in `project.godot`.
- In code: `tr("MENU_PLAY")` or `tr("HUD_DIST").format({...})`.
- `Game.set_language(code)` calls `TranslationServer.set_locale`, sets the UI root's `layout_direction`
  (RTL for `ar`), and rebuilds the open screen.
- The font (Baloo Bhaijaan 2) covers both Latin and Arabic.
- First launch picks Arabic if the phone's language is Arabic, otherwise English.

## Options Considered
| Option | Pros | Cons |
|---|---|---|
| **CSV + TranslationServer (chosen)** | built in, editable in a spreadsheet, plural/format support | a reimport after editing |
| PO/gettext files | standard translator tooling | heavier for two languages |
| Custom dictionary | simple | reinvents the engine |

## Consequences
A test checks that every key has both languages. Screens are rebuilt when the language changes.

---

# ADR-003: Local versioned JSON save with migration (no server)

**Status:** Accepted

## Decision
Keep `user://save.json` (atomic write). Add `"version": 2` and a `migrate()` step that adds `daily`, `store`,
`stats` and the new settings keys. Unknown keys are ignored and missing keys get defaults.

## Trade-off
Cloud save is not included. Uninstalling the game loses progress unless Android Auto Backup restores it
(Godot's Android export allows backup by default, so a reinstall on the same Google account usually restores it).

---

# ADR-004: Frame rate: 60 fps by default, optional 120, adaptive quality

**Status:** Accepted

## Context
The target is mid-range phones. 120 Hz screens are common, but rendering at 120 fps doubles GPU work and drains the battery.

## Decision
- `Engine.max_fps` follows the setting (60 or 120); V-Sync stays on.
- **Adaptive quality** (on by default): if the average frame time stays above the budget for 4 s, drop one quality level and show a small toast. The game never raises quality automatically.
- All gameplay uses `delta`, so speed is the same at 30, 60 or 120 fps (this was verified in step 1 with a fixed-fps test).
- Budget work: MultiMesh for trees, rocks and cacti; merged vertex-color meshes; at most one shadowed light; shadow distance tied to quality; particles scaled by quality.

## Options Considered
| Option | Pros | Cons |
|---|---|---|
| Fixed 60 (step 1) | predictable | wastes 120 Hz screens |
| **60 / 120 option + adaptive (chosen)** | smooth where possible, safe on weaker phones | one more setting |
| Uncapped | max smoothness | heat and battery drain |

---

# ADR-005: Data-driven worlds with hazard hooks

**Status:** Accepted

## Decision
`WorldDef` subclasses describe the palette, terrain kit (`pine`, `snow_pine`, `mesa`, `cactus`...), monster style,
village style and hazards. `LevelDef` adds `is_gate` (levels 5 and 10) with tougher numbers. Hazards are separate
nodes (`WindHazard`, `BatSwarm`) that a world creates in `setup_hazards()` and removes in `clear_hazards()`.
A new world is a new data file plus one line in `worlds.gd`. A new hazard is one new script.

## Consequences
Forest code stays untouched by the snow and desert features; each hazard can be tested on its own.
