# 03 · System Design

## 1. Requirements
**Functional:** 3 worlds × 10 levels; gate levels 5 and 10; revive with a charge; store with 3 consumables;
daily reward with a streak; English and Arabic; settings (quality, 60/120 fps, adaptive, sound, music,
vibration, language); local save.
**Non-functional:** 60 fps on mid-range phones (budget ≤ 250 draw calls on Medium); store flows that never
lose or double-credit a purchase; no network needed to play; safe areas respected; all touch targets ≥ 48 dp
(88 px at the 720 px base width).
**Constraints:** solo owner and beginner, so the code must stay readable; no server.

## 2. Components
```mermaid
flowchart LR
  subgraph Autoloads
    SaveData[(SaveData\nsave.json v2)]
    Game[Game\ntheme · quality · fps · language]
    Sfx[Sfx]
    Store[Store\ncatalog · credit · dedupe]
    Daily[Daily\nstreak · claim]
  end
  Store -->|backend| PB[PlayBackend\nBillingClient plugin]
  Store -->|backend| TB[TestBackend\ndesktop/tests]
  Main --> GameWorld
  Main --> UiRoot
  GameWorld --> Forest & Village & Orbs & Storms & Monsters & Flyer & SkyEnv
  GameWorld -->|world.setup_hazards| Wind[WindHazard] & Bats[BatSwarm]
  UiRoot --> Home & WorldMap & Hud & Store_UI[StoreScreen] & DailyUI[DailyPopup] & Revive & Result & Pause & Settings
  Store_UI --> Store
  Revive --> GameWorld
  Revive -.no charges.-> Store_UI
  Daily --> SaveData
  Store --> SaveData
  GameWorld --> SaveData
```

## 3. Purchase flow
```mermaid
sequenceDiagram
  participant UI as StoreScreen
  participant S as Store
  participant B as Backend (Play/Test)
  participant G as Google Play
  Note over S,B: app start / resume
  S->>B: start_connection()
  B->>G: connect
  G-->>B: connected
  S->>B: query_product_details([charges_5,15,40])
  B-->>S: prices (formatted_price)
  S->>B: query_purchases()  (restore)
  B-->>S: owned purchases → credit_if_new → consume
  UI->>S: buy("charges_15")
  S->>B: purchase(id)
  G-->>B: on_purchase_updated
  alt OK + PURCHASED
    S->>S: token not credited? → +15 charges, save token
    S->>B: consume_purchase(token)
    S-->>UI: purchase_done(id, 15)
  else OK + PENDING
    S-->>UI: purchase_pending(id)  (credited later on update/restore)
  else USER_CANCELED
    S-->>UI: purchase_cancelled
  else error
    S-->>UI: purchase_failed(code)  (localized message, retry)
  end
```

**Store interface (GDScript signals and methods)**
| Member | Purpose |
|---|---|
| `products: Array[Dictionary]` | `{id, charges, badge, price}` (price from Google or a fallback label) |
| `state` | `CONNECTING / READY / UNAVAILABLE` |
| `buy(id)` | starts a purchase |
| `restore()` | `query_purchases` and credits unconsumed purchases |
| `signal products_updated` | prices arrived |
| `signal purchase_done(id, charges)` | credited |
| `signal purchase_pending(id)` | waiting for payment |
| `signal purchase_cancelled(id)` | |
| `signal purchase_failed(id, message_key)` | |

**Edge cases handled:** the same token delivered twice (de-duplicated); consume fails (the token stays credited,
consume is retried at the next restore and not credited again); the app is killed after payment (restore at
next start); a pending payment completes later (the `on_purchase_updated` PURCHASED case); no connection (the
Buy buttons are disabled and "Store unavailable" is shown); `ITEM_ALREADY_OWNED` (run restore, then consume).

## 4. Daily reward
- Table: `[1, 1, 2, 1, 2, 2, 4]` charges (13 per week).
- `today = Time.get_date_string_from_system()` (local date).
- Can claim if `last_claim != today`.
- Streak: if `last_claim == yesterday` then `streak = streak % 7 + 1`, otherwise `streak = 1`.
- On claim: add `table[streak-1]`, set `last_claim = today`, and save.
- The Home screen shows a badge when a claim is available; the popup opens automatically once per day.

