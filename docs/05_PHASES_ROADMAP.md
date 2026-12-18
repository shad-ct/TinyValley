# 05 — Roadmap: 3 Phases

Philosophy: **de-risk first, then add life, then ship.** Each phase ends with a **Gate**: a real-phone demo and a checklist. Do not start the next phase until the Gate passes.

---

## PHASE 1 — "Foundation & Proof" (Playable farm + AI feasibility)
**Goal:** a signed Android build where you can farm, and a measured answer to "can this phone run the AI?"

### 1A. AI feasibility spike (do first, time-box hard)
- [ ] Read `godot_llama` repo: build system, exposed classes, Android support status.
- [ ] Cross-compile for `arm64-v8a` (NDK), 16 KB-aligned; load into a Godot Android export.
- [ ] `spike_llm_test.tscn`: button -> ~100-token prompt -> ~40-token JSON, shows tok/s, time-to-first-token, and reply.
- [ ] Measure peak RAM (`adb shell dumpsys meminfo <pkg>`) and temperature after 10 consecutive generations.
- [ ] Prove model delivery: download to `user://models/`, SHA-256 verify, load from there.
- [ ] Write `docs/phase1_results.md` (device, model, numbers).
- **Decision:** (a) lock Backend A with Qwen3-0.6B; (b) drop to 270-350M; (c) ship Backend C only and add the LLM in a post-launch update. Choose and record the RAM threshold for device gating.
- **Time-box:** if the NDK build is not working after a fixed budget (e.g. 3 focused sessions), take option (c) and continue; do NOT let this block the game.

