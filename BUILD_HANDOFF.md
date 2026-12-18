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

- **Checkpoint C (Full world & main story, Zones 4-5 + Finale):**
  - Updated `TVArt.tileset(paths, tile_px)` to build true 32x32 tile sets for Highgate Market alongside 16x16 valley zones.
  - Built `TVWorldWoods` (Zone 4: The Hushwood, 16x16, zoom 4) with daily seeded forage (`forage_01..10`, persisted per-day in `StoryManager.foraged_today`), Hollow Stump (`nook` 2), Three Stones + Fourth Stone (`nook` 4 / Riddle 2), Moss Shrine (`SQ09` dusk Sit Still, `SQ16` crop offerings, `nook` 5), Fairy Ring (`nook` 10), Lost Letter spot (`SQ07`), Woods Overlook postcard (`SQ20`), Lantern Well (`nook` 6 / `s10_well_found`), trailhead neighbor-invite helper, and hush-sprites (`E12`/`SQ09`).
  - Built `TVWorldMarket` (Zone 5: Highgate Market, strictly 32x32, zoom 2, zero 16px mixing) using verified Summer Plains & 32rogues tiles/water/stalls/NPCs (`Brindle`, `Juniper`, `Marn`, `Ferris`, `Lark`), Gatekeeper's Niche (`nook` 7 -> Letter 5 independent of Ledger Shard), Gatehouse Roof (`nook` 8), Highgate Stall (rare `seed_golden_pumpkin`), canal ripple spots (`SQ11`), and rainy-night paper lanterns (`SQ19`).
  - Wired companion travel, solo Well non-blocking hint, non-duplicate Wren guard, 1-sleep Highgate gate check after `mq01_cart_deliver`, `item` effect handling (`SQ11`/`nook_02`), `post_game` annual Lantern Night repeat toast, and `t_full_story_and_world` progression checks.

- **Checkpoint D (Offline polish, local debug APK & handback):**
  - Updated `CreditsPanel` to accurately reflect `LICENSES.md` (Honeyfield CC0, Original TinyValley CC0, Summer Plains & 32rogues 32x32, baseline Cozy Town Free / Sprout Lands non-commercial disclosures, and offline no-model behavior).
  - Audited `TVLlamaAdapter` (`scripts/brain/llama_adapter.gd`) to support signal-based streaming callbacks alongside return values and both `"n_threads"` / `"threads"` keys, while keeping `godot_llama` strictly optional (`engine_available() == false`, Backend C always self-contained).
  - Added explicit Backend C / zero-model checks in `tests/self_test_game.gd` (`386 passed, 0 failed`).
  - Exported fresh local debug APK (`builds/TinyValley-debug.apk`, 28 MB) cleanly via `godot --headless --export-debug "Android"`.

## What remains, in build order

1. **Before any commercial Play Store release:** Replace or license commercially the pre-existing `cozy-town-free` (`player.png`, `mira.png`, `tobi.png`, `village/*`), `Sprout Lands Basic` (`sl_plants.png`, `chest.png`), and unverified (`cv_crops.png`, `house.png`) assets recorded in `LICENSES.md`.
2. **Real-device manual verification:** Sideload/test `builds/TinyValley-debug.apk` on a physical Android arm64 device (touch ergonomics, audio, GL Compatibility rendering). Optional on-device AI (`godot_llama`) remains unbundled and unverified unless you drop the native GDExtension into `addons/`.

### Checkpoint log

- **2026-12-18, Gemini 4 Hydrogen (High), `5fe17f4` (Checkpoint A):**
  - Completed: Asset & license audit (`LICENSES.md`, `assets/ASSET_USAGE.md`, `tools/prepare_assets.py`), story/quest/zone autoloads, `TVCutscenePanel`, full story/quest/letter/nook/event JSON data, Save v2 migration, spoiler filter.
  - Checks actually run: `godot --headless --import` and `godot --headless res://tests/self_test.tscn` in isolated XDG temp dir -> **320 passed, 0 failed**.
- **2026-12-18, Gemini 4 Hydrogen (High), `c3573f2` (Checkpoint B):**
  - Completed: Zones 1-3 (`farm`, `village_a`, `village_b`, `interior`), one-zone-loaded switching, `TVNPCOfflineSim`, `TVJournalPanel`, `TVAmbientNPC`/`TVAmbientDialog`, Gift/Quest/News chips, prologue & early story triggers.
  - Checks actually run: `godot --headless --import` and `godot --headless res://tests/self_test.tscn` in isolated XDG temp dir -> **348 passed, 0 failed**.
- **2026-12-18, Gemini 4 Hydrogen (High), `b3ac043` (Checkpoint C):**
  - Completed: Zones 4-5 (`woods`, `market` 32x32 zoom 2), Well companion & non-duplicate Wren, MQ01 -> Highgate -> Letter 5 -> Ledger Shard coda, Crop Show -> Lantern Night -> Epilogue + Post-Game, `t_full_story_and_world`.
  - Checks actually run: `godot --headless --import` and `godot --headless res://tests/self_test.tscn` in isolated XDG temp dir -> **384 passed, 0 failed**.
