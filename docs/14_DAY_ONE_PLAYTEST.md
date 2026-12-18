# TinyValley — Day 1 Playtest Guide & Objective Reference

This document records the verified **New Game -> Opening -> Day 1 -> Sleep -> Day 2** flow with **no AI model downloaded or loaded** (`Backend C` offline template fallback), along with objective transitions, save/reload checks, candidate next-milestone follow-ups, and separated spoiler/canon notes.

---

## 1. Player-Facing Checklist (No AI Model Required)

Run these steps on a clean save (`New Game`) with no on-device model installed:

1. **Opening (`s00_intro` — inside Gran's House)**
   - **What you see:** HUD shows `Main Story · Read Gran Mari's welcome note`. Tap it to open `Journal → Story`.
   - **What to do:** Read through the welcome note and enter/confirm your farmer name (or tap `Skip`, which names you `"Sprout"`).
   - **Done when:** `s00_intro` completes and Gran's starter seed tin scene begins.

2. **Starter Seed Tin (`s01_tin` — inside Gran's House)**
   - **What you see:** HUD updates immediately to `Main Story · Open Gran's starter seed tin`.
   - **What to do:** Finish (or `Skip`) the tin scene to receive 5 Wheat seeds and Letter 1.
   - **Done when:** Objective updates immediately to `first_wheat`.

3. **Plant & Water First Wheat (`first_wheat` — Marigold Acre)**
   - **Indoors:** HUD says `Main Story · Exit house & plant wheat` (`Gran's House doorway → Marigold Acre garden plot`). Walk to the front door, verify the circular `Enter` / `Exit` prompt shows `Marigold Acre` in the destination pill above it, and exit to the farm.
   - **On the farm (before planting):** HUD says `Main Story · Plant & water your first wheat` (`Garden plot east of Gran's House · Marigold Acre`).
   - **After planting dry wheat:** HUD updates immediately to `Main Story · Water your planted wheat`, noting that **only watered crops grow overnight when you sleep**. Planting dry seed alone no longer advances the objective to sleep.
   - **Done when:** At least 1 planted crop on the farm is watered.

4. **Sleep Until Dawn (`sleep_day2` — inside Gran's House)**
   - **What you see:** Immediately upon watering, HUD and `Journal → Story` update to `Main Story · Sleep in Gran's House bed` (`Gran's House bed · Marigold Acre`).
   - **Save/Reload spot-check (optional):** Saving and reloading here restores the watered crop and `sleep_day2` objective without granting duplicate wheat seeds or duplicate Letter 1.
   - **What to do:** Re-enter Gran's House (`Gran's House` destination pill) and use the bed prompt to sleep.
   - **Done when:** Night advances to Day 2 and the **Day Complete** summary opens (showing `Ready to harvest: Wheat ×1` when any crop ripened overnight, while keeping any active overnight villager job or hired-helper contract intact).

5. **Day 2 Morning — Meet Mira (`s02_first_help` — Marigold Acre)**
   - **What you see:** Closing the Day Complete summary displays `Main Story · Meet Mira on Marigold Acre` briefly before Mira's morning scene automatically triggers on the farm.
   - **What to do:** Watch or `Skip` Mira's arrival scene; optionally tap Mira → `Talk` → `Ask for help` → `Water crops` (or free `Chat` using offline replies).
   - **Done when:** Scene completes, opening the path to Pebblebrook Square.

6. **Day 2 Post-Mira — Tobi Timing Clarity (`s03_tobi_intro`)**
   - **What you see:** On Day 2, HUD shows `Main Story · Visit Tobi in Square (Day 3+)` and `Journal → Story` explains that Tobi's story welcome unlocks on Day 3+ (currently Day 2).
   - **Why this matters:** Walking to Pebblebrook Square on Day 2 clearly communicates why Tobi's shop intro starts on Day 3+ rather than leaving the player guessing. Once Day 3 begins, the HUD prompt reads `Main Story · Visit Tobi's seed stall`.

---

## 2. Verification Rules Checked (Automated Headless)

- **Shared source of truth:** HUD (`Main Story · ...`), `Journal → Story` (`What happened`, `What to do now`, `Who/where`), and scene completion/skipping all read from `StoryManager.current_objective()`.
- **No AI model prerequisite:** Verified under `Backend C` offline fallback (`engine=false`, no GGUF downloaded/loaded).
- **Navigation-only destination pills & short prompts:** Doorways show destination name in the pill without repeating `Enter`; NPCs (`Talk`), Help Board (`Board`), and porch cats (`Pet`) keep clean single-label buttons.
- **Sleep safety:** Overnight villager jobs and `HelperManager` standing orders survive sleep without cancellation or duplicate charges, and `TVSummaryPanel.close()` clears `"summary"` pause before listeners run.

---

## 3. Simple Next-Milestone Candidates (Unimplemented Follow-Ups)

These optional follow-ups are flagged for user prioritization and were intentionally left out of this Day 1 pass:
1. **Diegetic Day 1 guidance markers:** Subtle highlight/sparkle on Gran's House bed when `sleep_day2` is active, and on the east garden plot during `first_wheat`.
2. **Pre-Day-3 Pebblebrook stall flavor:** A short non-blocking Day 2 idle line from Tobi hinting that he is setting up stock for tomorrow (`Day 3+`) before `s03_tobi_intro` fires.
3. **Android live device pass & optional native GGUF bundle:** Physical phone verification against the APK checklist in `BUILD_HANDOFF.md`, plus deciding whether/when to bundle the native LLM engine.

---

<!-- SPOILERS BELOW: TECHNICAL OBJECTIVE TABLE & CANON NOTES -->

## 4. Spoiler / Technical Notes (IDs, Flags & Canon Resolutions)

### Objective & Trigger Transitions (`autoload/story_manager.gd`)

| Objective ID | Prerequisite / Gate | Player-Facing Instruction | Location / Target | Completion Condition | Next Objective |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `s00_intro` | `not intro_done` | `Read Gran Mari's welcome note` | Gran's House (`interior`) | Confirm name or `Skip` (`intro_done = true`, default `"Sprout"`) | `s01_tin` |
| `s01_tin` | `day >= 1`, `intro_done`, `not tin_opened` | `Open Gran's starter seed tin` | Gran's House (`interior`) | Finish or `Skip` (`tin_opened = true`, `seed_wheat ×5`, `Letter 1`) | `first_wheat` |
| `first_wheat` (indoors) | `tin_opened`, `not met_mira`, `day < 2`, no crop `watered_today`, `harvested == 0`, `zone == "interior"` | `Exit house & plant wheat` | Gran's House doorway → Marigold Acre garden plot | Exit door (`zone == "farm"`) | `first_wheat` (farm) |
| `first_wheat` (farm, empty) | `tin_opened`, `not met_mira`, `day < 2`, `crops.is_empty()`, `zone == "farm"` | `Plant & water your first wheat` | Garden plot east of Gran's House (`PLOT_ORIGIN (12,9)`) | Plant wheat seed | `first_wheat` (dry) |
| `first_wheat` (dry crop) | `tin_opened`, `not met_mira`, `day < 2`, `not crops.is_empty()`, no `watered_today` | `Water your planted wheat` | Planted wheat crop (`Marigold Acre`) | Water ≥ 1 planted crop (`watered_today = true`) | `sleep_day2` |
| `sleep_day2` | `not met_mira`, `day < 2`, (`watered_today` crop exists or `harvested > 0`) | `Sleep in Gran's House bed` | Gran's House bed (`interior`) | Sleep (`day -> 2`, Day Complete summary closes) | `s02_first_help` |
| `s02_first_help` | `day >= 2`, `tin_opened`, `not met_mira` | `Meet Mira on Marigold Acre` | Marigold Acre (`farm`) | Auto-triggers ~0.1s after summary close; watch or `Skip` (`met_mira = true`, `unlock_village_a = true`) | `s03_tobi_intro` |
| `s03_tobi_intro` | `met_mira`, `not met_tobi`, `day_min: 3` | Day 2: `Visit Tobi in Square (Day 3+)`<br>Day 3+: `Visit Tobi's seed stall` | Pebblebrook Square (`village_a`) | Enter Pebblebrook Square on Day 3+ (`met_tobi = true`) | `s04_wren_intro` |

### Story Source Canon Conflicts (`docs/story/*` kept untouched)

| Topic | Source Conflict | Active Resolution in Code |
| :--- | :--- | :--- |
| `s00_intro` skippability | `09_MAIN_STORY_SCRIPT(1).md` §3.1 marks `s00_intro` `skip: no`; §12.2 / §12.7 make it skippable with default name `"Sprout"` | Follows `09` §12.2 / §12.7: skippable with default `"Sprout"` so players and automated runs aren't blocked. |
| Heart 6 event gates | `08_STORY_BIBLE(1).md` §8.2 lists Day 13 earliest without extra flags; `09` §10 & §12.7 enforce `m_h6` (Day 15 + `offer_refused`), `t_h6` (Day 18 + `market_open`), `w_h6` (Day 16 + `well_found`) | Follows `09` §10 & §12.7 (`09` wins on plot/progression). |
| Overall run length & goals | `01_GAME_DESIGN.md` sketched ~30–40 min / 3 goals; `08` Appendix A.1 & `09` §1 / §12.7 define the 28-day moon / 4 goal tiers | Follows `08` Appendix A.1 & `09` §1 / §12.7 (28-day moon, 4 goal tiers). |
| Day 5 rain vs `SQ10` | `10_QUESTS_SECRETS_EVENTS(1).md` §2 `SQ10` asks for rain `day 5+ (not Day 5)` / `15:00`; `09` §2.1 & §4.4 reserve Day 5 rain for `s05_first_rain` | Preserves `s05_first_rain` on Day 5 rain and keeps `SQ10` for subsequent rain days. |
| Starter garden plot direction | `09` §3.2 sticky note humorously reads `"Till behind the house"`; `world_farm.gd` places the 8×6 starter plot **east** of Gran's House (`PLOT_ORIGIN (12,9)`) | Keeps Gran's authored sticky note intact while setting objective HUD/Journal direction to **east of Gran's House**. |