### 1B. Core game skeleton
- [ ] Godot project settings: landscape, `nearest`, `canvas_items` stretch, Mobile/Compat renderer, Android Gradle export, app id, icon placeholder.
- [ ] Run `tools/asset_audit.sh` (see `07`, section 8), paste `assets_manifest.md` to the agent, and fix the `?` cells in `07`.
- [ ] Fill `LICENSES.md` for **every** pack listed in `07` now, so a non-commercial pack shows up in week 1, not week 12.
- [ ] Import only the Zone 1 packs (Sprout Lands, Honeyfield, Main Character's Home); start `res://assets/ASSET_USAGE.md`.
- [ ] Autoloads: `EventBus`, `WorldState`, `TimeManager`, `SaveManager`, `AudioManager`, stub `LLMBridge`/`ModelManager`/`IntentValidator`.
- [ ] `InputRouter` + `MobileHUD` (joystick, Action, Interact, hotbar, top bar) + WASD fallback.
- [ ] `world_farm.tscn` with the TileMapLayer stack, camera, nav, markers.
- [ ] Farming loop: till -> plant -> water -> harvest; day cycle; sleep; rain; shipping bin + day summary; seed shop (simple panel).
- [ ] Save/load with atomic write + backup; autosave on sleep and pause.
- [ ] Data-driven crops/prices from JSON.
- [ ] Signed `.aab` and a test `.apk` installing on a real phone.

### Phase 1 Gate (must all be true)
1. On a real phone: play 10 minutes, farm a crop from seed to gold, save, kill the app, reopen, state restored.
2. >= 55 FPS on the mid-range test phone.
3. `docs/phase1_results.md` exists with real AI numbers and a chosen backend path.
4. `LICENSES.md` has a verified row for every pack in `07` (any "unclear" or non-commercial pack has a replacement plan), and an entry for every imported asset/library.

---

## PHASE 2 — "Living Villagers" (NPCs, chat, AI, full MVP loop)
**Goal:** the unique hook works end to end, with or without the model.

### 2A. NPC body (no AI)
- [ ] `NPC.tscn` + `NPCBody.gd` with all actions and the step machine (see Architecture 6).
- [ ] 3 villagers from `data/villagers.json` (persona, schedule, home markers).
- [ ] `debug_npc_actions.tscn` with a button per action; verify each works with 3 NPCs at once (no crowding deadlocks).
- [ ] Daily schedules + idle wander + sleep at night.

### 2B. Chat + validator (still no AI)
- [ ] `ChatOverlay` with chips, free text, keyboard-safe layout, speech bubbles, emotes, Report button.
- [ ] `IntentValidator` fast-path + synonyms + negation + feasibility/capability/mood checks.
- [ ] Template dialogue families (4+ variants per villager per family).
- [ ] Affinity/mood/memory systems; gossip templates; goals panel.
- [ ] Backend C complete: **the whole game is shippable here.**

### 2C. LLM integration (per the Phase 1 decision)
- [ ] `ModelManager` (download UX, states, gating) + AI Brain settings screen.
- [ ] `LLMBridge` priority queue, timeout, circuit breaker, backend switch (A/B/C).
- [ ] Prompt builder, grammar, sanitize, content filter.
- [ ] P2 idle thoughts (throttled) behind the settings toggle.
- [ ] AI eval harness (60 phrases) and a tuning pass on prompts/params.
- [ ] Thermal/battery/RAM guards.

### 2D. Polish pass 1
- [ ] FTUE tutorial (see UI doc), juice list, audio, left-handed layout, settings.

### 2E. Village + Interiors (zones 2 and 3)
- [ ] `ZoneManager`, `data/zones.json`, portals with fade, zone name card, one-zone-loaded memory rule.
- [ ] `NPCOfflineSim` (`02` section 15): tasks keep running while the player is in another zone.
- [ ] `world_village_a` (Cozy Valley + Cozy Town) and `world_village_b` (Summer Village + Shining Fields): seed stall, villager homes, markers, exits.
- [ ] `world_interior` rooms from Top-Down Retro Interior: player home (bed = sleep/save), Mira's home, Tobi's shop, Wren's cottage.
- [ ] Villager sprites from World Build Character Pack (plus any audit-assigned sheets); extra townsfolk idle sprites.
- [ ] Update `ASSET_USAGE.md` for every imported file. Palette check: look at each zone on a phone; list clashing props.

### Phase 2 Gate
1. Chip "Water crops" -> NPC moving < 150 ms; task completes; affinity updates.
2. With the model loaded: free-text "can you water the wheat please" works >= 90% on the clear set; adversarial set shows 0 unsafe outputs.
3. Turning AI off, or deleting the model, or airplane-mode first launch: the game still plays fully.
4. 30-minute soak test: no crash, no memory growth trend, no NPC stuck > 10 s.
5. Peak RAM within budget on the low-end test device (or that device is routed to Backend C).
6. Zones 1-3 connected by portals. 50 zone round trips cause no RAM growth. A task given to Mira continues while you are in another zone.

---

## PHASE 3 — "Ship It" (woods, market, QA, Play Store)
**Goal:** a public Play Store release.

### 3A. Release 1.0 content (zones 1-3)
- [ ] Goals (tiers 1-3) complete + "Thanks for playing" screen. Tier 4 "Wanderer" is added with zones 4-5.
- [ ] Credits screen generated from `LICENSES.md` (scrolling list; 20+ packs); About screen; privacy policy link.
- [ ] Cut a 1.0 build with zones 1-3 and send it to closed testing (3C) as early as possible; the tester clock starts when it goes out.

### 3B. Hardening
- [ ] Device matrix testing (3+ devices: low 4 GB, mid 6-8 GB, recent).
- [ ] Interruptions: calls, backgrounding, rotation, low storage, no network, interrupted download, low-memory kill.
- [ ] Save migration test; corrupted save test.
- [ ] Profile: FPS, RAM, battery drain over 30 min, thermal.
- [ ] Fix top crash/ANR sources; add the hidden debug log screen.

### 3C. Play Console
- [ ] Developer account; app created; AAB signed (upload key backed up).
- [ ] Store listing: icon, feature graphic, screenshots, descriptions (mention AI-generated content, offline play, download size).
- [ ] Privacy policy URL; Data Safety form matching real behavior; content rating; target audience (not children); ads declaration (none).
- [ ] Closed testing with the required tester count/duration for your account type (verify current numbers; **start recruiting early**).
- [ ] Pre-launch report review; fix flagged issues.
- [ ] Final license audit.
- [ ] Production rollout (start with a staged percentage).

### 3D. Deep Woods + Citadel Market (built while the closed test runs)
- [ ] `world_woods`: Mystic Woods base, World Build Environment terrain, Cainos and MPWSP01 props, Animated Forest Trees canopies, Pixel Crawler glade; forage spawns; ambient critters; Wren hint spot.
- [ ] `world_market` (32x32, zoom 2): Summer Plains ground, water from the Tiled water files and the water demo, Medieval Village Exterior buildings, 32rogues travelers and item icons, the merchant from the character demo; market shop and traveler pool.
- [ ] Goal tier 4 "Wanderer"; new Credits lines; re-run the license audit for these packs.
- [ ] Re-test RAM and FPS on the low-end device with all 6 scenes (one loaded at a time).
- [ ] Ship as 1.1 (or fold into 1.0 production if finished before the closed test ends).

### Phase 3 Gate (release criteria)
1. Closed test completed, no open crashers, ANR rate and crash rate acceptable in Play Console vitals.
2. All checklist items in `06_PLAYSTORE_LICENSES_QA.md` ticked.
3. First-5-minutes experience tested on 3 people who have never seen the game.
4. Asset coverage: every pack in `07` has at least one line in `ASSET_USAGE.md` and appears in a shipped build (1.0 or 1.1), or has an exclusion you approved in writing.

---

## Risk register
| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| NDK build of godot_llama fails on Android | Medium | High | Time-box; fall back to JNI llama.cpp or ship Backend C and add AI post-launch |
| LLM too slow on mid-range phones | Medium | Medium | Smaller model; chips always instant; template fallback |
| Asset license forbids commercial use | Medium | High | License gate before import; replace or buy |
| Play policy rejection (AI content, privacy forms) | Low-Med | High | Report button, filter, accurate forms, pre-launch review |
| Download of ~500 MB model hurts retention | Medium | Medium | Optional, deferred prompt; game fully fun without it |
| Scope creep | High | High | Locked scope in GDD section 4; backlog is read-only until v1 ships |
| Vibe-coded bugs/hallucinated APIs | High | Medium | README rules, tests, gates, small steps |
| New-account closed-test requirement delays launch | Medium | Medium | Create account and recruit testers during Phase 2 |
| Mixed art styles look like a collage | High | Medium | One base pack per zone/district, others as prop sheets only, per-zone mood tint, palette check in the Phase 2 gate |
| A free or demo pack forbids commercial use | Medium | High | License audit of ALL packs in Phase 1; replacement plan before building the zone |
| 3 packs from the original plan are not in the folder | Certain | Low | `07` section 2: replaced or dropped |
| 5 zones is more scope than 2 | High | High | Zones 4-5 are built during the closed test, not before it; 1.0 never waits for them |
| Villager tasks break when zones unload | Medium | High | `NPCOfflineSim` + test in the Phase 2 gate |

## Definition of done (every task)
Runs on a real phone, no new warnings/errors in the log, relevant doc updated, license log updated if any asset/lib was added.