## 5. Revive
When the player hits the ground with zero energy:
1. Time slows to 0.25× and the Revive card appears for **4 s** with a countdown ring.
2. "Continue (1 charge)": spends 1 charge and does the same as a rescue (energy 65, boost up, monsters sink),
   then play resumes.
3. With 0 charges the button reads "Get charges" and opens the Store (the game is paused meanwhile). If a
   purchase succeeds, return and revive.
4. "Give up" or the timeout plays the fall cinematic, then the Result screen.
Revives do not change the stars earned.

## 6. Difficulty
Base values (from the prototype) for level *i* (0-based), plus a world offset *w* (0, 1, 2):

| Value | Normal level | Gate level (i = 4, 9) |
|---|---|---|
| Village distance | 800 + 170i + 150w | × 1.4 |
| Energy drain /s | 4 + 0.55i + 0.4w | + 1.4 |
| Storms | 1 + i | + 3 (max 12) |
| Monster speed | 7 + 0.45i + 0.5w | + 2 |
| Gold orb chance per group | 22 % | 14 % |
| Crystal chance per group | 7 % | 4 % |
| Wind gust strength (snow) | 6 + 0.8i m/s | + 3 |
| Bats (desert) | 3 + i/2 | + 3 |

Gate levels are marked with a crown on the map and an intro card: "Gate level: bring rescue charges".

## 7. Hazards
**WindHazard (Snowy Mountains)**
- A gust every 6–10 s (shorter in later levels), lasting 2.5–4 s, blowing roughly sideways to the flight direction.
- **1.5 s warning**: a HUD wind arrow pulses and blowing-snow streaks appear.
- Force eases in and out (smoothstep), and is applied as `runner.wind` (m/s) to the position.
- It is 30 % stronger above the treetops and 40 % weaker between them (shelter), which gives a real choice.

**BatSwarm (Desert Canyons)**
- N bats patrol ahead in the middle band (9–27 m).
- A bat within 40 m and in the same band dives at the player (speed 18 + i m/s).
- A hit costs 10 energy, gives a small knockback, and plays a screech.
- Flying above 27 m avoids them, but that is where the storms are.
- Bats are animated meshes (flapping wings), pooled (max 12).

**Desert terrain:** mesas and rock pillars (cylinder collision, 18–40 m high) replace trees; cacti and rocks
are decoration. **Snow terrain:** snow-capped pines (the forest shader's `snow_amount`), ice rocks, white ground.

## 8. Save schema v2
See `01-data.md`. `SaveData.migrate()`: `if version < 2:` add `daily {last_claim:"", streak:0}`,
`store {tokens:[], pending:[]}`, `stats {...}`, and `settings.language` (from the phone's language), `fps:60`,
`adaptive:true`; then set `version = 2`.

## 9. UI layout system
- Base canvas 720 × 1280 (portrait, expands to taller phones).
- Spacing scale: 8 / 16 / 24 / 32 / 48. Type scale: 20 / 24 / 28 / 36 / 48 / 72 / 96.
- Touch targets ≥ 88 px. Primary button: gold, 96 px tall. Secondary: outlined.
- Icons are drawn as vector shapes (pause, eye, star, bolt, gift, cart, gear, crown, lock), so there are no text-only buttons in the HUD.
- **Screens:** Home (logo, Play, Worlds, Store, Daily, Settings) → World map (3 world cards, swipe, level
  path with stars and gate crowns) → Level intro (gate only) → HUD → Pause / Revive / Result. The Store and
  Settings are reachable from Home, Pause and Result.
- Every string comes from `strings.csv`; Arabic mirrors the layout automatically.

## 10. Risks and what to revisit
- Local-only purchase verification → add a server check if revenue grows.
- Gate difficulty needs real playtests; the numbers live in one function (`WorldDef.level()`).
- Shared 3D draw-call budget per world: measured with the screenshot tool (`[perf]` line) on every world.
