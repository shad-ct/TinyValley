# TinyValley build handoff

Updated 2026-12-18. Project: `~/Downloads/TinyValley`. Godot 4.8, GDScript, GL Compatibility, Android arm64. Track every implementation checkpoint here and in local Git. No remote or push. One coding tool should edit the repo at a time.

## Done and verified

- `08bda54`: local Git baseline on `main`. Existing game has Home Farm and a simple Village Plaza, the farming and shipping loop, three villagers, offline template chat and delegated jobs, saves, and Android export settings.
- `d78f0ef`: fixed the villager chat overflowing the viewport. The conversation scrolls and the input stays visible; regression checks were added.
- `26ab285`: build handoff and remaining-work log.
- **Checkpoint A (Story foundation & asset/license audit):**
  - Audited all archives in `assets/` into `~/tinyvalley_raw` (outside `res://`, zero path-traversal/symlinks).
  - Wrote `LICENSES.md` and `assets/ASSET_USAGE.md`, plus `tools/prepare_assets.py` copying verified CC0 Honeyfield (16x16), Commercial-OK Summer Plains & 32rogues (32x32), and generating original CC0 16x16 pixel art.
  - **License flags recorded:** Protected `assets/chars/player.png` (and `mira.png`, `tobi.png`, 29 `village/*` files) match `cozy-town-free` (non-commercial only); `sl_plants.png` & `chest.png` match `Sprout Lands Basic` (non-commercial only); `mystic_woods_free` is non-commercial only. `player.png` was left untouched; commercial Play Store release requires replacing or commercially licensing those flagged sprites.
  - Added `StoryManager`, `QuestManager`, `ZoneManager`, `TVNPCOfflineSim`, `TVCutscenePanel` (deterministic SceneRunner with idempotent Skip), `data/zones.json`, `data/forage.json`, `data/story/*` (30 scenes, 21 quests MQ01+SQ01..20, 8 letters, 12 nooks, 19 keepsakes, 12 daily events, 10 ambient NPCs, dialogue matrices/poems/spoiler rules).
  - Upgraded `SaveManager` to version 2 with v0/v1 -> v2 migration, `WorldState` story/quest/zone persistence, gift system, and `IntentValidator` spoiler/banned-word enforcement.

## Canon conflicts recorded (from docs 01-10)

- `01_GAME_DESIGN.md` estimated 30-40 min runtime and 3 goals; `08` Appendix A.1 and `09` §1/§12.7 supersede this to a 28-day moon (~3.7h clock / 4-6h with side quests) plus Tier 4 `wanderer`.
- `08` §8.2 listed Heart 6 earliest day as 13; `09` §10 / §12.7 supersedes per villager (`m_h6` day 15 + `offer_refused`, `t_h6` day 18 + `market_open`, `w_h6` day 16 + `well_found`).
- `09` §3.1 marked `s00_intro` non-skippable; `09` §12.2 supersedes this so `s00_intro` is skippable (default `"Sprout"`).
- `07_ASSET_PLAN.md` mapped `Summer Village` to 16x16 Zone 2-B, whereas `summer_village_v1.0/license.txt` specifies 32x32 tiles; kept 32x32 `Summer Village` out of 16x16 Zone 2-B.
- `10` §1.3 lists `mira_row` from `m_h6 or SQ01`; both call idempotent `unlock_perk("mira_row")`.

- **Checkpoint B (Early playable slice, Zones 1-3):**
  - Replaced single dual-zone layout with one-zone-loaded `ZoneManager` + `TVNPCOfflineSim` mounting in `TVMain`.
  - Built `TVWorldVillageA` (Pebblebrook Square), `TVWorldVillageB` (Meadow Outskirts), `TVWorldInterior` (Gran's House, Mira's Cottage, Tobi's Shop + Back Room, Wren's Cottage), and expanded `TVWorldFarm` (tin bell, porch bench, mailbox, old pump, fence gap, Mira's Row, Day 1 sticky notes).
  - Added `TVJournalPanel` (5 tabs: Story, Quests, Letters, Nooks, Cast + Keepsakes + Cozy Log), `TVAmbientNPC` + `TVAmbientDialog` (Dill, Hobb, Pim, Quill, Sable), `ChatOverlay` gift/quest/news/plain chips (preserving scroll/keyboard fix), and `ZoneManager.portal_between` / `arrive_in`.
  - Verified prologue (`s00_intro` -> `s01_tin` -> `s02_first_help` -> `s03_tobi_intro`), `SQ06`, `NPCOfflineSim`, `JournalPanel` layout, and 50 zone round trips.

## What remains, in build order

1. **Checkpoint C — Full world & main story:** Build `TVWorldWoods` (the Hushwood, 16x16, zoom 4) and `TVWorldMarket` (Highgate Market, 32x32, zoom 2), wire all 30 scenes through Lantern Night + epilogue + post-game, Well + companion non-duplicate Wren check, MQ01 + Letter 5 + Ledger Shard coda, all 20 side quests, 12 nooks, 8 letters, 12 daily events, Sit Hold UI, and full progression tests.
2. **Checkpoint D — Offline polish & Android handback:** Review `llama_adapter.gd` against verified `godot_llama` APIs (keep optional), dynamic `CreditsPanel` from `LICENSES.md`, full headless checks, and local debug APK export attempt.

### Checkpoint log

- **2026-12-18, Gemini 4 Hydrogen (High), `5fe17f4` (Checkpoint A):**
  - Completed: Asset & license audit (`LICENSES.md`, `assets/ASSET_USAGE.md`, `tools/prepare_assets.py`), story/quest/zone autoloads, `TVCutscenePanel`, full story/quest/letter/nook/event JSON data, Save v2 migration, spoiler filter.
  - Checks actually run: `godot --headless --import` and `godot --headless res://tests/self_test.tscn` in isolated XDG temp dir -> **320 passed, 0 failed**.
- **2026-12-18, Gemini 4 Hydrogen (High), Checkpoint B (pending commit):**
  - Completed: Zones 1-3 (`farm`, `village_a`, `village_b`, `interior`), one-zone-loaded switching, `TVNPCOfflineSim`, `TVJournalPanel`, `TVAmbientNPC`/`TVAmbientDialog`, Gift/Quest/News chips, prologue & early story triggers.
  - Checks actually run: `godot --headless --import` and `godot --headless res://tests/self_test.tscn` in isolated XDG temp dir -> **348 passed, 0 failed**.
  - Unverified or blocked: Zones 4-5 (`woods`, `market`), late main story (`s10`..`s17`), real Android phone & on-device `godot_llama` untested.
  - Next: Commit Checkpoint B, then implement Checkpoint C (Hushwood, Highgate Market, full main story & side content).
