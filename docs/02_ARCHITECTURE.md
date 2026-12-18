# 02 — Technical Architecture

## 1. Stack
- **Engine:** Godot 4.x (latest stable that supports `TileMapLayer`, Gradle Android export, and 16 KB page-size native libs). GDScript, static typing everywhere.
- **Renderer:** Mobile or Compatibility (decide in Phase 1 by profiling on the low-end test phone).
- **Native AI:** `godot_llama` GDExtension (llama.cpp) for on-device inference. **Verify API from source before coding** (see README rule 2).
- **Dev AI backend:** local Ollama over HTTP.
- **Persistence:** JSON in `user://`.

## 2. Layered design
```
+--------------------------------------------------------------+
| UI Layer      MobileHUD | ChatOverlay | Menus | Credits       |
+--------------------------------------------------------------+
| Game Layer    Player | NPC (Body) | World scenes | Crops      |
+--------------------------------------------------------------+
| Brain Layer   IntentValidator -> LLMBridge -> Backend A/B/C  |
+--------------------------------------------------------------+
| Core Layer    WorldState | TimeManager | SaveManager |        |
|               ModelManager | EventBus | AudioManager          |
+--------------------------------------------------------------+
| Data Layer    data/*.json (crops, villagers, prices, dialogue)|
+--------------------------------------------------------------+
```
Rule: **upper layers call down; lower layers talk up only via signals on `EventBus`.**

## 3. Autoloads (singletons)
| Autoload | Responsibility | Key API |
|----------|----------------|---------|
| `EventBus` | Global signals only, no logic | `day_started(day)`, `day_ended(day)`, `crop_changed(cell)`, `gold_changed(g)`, `npc_task_changed(id, task)`, `chat_opened(id)`, `chat_closed(id)`, `toast(msg)` |
| `WorldState` | Source of truth: tiles, crops, inventory, gold, weather, day | `till(cell)`, `plant(cell, crop_id)`, `water(cell)`, `harvest(cell)`, `get_dry_planted()`, `get_ripe()`, `to_dict()`, `from_dict()` |
| `TimeManager` | Clock, day length, day/night tint | `time_minutes`, `pause()`, `resume()`, `sleep_now()` |
| `SaveManager` | Atomic JSON save/load, autosave triggers | `save()`, `load()`, `has_save()`, `delete()` |
| `LLMBridge` | Priority queue + backend selection + timeouts | `request(npc_id, text, priority)`, signal `response_ready(npc_id, dict)` |
| `IntentValidator` | Keyword fast-path, JSON sanitize, reply filter | `parse_player_text(text) -> Intent`, `sanitize(raw_dict, ctx) -> Intent` |
| `ModelManager` | Model download, checksum, RAM/thermal gating, load state | `state` enum, `ensure_model()`, `can_run_llm() -> bool`, signal `state_changed` |
| `AudioManager` | SFX/music buses, mute settings | `play_sfx(id)`, `set_volume(bus, v)` |
| `ZoneManager` | Zone registry (from `data/zones.json`), portal transitions, loads one zone and frees the previous one | `go_to(zone_id, spawn)`, `current_zone`, signal `zone_changed(id)` |

## 4. Scene trees

