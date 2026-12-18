# TinyValley — Project Docs Index

**One-line pitch:** A cozy offline farming sim for Android where villagers are tiny on-device AI agents you can talk to and give real tasks.

**Goal:** Google Play release. **Platform:** Android `arm64-v8a`, Godot 4.x (GDScript). **Mode:** vibe-coded with AI agents, built in 3 phases.

## Read order
| # | File | What it answers |
|---|------|-----------------|
| 01 | `01_GAME_DESIGN.md` | What is the game? Loop, systems, content, numbers |
| 02 | `02_ARCHITECTURE.md` | How is it built? Autoloads, scenes, data, signals, threading |
| 03 | `03_UI_UX.md` | How does it look and feel on a phone? Screens, touch, flows |
| 04 | `04_AI_NPC_SYSTEM.md` | How do villagers think? Prompts, grammar, validation, fallbacks |
| 05 | `05_PHASES_ROADMAP.md` | What do I build, in what order? **3 phases** with gates |
| 06 | `06_PLAYSTORE_LICENSES_QA.md` | How do I legally and technically ship? |
| 07 | `07_ASSET_PLAN.md` | Which downloaded asset file is used where (zones, roles, phases, license risks) |
| 11 | `11_HIRED_HELPERS_AND_NPC_CHAT.md` | Optional paid helpers, standing farm jobs, and in-character conversation |
| 12 | `12_CATS_AND_AMBIENT_CREATURES.md` | Pettable cats and optional ambient wildlife |
| 13 | `13_PLAYTEST_FIXES.md` | AI download, collision, HUD, interiors, gold sinks, and story guidance |
| 14 | `14_DAY_ONE_PLAYTEST.md` | Day 1 to Day 2 verified playtest flow, objective state table, and canon notes |

## Rules for any AI agent working on this repo
1. Read the relevant doc before coding. Docs win over chat memory.
2. **Never invent APIs.** For `godot_llama`, `llama.cpp`, Godot Android export: read the real source/docs first. Say "unverified" when unsure.
3. One phase task at a time. Stop at each **Gate** and wait for on-device confirmation.
4. Output whole files with exact save paths, never diffs.
5. End every reply with: what to test on a phone now + one thing that could still be wrong.
6. The game must be fully playable with the LLM absent (Backend C). Never make AI a hard dependency.
7. No asset/library is imported without a `LICENSES.md` entry and a row in `07_ASSET_PLAN.md`. Raw asset archives stay OUTSIDE the Godot project; files with an unknown source never ship.

## Decisions locked
- 5 zones (Home Farm, Village, Interiors, Deep Woods, Citadel Market) so that every downloaded asset pack is used; see `07_ASSET_PLAN.md`. Zones 1-4 are 16x16, Zone 5 is 32x32. Never mix tile sizes on one screen.
- Release plan: 1.0 (zones 1-3) goes to closed testing first; zones 4-5 are built while the test runs.
- One shared model instance, `n_ctx=512`, `max_tokens=45`.
- Model delivered by download-on-first-launch (default; see 02 and 06).
- Autonomous NPC chatter and gossip = templates, not LLM.
- Not targeting children.

- [16 — Android release candidate and phone checklist](16_RELEASE_CANDIDATE.md)

- [17 — Native NPC dialogue and AI APK](17_NATIVE_AI.md)
