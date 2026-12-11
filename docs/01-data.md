# 01 · Data

There is no server. All data lives on the device or inside the game.

## Sources
| Source | What | How |
|---|---|---|
| Game definitions (code) | worlds, levels, skins, products, daily table | GDScript data classes in `src/data/` |
| Translation table | every UI string in `en` and `ar` | `assets/i18n/strings.csv` → imported by Godot as `.translation` |
| Player save | progress and settings | `user://save.json` (JSON, versioned) |
| Google Play | product details (localized price), purchase results, unconsumed purchases | Godot Google Play Billing plugin |

## Entities
**WorldDef**: id, title_key, palette, level names (keys), hazards, monster style, village style.
**LevelDef**: world_id, index, dist, angle, drain, storms, monster_speed, is_gate, extra (wind, bats).
**Skin**: id, colors, stars needed.
**Product**: id (`charges_5`...), charges, badge, fallback price label.
**DailyTable**: 7 rewards.

## Save schema v2 (`user://save.json`)
```json
{
  "version": 2,
  "stars":   {"forest": [0,…10], "snow": [...], "desert": [...]},
  "best":    {"forest": [0,…10], ...},
  "charges": 3,
  "skin": 0,
  "view": "tp",
  "last_world": 0,
  "settings": {"quality": 1, "sound": true, "music": true, "vibration": true,
               "language": "en", "fps": 60, "adaptive": true},
  "daily":   {"last_claim": "2026-12-11", "streak": 0},
  "store":   {"tokens": ["<purchase tokens already credited>"], "pending": ["charges_15"]},
  "stats":   {"plays": 0, "wins": 0, "revives": 0, "charges_bought": 0}
}
```
- **Migration v1→v2**: add the `daily`, `store` and `stats` objects and the new settings keys with
  defaults. Old stars, best scores and charges are kept.
- **Volume**: under 10 KB.
- **Writes**: on every change that matters (atomic write: temp file, then rename).

## Purchase records
`store.tokens` keeps the last 50 credited purchase tokens. If Google reports the same purchase
twice (app restart, restore), it is never credited twice.