### `world_farm.tscn`
```
WorldFarm (Node2D)
├─ Camera2D            (follows Player, zoom from `data/zones.json` (4 for 16x16 zones, 2 for the 32x32 zone), limits set, smoothing)
├─ CanvasModulate      (driven by TimeManager)
├─ Layer_Ground        (TileMapLayer + navigation)
├─ Layer_Farmland      (TileMapLayer, soil states)
├─ YSortRoot (Node2D, y_sort_enabled)
│   ├─ Layer_Crops     (TileMapLayer or CropSprites children)
│   ├─ Props           (fence, bin, house, bed trigger)
│   ├─ Player
│   └─ NPCs            (Mira, Tobi, Wren instances present on this map)
├─ Layer_Obstacles     (colliders)
├─ Markers (Node2D)    (Marker2D: farm, pond, home_mira, bin, portal_village_a)
├─ Portals (Area2D -> world_village)
└─ UILayer (CanvasLayer)
    ├─ MobileHUD
    └─ ChatOverlay
```
Other zones reuse the same skeleton (layers, YSortRoot, Markers, Portals, UILayer):
- `world_village_a.tscn` (square, seed stall, villager homes) and `world_village_b.tscn` (meadow, roads to woods and market).
- `world_interior.tscn`: one scene with several room sub-scenes (player home, Mira's home, Tobi's shop, Wren's cottage).
- `world_woods.tscn`: forage spawn points, animated trees, ambient critters, ruined glade.
- `world_market.tscn`: the only 32x32 zone; animated water, stalls, traveler spawn points.
Every zone defines the same marker names where relevant (`spawn_default`, `portal_*`, `home_*`, `work_*`) so `GO_TO` and `ZoneManager.go_to()` stay generic.

### `Player.tscn`
`CharacterBody2D` + `AnimatedSprite2D` + `CollisionShape2D` + `ToolController` (Node) + `InteractArea` (Area2D, small radius in front of player). Movement reads a unified `InputVector` (joystick on mobile, WASD on desktop). Facing direction selects the target tile.

### `NPC.tscn`
`CharacterBody2D` + `AnimatedSprite2D` + `NavigationAgent2D` (avoidance on) + `NPCBody.gd` (action executor) + `NPCBrain.gd` (talks to LLMBridge/Validator) + `EmoteBubble` (Sprite2D/Label above head) + `InteractArea`.

## 5. Data schemas

### Save file `user://save_slot_1.json` (version-tagged)
```json
{
  "version": 1,
  "saved_at_unix": 0,
  "day": 1, "time_min": 360, "weather": "sunny", "gold": 50,
  "player": {"zone": "farm", "pos": [0,0], "inventory": {"seed_wheat": 5}, "selected_tool": 0},
  "tiles": [{"cell": [3,4], "state": "WATERED"}],
  "crops": [{"cell": [3,4], "crop_id": "wheat", "stage": 1, "max_stage": 4, "watered_today": true}],
  "npcs": {
    "mira": {"mood": 7, "affinity": 3, "task": "NONE", "pos": [0,0], "zone": "farm", "memories": ["Player helped water at dawn"]}
  },
  "goals": {"first_harvest": true, "friendly_neighbor": false},
  "settings": {"music": 0.7, "sfx": 1.0, "ai_enabled": true}
}
```
Save safety: write to `save_slot_1.tmp`, then rename to `.json`; keep one `.bak`. On load failure, try `.bak`, else start fresh with a warning toast. Include `version` + a migration function from day one.

### Intent object (internal)
```gdscript
class_name Intent
var action: String = "NONE"     # whitelist enum
var target: String = ""         # crop id, marker name, or ""
var reply: String = ""          # <= 90 chars
var mood_delta: int = 0         # [-2, 2]
var emote: String = "none"
var source: String = "template" # chip | keyword | llm | template
```

## 6. NPC Body state machine
States: `IDLE`, `WANDER`, `GO_TO`, `WATER_CROPS`, `HARVEST_CROPS`, `PLANT_SEEDS`, `FOLLOW_PLAYER`, `SLEEP`.
- Task states are loops with an inner step machine: `FIND_TARGET -> PATH -> ARRIVE -> ACT -> REPEAT or DONE`.
- `DONE` emits `npc_task_changed(id, "NONE")`, may raise affinity, shows a happy emote, returns to schedule.
- Failure (no reachable target, path blocked > 5 s) -> sweat emote + "Can't reach that" template, return to IDLE.
- Only **one** task per NPC; a new task cancels the old one cleanly.
- NavigationAgent2D: use `velocity_computed` for avoidance; repath on a timer (0.25 s), not every frame.

## 7. LLM request pipeline
```
Player types / taps chip
   |
IntentValidator.parse_player_text()  -- exact chip or clear keyword?
   | yes -> execute Intent NOW (source=chip/keyword), flavor line from template
   | no / want flavor -> LLMBridge.request(npc_id, text, PRIORITY_HIGH)
                            |
                 [queue: P1 chat preempts P2 idle; 1 in-flight max]
                            |
                  Backend A (godot_llama worker thread)
                  Backend B (Ollama HTTP, dev)
                  Backend C (templates; always available)
                            |
            response_ready(npc_id, dict) -> IntentValidator.sanitize()
                            |
                  content filter -> apply Intent -> UI bubble
```
- **Timeout:** 12 s (tunable). On timeout: cancel, fall back to keyword/template result, show nothing broken.
- **Cancel:** P1 arrival cancels a running P2 generation if the backend supports it; otherwise drop its result.
- **Threading:** inference never on the main thread. Results re-enter via signal (`call_deferred`).
- **Throttle:** P2 max 1 call / 90 s total; disabled in battery saver or hot device.

## 8. Model lifecycle (`ModelManager`)
States: `ABSENT -> DOWNLOADING -> VERIFYING -> READY -> LOADING -> LOADED` plus `FAILED` and `UNSUPPORTED`.
- `can_run_llm()` is true only for `LOADED` and RAM above the threshold measured in Phase 1.
- First launch: game starts immediately; non-blocking prompt "Download AI brain (~500 MB, Wi-Fi recommended)?" with Later/Download. Player may decline permanently -> Backend C.
- Download: resumable (HTTP range), SHA-256 verify, stored in `user://models/`. Handle: no network, low storage, app backgrounded, Wi-Fi-only toggle.
- Load: async, after the splash or when the first chat opens. Unload if OS signals low memory.
- (Option 2: Play Asset Delivery; decide only if Phase 1 shows download UX is unacceptable.)

## 9. Performance budgets
| Metric | Budget |
|--------|--------|
| Frame rate | 60 FPS on mid-range; floor 30 on low-end |
| Peak RAM (with model) | < 1.4 GB total app |
| Peak RAM (no model) | < 350 MB (one zone loaded at a time; free the old zone on transition) |
| Cold start to playable | < 4 s (model loads in background) |
| Chat chip -> NPC moving | < 150 ms |
| LLM reply shown | target < 6 s; hard timeout 12 s |
| APK/AAB base size | < 150 MB (model is NOT inside; only referenced sheets are imported, see `07` section 10) |
Profile with Godot's monitors plus `adb shell dumpsys meminfo` and `gfxinfo`.

## 10. Input abstraction
`InputRouter` maps both sources into actions: `move_vector`, `action_pressed`, `interact_pressed`, `hotbar_select(i)`, `open_chat`. Touch widgets and keyboard both emit through it, so gameplay code never reads raw devices. Enable "emulate touch from mouse" for desktop testing of the HUD.

## 11. Android export notes (verify in current Godot docs)
- Use the **Gradle build** (needed for custom native libs and AAB).
- Architectures: `arm64-v8a` only for release.
- Export format: AAB for Play; APK for local testing.
- Landscape lock, immersive mode, keep-screen-on during play, handle `NOTIFICATION_APPLICATION_PAUSED/RESUMED`.
- Native `.so` for the LLM must be built with the NDK and 16 KB-aligned.

## 12. Error handling principles
Never crash on AI failure. Every AI path has a deterministic fallback. Log with a tagged logger (`Log.i/w/e`), keep a ring buffer of the last 200 lines viewable in a hidden debug screen (triple-tap version number).

## 13. Testing
- **Unit-ish (GDScript, GUT or simple test scenes):** IntentValidator (50+ phrase table), crop growth math, save/load round-trip, schema migration.
- **Integration scenes:** `spike_llm_test.tscn`, `debug_npc_actions.tscn` (buttons for every NPC action).
- **Device matrix:** see `06_PLAYSTORE_LICENSES_QA.md`.

## 14. Zone config (`data/zones.json`)
```json
{
  "farm":      {"scene": "res://scenes/world_farm.tscn",      "tile": 16, "zoom": 4, "music": "farm_day",   "spawn": "spawn_default"},
  "village_a": {"scene": "res://scenes/world_village_a.tscn", "tile": 16, "zoom": 4, "music": "village",    "spawn": "spawn_default"},
  "village_b": {"scene": "res://scenes/world_village_b.tscn", "tile": 16, "zoom": 4, "music": "village",    "spawn": "spawn_default"},
  "interior":  {"scene": "res://scenes/world_interior.tscn",  "tile": 16, "zoom": 4, "music": "indoors",    "spawn": "spawn_default"},
  "woods":     {"scene": "res://scenes/world_woods.tscn",     "tile": 16, "zoom": 4, "music": "woods",      "spawn": "spawn_default"},
  "market":    {"scene": "res://scenes/world_market.tscn",    "tile": 32, "zoom": 2, "music": "market",     "spawn": "spawn_default"}
}
```
Rule: `tile * zoom` is 64 on every zone, so characters feel the same size everywhere. Values are tunable per device in whole steps. `ZoneManager` reads the table, never hardcodes zoom.

## 15. Off-zone simulation (so tasks continue while you are elsewhere)
Zones are separate scenes and only one is loaded. `WorldState` stays the single source of truth for tiles, crops and NPC state, and `NPCBody` acts on `WorldState` cells, not on scene nodes.
- **Zone loaded:** NPC walks and acts visibly (normal state machine).
- **Zone not loaded:** `NPCOfflineSim` (a small node under `ZoneManager`) steps every 5 in-game seconds and applies one task action to `WorldState` at the NPC's work rate (Mira faster than others). The NPC's position is stored as a marker name plus an estimated progress, not a pixel position.
- **On zone load:** spawn each NPC at its stored marker (or at the target tile if its task is mid-way), then hand control back to `NPCBody`.
- Tasks that would end while the player is away finish, set `affinity` and push a memory line ("Watered the wheat while you were out").
- `GO_TO` markers are limited to the NPC's current zone; cross-zone requests get a template refusal (see `04_AI_NPC_SYSTEM.md` 6.2).
- Test: give Mira "water crops", leave to the woods for 2 in-game hours, return: dry crops are watered, no duplicate NPC, RAM unchanged.