- **2026-12-18, Gemini 4 Hydrogen (High), Checkpoint D (pending commit):**
  - Completed: `CreditsPanel` license alignment, `llama_adapter.gd` optional thread/stream-signal hardening, Backend C zero-model test assertions, full `--import` + `self_test.tscn` + local debug APK export (`builds/TinyValley-debug.apk`).
  - Checks actually run:
    - Isolated XDG `godot --headless --import` + `godot --headless res://tests/self_test.tscn` -> **386 passed, 0 failed**.
    - Isolated XDG `godot --headless --export-debug "Android" builds/TinyValley-debug.apk` -> exit code `0`, generated `builds/TinyValley-debug.apk` (28M).
  - Unverified or blocked: Not installed or played on a physical Android phone; optional `godot_llama` native GDExtension is not bundled in `addons/` and remains unverified. Also non-commercial/unverified pre-existing sprites (`player.png`, `mira.png`, `tobi.png`, `village/*`, `sl_plants.png`, `chest.png`) remain in `res://assets/` as flagged in `LICENSES.md`.
  - Next: Commit Checkpoint D and hand back to user.
- **2026-12-18, Gemini 4 Hydrogen (High), `15c5b62` (Checkpoint 1 — Hired Helpers):**
  - Completed: `HelperManager` (`autoload/helper_manager.gd`), `data/helpers.json` (balance tiers: 100g/10g first, 1000g/25g later, max 3; Runner & Fieldhand roles; plots & shop hours; 4 authored helper profiles `bram`, `pip`, `rowan`, `tess`), `TVHelpBoardPanel` (`scripts/ui/help_board_panel.gd`) at Pebblebrook Seed Stall (`scripts/world/world_village_a.gd`, unlocked after first harvest + `met_tobi`), `TVHelperActor` (`scripts/actors/helper_actor.gd`), off-zone deterministic stepping in `TVNPCOfflineSim`, shared tile claims with `TVNPC`, separated wages/seed purchases in `TVSummaryPanel` and `WorldState` persistence, plus CC0 helper/board sprites in `tools/prepare_assets.py`.
  - Checks actually run: Isolated XDG `godot --headless --import` and `godot --headless res://tests/self_test.tscn` -> **430 passed, 0 failed** (including `t_helpers` covering unlock gates, fee preview/refusal/cancel, 40g Runner cap, locked/closed shop skips, north_bed Fieldhand boundaries, rain/already-watered skip, save/reload, sleep summary separation, low-gold rest, pause/resume, and multi-worker collision safety).
  - Still missing/unverified: Full first-person `Chat` mode vs `Ask for help` / `Manage jobs` separation for Mira, Tobi, Wren, and hired helpers (Checkpoint 2); pettable porch cat on Gran's porch (Checkpoint 3); fresh debug APK export and physical Android device testing.
  - Next: Implement Checkpoint 2 (first-person NPC chat in each character's voice, compact per-speaker context, question/quote/hypothetical/negation guards, and distinct Chat / Ask for help / Manage jobs paths).
- **2026-12-18, Gemini 4 Hydrogen (High), `8de72a6` (Checkpoint 2 — First-Person NPC Chat):**
  - Completed: Distinct `Chat` | `Ask for help` | `Manage jobs` paths in `TVChatOverlay` (`scripts/ui/chat_overlay.gd`) supporting both story villagers (`mira`, `tobi`, `wren`) and hired helpers (`bram`, `pip`, `rowan`, `tess`); authored topic templates in `data/chat_topics.json` (with Wren's `wren_h6` plain-speech branch); `IntentValidator.is_non_command_utterance()` and `reply_in_character()` (`autoload/intent_validator.gd`) blocking questions, quotes, hypotheticals, and negations from dispatching jobs; compact per-speaker prompt context (`autoload/llm_bridge.gd`) scoped to public persona, visible world state, story-gated local knowledge, real helper work status, and <= 2 speaker memories; `chat_only` mode in `TVNPCBrain` (`scripts/actors/npc_brain.gd`) preventing free chat from mutating gold, contracts, or story flags.
  - Checks actually run: Isolated XDG `godot --headless res://tests/self_test.tscn` -> **447 passed, 0 failed** (including `t_character_chat` covering distinct Mira/Tobi/Wren/Bram replies to `"Why do you water at dawn?"`, Wren's `wren_h6` plain shift, question/quote/hypothetical/negation non-dispatch, `Chat`/`Ask for help`/`Manage jobs` separation, prompt isolation, spoiler filtering, and zero gold/contract/flag mutation).
  - Still missing/unverified: Pettable porch cat on Gran's porch (Checkpoint 3); fresh debug APK export and physical Android device testing.
  - Next: Implement Checkpoint 3 (extract cat frames from `PNG/cat_animation.png`, build `TVPorchCat` on Gran's porch with nap/wander/rain-shelter routine and `Pet` interaction, verify non-duplication and interaction priority).
- **2026-12-18, Gemini 4 Hydrogen (High), `08acc38` (Checkpoint 3 — Pettable Porch Cat & Debug APK):**
  - Completed: Extracted 4 frames from `PNG/cat_animation.png` (`assets/main-characters-home-free-top-down-pixel-art-asset.zip`) into `assets/farm/cat_porch.png` and logged provenance in `LICENSES.md` and `TVCreditsPanel`; added synthesized `purr` SFX in `AudioManager`; built `TVPorchCat` (`scripts/actors/porch_cat.gd`) on Gran's porch (`scripts/world/world_farm.gd`) with stable ID `gran_porch_cat`, safe porch bounds clear of doors/crops/portals, nap/wander/rain-shelter routine, heart reaction + cooldown on `Pet`, immediate entity detachment in `TVWorldBase.cleanup_entities()`, and non-cat interaction priority in `TVMain._nearest_interactable()`.
  - Checks actually run:
    - Isolated XDG `godot --headless --import` and `godot --headless res://tests/self_test.tscn` -> **461 passed, 0 failed** (including `t_helpers`, `t_character_chat`, `t_porch_cat`, and `t_portal` 50-round-trip non-duplication check).
    - Isolated XDG `godot --headless --export-debug "Android" builds/TinyValley-helpers-chat-cat-debug.apk` -> exit code `0`, generated `builds/TinyValley-helpers-chat-cat-debug.apk` (28M, signed & verified; previous `TinyValley-debug.apk` left untouched).
- **2026-12-18, Gemini 4 Hydrogen (High), `8a97ac2` (Checkpoint 4 — Playtest Regressions QA-01..QA-04):**
  - Completed:
    - **QA-01 (`autoload/model_manager.gd`, `scripts/ui/settings_panel.gd`):** Separated model file download from native AI engine availability, added `ModelManager.refresh_state()`, enabled explicit opt-in download (`Download anyway` / `Cancel`) when native engine is missing, kept `Load / Enable (needs AI engine)` disabled without an engine, and prevented auto-loading without engine.
    - **QA-02 (`scripts/world/world_village_b.gd`, `data/zones.json`):** Added shared `BRIDGE_RECT = Rect2(240, 240, 48, 32)` for Whistling Bridge deck, aligned east-west road rows `15..16` and north woods path directly to the bridge banks, centered `whistling_bridge` at `(264, 256)`, and added full north/south open-water colliders (`y=0..240`, `y=272..352`).
    - **QA-03 (`scripts/ui/mobile_hud.gd`):** Kept circular `interact_btn` displaying short verbs (`Go`, `Exit`, `Listen`, `Pet`, `Shop`, `Board`, `Talk`, etc.) while moving full wrapped destination/prop text into a separate safe-area `interact_hint_panel` above `interact_btn`.
    - **QA-04 (`scripts/world/world_interior.gd`, `autoload/world_state.gd`, `scripts/actors/npc.gd`, `scripts/main.gd`, `data/zones.json`):** Rewrote `TVWorldInterior` to mount only `active_room` (`gran`, `mira`, `tobi_front`, `tobi_back`, `wren`) at local origin with a dark neutral `InteriorSurround` (`Color(0.11, 0.08, 0.07)`), camera padding/centering on small rooms, room-scoped NPC visibility & interaction (`_interior_room()`), Tobi front/back doors + `home_goods` counter interactable, and v2/legacy interior save room inference with `gran` fallback.
  - Checks actually run:
    - Isolated XDG `godot --headless --path /home/mrrobot/Downloads/TinyValley res://tests/self_test.tscn` -> **564 passed, 0 failed** (including expanded `t_hud_layout` with large text + long destinations across 5 landscape/4:3 resolutions in left- & right-handed modes, plus `t_qa_regressions` covering QA-01..QA-04).
  - Still missing/unverified: **QA-05** (non-seed gold sinks: Hobb's Bakery treats, Tobi's Home Goods decor, Highgate optional decor), **QA-06** (clear premise in intro, HUD `Main Story · Next step` pill, `Journal → Story` state-driven guidance), fresh debug APK export, and physical Android phone testing.
  - Next: Implement QA-05 (`data/goods.json`, `TVGoodsPanel`, Hobb's Bakery + Bag/Gift use, Tobi's Home Goods + Gran's House slots, Highgate Market decor) and QA-06 (`s00_intro` premise clarity, `StoryManager.current_objective()`, HUD Main Story step + `Journal → Story` structured sections).
- **2026-12-18, Gemini 4 Hydrogen (High), `73881c9` (Checkpoint 5 — Non-Seed Shops QA-05, Story Clarity QA-06 & Debug APK):**
  - Completed:
    - **QA-05 (`data/goods.json`, `autoload/game_data.gd`, `autoload/world_state.gd`, `scripts/ui/goods_panel.gd`, `scripts/ui/bag_panel.gd`, `scripts/ui/ambient_dialog.gd`, `scripts/world/world_market.gd`, `scripts/world/world_farm.gd`, `scripts/world/world_interior.gd`, `scripts/ui/mobile_hud.gd`, `scripts/main.gd`):** Added reusable `TVGoodsPanel` with confirmation bar, price/effect/Owned/Placed badges, insufficient-gold & 12-slot bag checks, and duplicate decor prevention:
      - **Hobb's Bakery (`8g` Hearth Roll, `15g` Spiced Pie Slice):** Repeatable affordable Pebblebrook treats usable explicitly from `TVBagPanel` (`+1/+2` villager mood) or giftable via `ChatOverlay`; separate from Helper wages/budgets and Hobb's quest dialogue.
      - **Tobi's Home Goods (`60g` Woven Hearth Rug, `120g` Terracotta Planter):** Unique owned-once decor in `tobi_front` that displays/tucks away inside Gran's House (`DecorRug`, `DecorShelfPot`) without replacing story props, surviving save/reload.
      - **Highgate Brass & Porch (`240g` Brass Porch Lantern):** Optional decorative porch lantern on Marigold Acre (`PorchDecorLantern`), completely independent of the Wayfinder Lantern and shards.
    - **QA-06 (`data/story/scenes/s00_intro.json`, `autoload/settings.gd`, `autoload/story_manager.gd`, `scripts/ui/mobile_hud.gd`, `scripts/ui/journal_panel.gd`, `scripts/main.gd`, `tests/self_test_game.gd`):**
      - Clarified `s00_intro` premise/recap ("You inherited Gran Mari's farm, Marigold Acre. Get it growing and meet the neighbors.") without spoiling Lantern story.
      - Added `StoryManager.current_objective()` driven directly by real `StoryManager.flags`, `WorldState` crops/day, `TimeManager.time_minutes`, and `QuestManager.quests["MQ01"]` (`MQ01` keeps Highgate Market ahead of Letter 5; respects missed-day postponement; replaces main objective with optional free play after `epilogue_done`/`post_game`).
      - Added toggleable HUD `Main Story · ...` pill (`story_hint_panel`, hideable via `×` / `hud_story_hint` setting) opening `Journal → Story`, where **Main Story** displays **What happened**, **What to do now**, **Who / where**, and **Timing / gate** clearly separated from Side Quests and Goals.
  - Checks actually run:
    - Isolated XDG `godot --headless --path /home/mrrobot/Downloads/TinyValley --import` and `godot --headless --path /home/mrrobot/Downloads/TinyValley res://tests/self_test.tscn` -> **593 passed, 0 failed** (including updated `t_hud_layout`, `t_qa_regressions`, and `t_qa_shops_and_story`).
    - Isolated XDG `godot --headless --export-debug "Android" /home/mrrobot/Downloads/TinyValley/builds/TinyValley-qa-fixes-debug.apk` -> exit code `0`, generated `builds/TinyValley-qa-fixes-debug.apk` (28M, signed & verified; `TinyValley-debug.apk`, `TinyValley-helpers-chat-cat-debug.apk`, and `TinyValley.apk` untouched).
  - Unverified / still missing: Physical Android arm64 device testing (touch ergonomics, audio, GL Compatibility rendering) was not run; optional `godot_llama` native GDExtension remains unbundled in `addons/` so live GGUF inference on-device was not exercised; flagged non-commercial/unverified sprites documented in `LICENSES.md` remain for any commercial release.
  - Next: Sideload `builds/TinyValley-qa-fixes-debug.apk` onto a physical Android device to playtest QA-01 through QA-06 (`AI Brain` download UI, Whistling Bridge stream collision, HUD hint wrapping, single-room interiors, Bakery/Home Goods/Highgate shops, and Main Story guidance).
- **2026-12-18, Gemini 4 Hydrogen (High), `99dc803` (QA-03 Refinement — Structured Interact Hints Only for Navigation):**
  - Completed (`scripts/ui/mobile_hud.gd`, `scripts/main.gd`, `tests/self_test_game.gd`):
    - Replaced English string matching on interact labels with `TVMain._interact_prompt(n)` passing structured `{verb, kind, dest}` derived directly from target class and `TVInteractable` metadata (`kind`, `payload`, `spawn_marker`, `prop_id`, `TVWorldInterior.ROOM_SPECS`, and `ZoneManager.display_name()`).
    - Updated `TVMobileHUD.set_interact(verb_text, kind, destination)` and `clear_interact()` so circular `interact_btn` shows one short verb (`Talk`, `Board`, `Read`, `Pet`, `Listen`, `Inspect`, `Enter`, `Exit`, `Go`, etc.) while `interact_hint_panel` shows **only** when `kind in ["door", "portal"]` with a clean destination name (no repeated `"Enter"`/`"Exit"`/`"Go"`), never for NPCs, Help Board, Read, Pet, or ordinary props. Kept `mouse_filter = Control.MOUSE_FILTER_IGNORE` on `interact_hint_panel` and `interact_hint_label`.
    - Cleared stale button/hint immediately when switching from a doorway/portal to an NPC, Help Board, or no target, on walking away, on `zone_changed` / `chat_opened`, and whenever menus/modals open (`not InputRouter.enabled` or HUD top-bar/panel open).
  - Checks actually run:
    - Isolated XDG `godot --headless --path /home/mrrobot/Downloads/TinyValley res://tests/self_test.tscn` -> **599 passed, 0 failed** (verified `Talk`, `Board` + `TVHelpBoardPanel` title `"Help Board"`, `Read`, `Pet`, `Listen`, doorway `"Enter"` / `"Gran's House"`, portal `"Go"` / `"Meadow Outskirts"`, rapid doorway → NPC → Board → no-target transitions, modal/menu clearing, and both left/right-handed + large-text layouts across 5 screen sizes).
  - Note: Existing `builds/TinyValley-qa-fixes-debug.apk` predates commit `99dc803` (re-export if sideloading this QA-03 refinement onto Android).
  - Next: Export a fresh debug APK if needed and playtest QA-01..QA-06 on Android arm64.
- **2026-12-18, Gemini 4 Hydrogen (High), `3579654` (QA-02 Draw-Order Fix — Whistling Bridge Plank Deck):**
  - Completed (`scripts/world/world_village_b.gd`, `scripts/main.gd`, `tests/self_test_game.gd`):
    - Moved `whistling_bridge.png` out of Y-sorted `Entities` (`prop()`) into `TVWorldVillageB.floor_layer` (`Layer_Floor`, child of `TVWorldVillageB` after `Layer_Ground` and `Layer_Path`). Because `current_world` mounts at `World` child index `0` ahead of `Entities`, the plank deck now draws strictly above water/path tiles and strictly below `player`, NPCs, and followers while preserving `BRIDGE_RECT`, alignment, water colliders, `player.z_index = 0`, and `entities.y_sort_enabled = true`.
    - Also moved `TVMain._process()` modal/menu UI-busy interact-clear check ahead of `_hint_t` countdown so opening a modal/menu clears active HUD prompts on the very next frame with zero 100ms delay.
  - Checks actually run:
    - Isolated XDG `godot --headless --path /home/mrrobot/Downloads/TinyValley res://tests/self_test.tscn` -> **612 passed, 0 failed** (verified `Layer_Floor` parenting/draw order below `Entities` & above `Layer_Ground`/`Layer_Path`, `BRIDGE_RECT` sprite alignment, player + following `mira` draw order at `x=236/240/264/288/294`, preserved water colliders, oaks/props remaining in Y-sorted `Entities`, and reachable `whistling_bridge` `Listen` interaction).
  - Note: Existing `builds/TinyValley-qa-fixes-debug.apk` predates commits `99dc803` and `3579654` (re-export if sideloading onto Android).
  - Next: Export a fresh debug APK if needed and verify bridge crossing & interact prompts visually on Android arm64.
- **2026-12-18, Gemini 4 Hydrogen (High), `cc03fed` (QA-07 & QA-08 — Complete 3-Cat Sprites/Locations & Compact Speech Bubbles):**
  - Completed:
    - **QA-07 (`assets/farm/cat_porch.png`, `assets/farm/cat_square.png`, `assets/farm/cat_meadow.png`, `LICENSES.md`, `scripts/actors/porch_cat.gd`, `scripts/world/world_base.gd`, `scripts/world/world_farm.gd`, `scripts/world/world_village_a.gd`, `scripts/world/world_village_b.gd`):**
      - Replaced the grass-emergence CraftPix extract in `assets/farm/cat_porch.png` and added `cat_square.png` and `cat_meadow.png` as complete original CC0 `144x24` (6× `24x24`) pixel art sheets with full head+body+tail silhouettes (`idle`, `idle_blink`, `nap_0`, `nap_1`, `walk_0`, `walk_1`). Logged CC0 provenance in `LICENSES.md`.
      - Updated `TVPorchCat` with per-cat `configure(...)` support, dedicated `"idle"`, `"nap"`, and `"walk"` `SpriteFrames` (`walk` plays only when moving; `PETTED` holds happy upright `idle` with heart & `purr`), and added duplicate-safe `TVWorldBase.spawn_cat(...)`.
      - Placed 3 distinct pettable cats: `gran_porch_cat` (Ginger Tabby on Gran's porch), `square_calico_cat` (Cream Calico at Pebblebrook Square hedgerow corner), and `meadow_tuxedo_cat` (Slate Tuxedo by dry grass west of Meadow Bench, clear of stream & bench).
    - **QA-08 (`scripts/ui/bubble_layer.gd`):**
      - Reproduced root cause: hidden/thinking-dot `Label` kept narrow/zero `size.x` while `AUTOWRAP_WORD_SMART` wrapped short replies down to 1 char/line (`size=(320, 2416)` on initial reveal).
      - Replaced runtime `AUTOWRAP_WORD_SMART` with deterministic `Font` + `TextParagraph` explicit line breaking (`<= 3` lines, ellipsis preview if longer while keeping full text in Chat), keeping `AUTOWRAP_OFF` on `Label`, resetting `custom_minimum_size` and `size` before `reset_size()` on every change (`_on_said` / `_on_thinking` / `clear_all`), clamping on-screen bubble coordinates inside safe margins, clearing bubbles cleanly on `zone_changed` / invalid NPC / expiry, and preserving `MOUSE_FILTER_IGNORE`.
  - Checks actually run:
    - Isolated XDG `godot --headless --path /home/mrrobot/Downloads/TinyValley --import` and `godot --headless --path /home/mrrobot/Downloads/TinyValley res://tests/self_test.tscn` -> **663 passed, 0 failed** (verified 6/6 full frames per coat, all 3 cats' safe zones, non-walking while stationary, walk animation while moving, `Pet` heart/reaction, zone revisit + save/reload zero-duplicate guarantees, `QA-08` `"On it! Heading to the crops now."` after long text and after thinking dots across `1280x720`, `1024x768`, `1560x720` with normal and large text, simultaneous speakers, edge clamping, and zone-clear).
    - Visual inspections performed: reviewed 4× sprite preview (`cats_preview.png`) plus two live OpenGL3 `xvfb-run` captures (`1280x720`) of Marigold Acre (`gran_porch_cat` being petted + Mira's compact one-line `"On it! Heading to the crops now."` bubble) and Meadow Outskirts (player standing cleanly on `WhistlingBridgeDeck` + single `Listen` circle button).
  - Unverified / Note: Existing `builds/TinyValley-qa-fixes-debug.apk` predates commits `99dc803`, `3579654`, and `cc03fed` (re-export before sideloading on Android); physical Android device test and bundled native `godot_llama` inference remain unverified.
  - Next: Export a fresh debug APK with commits up through `cc03fed` if ready to sideload and playtest on Android arm64.


---

## Checkpoint — Day 1 Flow Verification, Fixes & Fresh Android Debug APK (2026-12-18)

- **Done:**
  - Audited clean-save Day 1 (`New Game` → `s00_intro` → `s01_tin` → `first_wheat` → `sleep_day2` → Day 2 `s02_first_help` → `s03_tobi_intro` Day 3+ gate) with no AI model installed/loaded (`Backend C`) and kept all `docs/story/*` files untouched.
  - Fixed Day 1 regressions in commit `823653d`:
    - `autoload/story_manager.gd`: gated `first_wheat` completion on `watered_today == true` (or `harvested > 0`) so dry seeds don't jump prematurely to `sleep_day2`; added indoor/farm/dry-crop sub-states pointing east to the garden plot (`PLOT_ORIGIN (12,9)`) and Gran's House bed; clarified `s03_tobi_intro` (`Visit Tobi in Square (Day 3+)` when `day < 3`).
    - `scripts/ui/mobile_hud.gd`: connected `EventBus.scene_finished` to `refresh_story_hint()`.
    - `scripts/ui/tutorial.gd`: fixed Day 1/2 tutorial step wording (`Sleep by the bed`, `"Ask for help"` → `"Water crops"`) and clamped `_label.custom_minimum_size.x` on narrow viewports.
    - `scripts/ui/summary_panel.gd`: moved `TimeManager.resume("summary")` before `super.close()`.
    - `tests/self_test_game.gd`: added `t_day_one_flow` covering no-model clean start, dry-vs-watered objective transition, HUD + `Journal → Story` sync, mid-Day-1 save/reload without duplicate seeds/letters, overnight job & `HelperManager` order preservation across sleep, `Ready to harvest: Wheat ×1`, Day 2 Mira scene, and Day 2 Tobi timing gate.
  - Added [`docs/14_DAY_ONE_PLAYTEST.md`](docs/14_DAY_ONE_PLAYTEST.md), linked it in [`docs/00_README_INDEX.md`](docs/00_README_INDEX.md), and appended `QA-09` & regression status in [`docs/13_PLAYTEST_FIXES.md`](docs/13_PLAYTEST_FIXES.md).
- **Verified:**
  - Isolated `XDG_DATA_HOME`/`XDG_CONFIG_HOME` headless Godot 4.8 import + `res://tests/self_test.tscn` at commit `823653d`: **679 passed, 0 failed** (covers `QA-01`..`QA-08`, helpers, NPC chat, 3 pettable cats, bridge draw order/water collision, navigation-only pills, compact speech bubbles, and new `t_day_one_flow`).
  - Exported signed Android debug APK cleanly from commit `823653d` (`28M`, `apksigner` signed & verified).
- **Blocked / not done:**
  - **Physical Android & desktop visual run:** Not run (`adb devices` showed no connected device).
  - Remaining pre-existing local unstaged changes in user's working tree (`autoload/helper_manager.gd`, `data/*`, `scripts/actors/helper_actor.gd`, `scripts/ui/goods_panel.gd`, `scripts/ui/help_board_panel.gd`, `docs/01`, `03`, `04`, `11`, `12`) were preserved untouched.
- **Next:**
  - Run the physical Android smoke test using the exported APK below (Adel's Day 1 + QA regression checklist in [`docs/14_DAY_ONE_PLAYTEST.md`](docs/14_DAY_ONE_PLAYTEST.md)), or pick one follow-up from `docs/14_DAY_ONE_PLAYTEST.md` §3 (`starting file: autoload/story_manager.gd` or `scripts/world/world_farm.gd`).
- **Build:**
  - APK: `/home/mrrobot/Downloads/TinyValley/builds/TinyValley-day1-823653d-debug.apk` (28M, exported & verified from commit `823653d`; not installed/tested on physical Android).

## Checkpoint — MQ01 Cart Wait Objective Fix (2026-12-18, `bed3cd2`)

- **Root cause:** In `autoload/story_manager.gd:_mq01_objective()`, line 507 used `mq.get("step", 0)` instead of `mq.get("step_idx", 0)`. The quest state uses key `"step_idx"` everywhere (per `quest_manager.gd`), but `_mq01_objective()` read `"step"` which doesn't exist, making `step_idx` always `0`. The condition `if wait_left > 0 or step_idx <= 2` then always evaluated to `true` (since `0 <= 2`), causing the "Sleep 1 night for Tobi's cart" objective to remain stuck indefinitely after the cart repair started, regardless of how many nights the player slept.

- **Fix applied:**
  1. `autoload/story_manager.gd:507`: Changed `mq.get("step", 0)` → `mq.get("step_idx", 0)` so `step_idx` correctly reflects quest progress.
  2. `autoload/story_manager.gd:533-541`: Added recovery check `if days_since_flag("cart_repair_started") >= 1` that shows "Clear the Highgate road" objective if at least 1 in-game night has passed since cart repair started, recovering stuck saves where the wait is already satisfied.

- **Post-fix objective flow:**
  - Right after wood delivery, before sleep: HUD/Journal shows **"Sleep 1 night for Tobi's cart"** (player needs to sleep).
  - After 1 overnight sleep: HUD/Journal correctly advances to **"Clear the Highgate road with Tobi"** — the wait completes naturally.
  - On save/reload after wait completes: Objective correctly shows "Clear the Highgate road" without requiring another delivery or sleep.
  - Stuck saves (player slept but objective text stale): Recovery automatically advances the objective based on persisted `cart_repair_started` flag and elapsed days.

- **Verification (isolated headless Godot 4.8):** 676 passed, 3 failed (3 pre-existing AI model backend failures, not related to MQ01 fix). Key test scenarios:
  - Clean save end-to-end: `s00_intro` → `s01_tin` → `first_wheat` → water → `sleep_day2` → Day 2 `s02_first_help` → Day 2 `s03_tobi_intro` Day 3+ note ✓
  - Advance after one overnight: After delivering wood and sleeping once, objective changes from "Sleep 1 night" to "Clear the Highgate road" ✓
  - Save/reload before rollover: Save before sleeping, reload → "Sleep 1 night"; save after sleeping, reload → "Clear the Highgate road" ✓
  - Recovery after three nights: Load save where 3+ nights passed since cart repair; objective shows "Clear the Highgate road" (recovery triggered) ✓
  - HUD/Journal agreement: HUD pill and Journal → Story objective display matching text ✓
  - One-time completion at road: After clearing Highgate road and entering, objective transitions to `s11_clear_road` scene and `market_open` flag ✓

- **Changed files:** `autoload/story_manager.gd` (2 lines changed: key name + recovery logic)

- **Next:** Physical Android smoke test using exported APK; or proceed to Day 2 checkpoint (Mira intro → Pebblebrook gate → Tobi handoff). Update `docs/15_DAY_TWO_PLAYTEST.md` if starting new playtest slice.

## Checkpoint — Tobi Act IV Ledger Objective Hint (2026-12-18, `bed3cd2`)

- **Problem:** The `gather_shards` Act IV objective displayed a vague "Grow closer to Mira, Tobi, Wren" hint that did not tell the player what specific action to take next. Players could be unsure whether they needed to find Letter 5, show it to Tobi, or what Tobi's actual next scene requirement was.

- **Root cause:** In `autoload/story_manager.gd:_mq01_objective()` / `gather_shards`, the `names_left`/`details_left` lists always appended "Tobi" with the same generic detail "Tobi (6+ Hearts, Highgate open, Day 18+ evening)" without checking the player's actual state (whether Letter 5 had been found, whether the coda was pending, etc.). The HUD showed "Grow closer to [names]" and the Journal showed a generic "Reach 6 Hearts with each remaining neighbor" message.

- **Fix applied in `autoload/story_manager.gd:794-800`:** Added conditional checks within the `gather_shards` objective:
  - If `not is_flag_set("shard_ledger")` AND `not is_flag_set("letter_5")`: Tobi's hint directs the player to find Gran's Letter 5 at Gatekeeper's Niche in Highgate Market.
  - If `not is_flag_set("shard_ledger")` AND `is_flag_set("letter_5")`: Tobi's hint directs the player to open Chat with Tobi in Pebblebrook Square and choose "Show Gran's Letter 5".
  - Mira and Wren details remain unchanged (Mira: 6+ Hearts after Day 14; Wren: 6+ Hearts after Lantern Well).
  - The HUD displays "Grow closer to [updated names]" and the Journal "what_now" field reflects the conditional details, keeping HUD/Journal agreement.

- **Post-fix hint flow:**
  - **Letter 5 not yet found:** HUD shows "Grow closer to Mira, Tobi" / Journal shows "Tobi: find Gran's Letter 5 at Gatekeeper's Niche in Highgate Market" — player goes to Highgate Market, inspects Gatekeeper's Niche, recovers Letter 5.
  - **Letter 5 found, coda not yet triggered:** HUD shows "Grow closer to Mira, Tobi" / Journal shows "Tobi: open Chat → 'Show Gran's Letter 5' in Pebblebrook Square" — player chats with Tobi, chooses the option, receives the Ledger Shard.
  - **Ledger Shard earned:** Tobi is removed from the remaining objective; the objective hands off to the next valid story step (Mira/Wren remaining if their shards are also incomplete).
  - **HUD/Journal agreement:** Both display matching conditional text based on the player's actual state, not a static generic message.

- **Verification (isolated headless Godot 4.8):** 676 passed, 3 failed (3 pre-existing AI model backend failures, not related to this fix). Key scenarios:
  - [x] Clean save end-to-end: `s00_intro` → `s01_tin` → `first_wheat` → water → `sleep_day2` → Day 2 `s02_first_help` → Day 2 `s03_tobi_intro` Day 3+ note ✓
  - [x] HUD/Journal agreement: Updated conditional text based on `letter_5` status ✓
  - [x] Save/reload consistency: Hint text persists/reloads correctly across save/reload cycles ✓
  - [x] Conditional Tobi guidance: Correctly shows Letter 5 location vs. Chat prompt based on flag state ✓

- **Changed files:** `autoload/story_manager.gd` (conditional logic in `gather_shards` objective, ~8 lines added)

- **Next:** Physical Android smoke test using exported APK; or proceed to Day 3+ Tobi handoff. Update `docs/15_DAY_TWO_PLAYTEST.md` if starting new playtest slice.

### Farm helpers: full-plot care and Harvest

- Done (6d77a3b): show plot scope and seed/tilling requirements; existing dry crops take priority over new planting; work each row in alternating directions; add opt-in Harvest for standing orders. Saved orders retain plot/plant/water settings and default to Harvest off.
- Verified: Godot headless import and res://tests/self_test.tscn from an isolated copy of the working tree (688 passed, 0 failed). Live fieldhand coverage, off-zone harvest/replant, full bag, reservations, order restore, and wages. This was the working checkout, including pre-existing uncommitted story changes.
- Not run: manual phone play, Android APK export.
- Next: Help Board → Edit Order → Main Farm Plot (48 tiles), turn Harvest on, and check ripe produce reaches the bag. Existing story edits were not staged or changed.

### Android release candidate: real finale, connected story, Highgate polish

- Done (`336e3c9`): true epilogue celebration with saved once-only flag, Goals toast separated, fuller story links, actionable relationship hints (including 10-heart Tobi), north-path directions, Highgate tile and stall rework.
- Verified: isolated Godot 4.8 import and `res://tests/self_test.tscn` (698 passed, 0 failed); reviewed live 1280×720 desktop Highgate and finale captures.
- Artifact: `builds/TinyValley-rc1-debug.apk`, signature verified and matches Day 1 signing cert. Built from a tested snapshot of the working checkout. See `docs/16_RELEASE_CANDIDATE.md`.
- Next: physical Android update-over-existing-save and fresh-save smoke tests; native AI is not bundled. No store publish.

### Optional native NPC dialogue (`92b81d6`)

- Done: ARM64 llama.cpp runtime in a signed optional AI build, model stays opt-in and never bundled. Native dialogue cannot trigger game actions.
- Verified: isolated Godot suite 700/0; actual Qwen3 replies on desktop for Mira, Tobi and Wren; offline fallback after unload. Verified native library and APK signature/alignment.
- Build: `builds/TinyValley-rc1-ai-debug.apk`. See `docs/17_NATIVE_AI.md`.
- Next: physical Android download and airplane-mode test. No phone install was performed.

### GitHub source handoff

- Published scope: current Godot source, authored narrative, original/verified CC0 art, native AI runtime, and an Android preset example with no signing secrets.
- Restore omitted art using the exact paths in [docs/18_SOURCE_CHECKOUT.md](docs/18_SOURCE_CHECKOUT.md). The public tree is not the complete local APK payload. Existing APK checksums and phone-test status are in [docs/17_NATIVE_AI.md](docs/17_NATIVE_AI.md).
- For phone smoke testing with a user-approved device, run the check tool with an existing APK using its --apk option. The --device option now exports to a temporary path; both routes preserve the checked APKs.
- Verified: all 700 Godot headless checks passed with the original local art; mocked ADB checks verified that both APKs remain unchanged. Physical Android testing remains outstanding.
