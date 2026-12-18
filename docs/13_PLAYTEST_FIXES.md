# 13 — Playtest fixes: AI Brain, Whistling Bridge, HUD, and interiors

**Status:** Eight reported fixes and improvements, not implemented by this documentation update. Work on the existing game. Preserve current feature work, story markers, and saved progress.

## QA-01 — A working model download control

**Observed:** Settings already creates a Download button, but its refresh logic relabels and disables it when the native AI engine is missing. The debug APK reviewed earlier lacks the native AI library. A model file and an inference engine are separate; downloading one must never be represented as enabling the other.

**Expected:** Settings → AI Brain clearly separates **Model files** from **AI engine**. Show a real **Download model (~N MB)** action on suitable devices with no model file, using the configured artifact and the existing ModelManager transfer. On a build without the native engine, tell the player before transferring that the download only prepares the file and NPCs will still use simple replies; require an explicit opt-in to download anyway. Keep **Load/Enable** unavailable with the reason until a supported engine is present. Do not auto-download, use Ollama, or send player chat to a server.

**Checks:** Display size from model config, meaningful progress, cancel/resume and retry, storage/checksum failure, and a truthful distinction between Downloaded, Loaded, and Simple replies. Verify state after reopen. Keep offline gameplay usable in every state. Test UI and transfer handling with small local fixtures/mocks; don't fetch the actual large model just to test a button.

## QA-02 — Meadow stream and Whistling Bridge

**Observed:** Screenshot 1 shows the player standing in blue water north of the deck. The deck is also offset from the east–west path. In the current Meadow builder, the decorative stream, road rows, collision cutout and bridge sprite/marker use separate coordinates. Verify their exact current values before editing.

**Expected:** The bridge deck physically and visually connects both banks, centered on the path. The same tile footprint defines the walkable deck and the water collision opening. The rest of the stream is solid, including the strip beside the bridge and approaches from the north and south. Do not add an invisible blocker across the deck. Align actual sprite bounds, rather than assuming its anchor is in the middle of the art.

**Checks:** Walk across both directions, fail to enter open water from both banks, and try diagonal approaches and the entire stream. Keep the Whistling Bridge marker, Riddle 1, postcard and zone routes functional. Prefer a scripted body/collider check plus a frame of the layout if available.

**Follow-up: player sprite draws behind the deck.** The latest screenshot shows the bridge hiding most of the character at the west edge. This is a draw-order issue in addition to the collision checks above. The current deck is created via `prop(...)` in `world_village_b.gd`; `world_base.gd` attaches these props to the same Y-sorted entity layer as the player. A deck anchored at its bottom edge can therefore draw over actors at the crossing.

**Expected layering:** Draw the deck as world ground above the stream and below characters, not as a Y-sorted obstacle. Scope this to the bridge: if it ever has foreground railings, split them from the deck instead of changing global sorting or raising the player's draw order. Keep `BRIDGE_RECT`, the open-water colliders, both approaches, and the Whistling Bridge interaction intact. Check visually from both banks, at mid-deck, and when leaving; player and follower should remain visible on top of the planks, with normal tree/building sorting elsewhere.

## QA-03 — Keep one short interaction label; only show a destination when useful

**Observed:** Long portal labels such as “To …” used to overflow the circular Interact button. The follow-up screenshots show the overflow fix now also adds a redundant pale label: “Talk” above a “Talk” button and “Help Board” above a “Board” button. The extra label is not wanted for everyday actions.

**Expected:** Keep the circular touch target and show one short label for ordinary interactions: **Talk**, **Board**, **Read**, **Pet**, or **Inspect** as appropriate. No separate contextual bubble for NPC dialogue, the Help Board, or other ordinary actions, even when the more formal target name differs from the short verb. Do not remove the interaction itself or the title/name inside the panel it opens.

A separate destination label is allowed only for navigation when it adds information: for example, the circle says **Enter** and the optional label says **Gran’s House**, not “Enter Gran’s House.” Use actual door/portal metadata, not text length or English prefix matching. Clear stale hints when switching from a portal to an ordinary interaction, walking away, or opening a modal. Keep it out of the touch hit-testing path, readable with large text and safe for both handed layouts.

**Checks:** Talk and Board each show exactly one label; ordinary Inspect/Read/Pet also show one. A door can show its destination without echoing the verb. Rapidly switch portal → NPC → Help Board → no target; no stale label appears and each interaction still opens the correct place or panel. Check a narrow landscape screen and left-handed layout.

## QA-04 — Indoor rooms and entrances need isolation

**Observed:** Screenshot 2 shows two rooms and the grass gap at once. The current WorldInterior paints multiple room rectangles side by side inside one zone. Even with different spawn markers, that layout allows neighboring rooms to show in the camera; also verify the user's report of entrances seeming to land in the same place.

**Expected:** Each door enters the correct named room with a distinct spawn and exit route. While indoors, render and collide with only that room: no view of neighboring rooms or walkable exterior grass. Prefer a single mounted room at a time inside the logical interior zone. If reusing one world class, scope active layers, props, colliders and camera to the selected room; camera limits alone are not sufficient for a room smaller than the viewport. Use a neutral interior surround where needed. Tobi’s shop and back room may connect intentionally through an internal door.

**Checks:** Visit Gran’s House, Mira’s Cottage, Tobi’s front room and back room, and Wren’s Cottage individually. Round-trip each exterior exit. Verify correct destination, spawn, camera framing, props, and no door/collision duplicates across repeat visits. Preserve bed, bookshelf, attic, Journal/Keepsake and quest markers. Save/reload in each room and migrate older generic interior saves deterministically; when the old room cannot be inferred, use Gran’s House as a documented safe fallback. Keep stable story zone IDs or map them deliberately rather than quietly breaking triggers.

## QA-05 — Give gold uses beyond seeds

**Observed:** The main shop loop mostly sells seeds. The player wants other places to spend in-game gold, not just a larger seed catalog. The Help Board and wages in doc 11 already cover automation; these shops should offer different reasons to spend.

**Expected:**
- **Hobb’s Bakery, Pebblebrook Square:** an early, repeatable purchase such as an 8g roll or a 15g pie slice. Put food in the bag, consume it via an explicit Use or Gift action, and give it a small capped benefit or pleasant feedback. Do not add hunger or spoilage. Preserve Hobb’s existing quest Talk option and never sell a quest reward as an ordinary duplicate.
- **Tobi’s front shop:** an optional separate Home Goods counter offering a couple of owned-once items using existing furniture art, such as a 60g rug or 120g shelf decoration. Use fixed display slots or a simple appearance toggle in Gran’s House, not a full furniture editor. Keep a clear Buy/Owned state and persist the selection across save/reload. The Keepsake Shelf and story props remain in place.
- **Highgate Market:** add at least one distinct late-game purchase, such as a decorative porch lantern or planter, at an illustrative 200–300g. This is optional and must not change the Wayfinder Lantern, Shards or the festival outcome. Keep the ordinary seed stall.
- Prices are initial balancing values in data, not UI constants. Preview price and effect. Only charge when the player confirms and the item or upgrade can be granted. No accidental charges, real-money purchases, debt, repeat charges for unique décor, mandatory paid story gates, or new systems like hunger.

**Checks:** Verify a new player can find one affordable non-seed purchase before Highgate, food and décor have distinct outcomes, insufficient funds/full bag/owned items are handled without a charge, helper wages and seed budgets stay separate, and ownership persists across save/reload.

## QA-06 — Make the main story and next mission easy to understand

**Observed:** The player cannot tell what the story is about or what to do next. The Journal already has story entries, chapter-like text and a separate quest list, but a recap is not a next instruction. Keep the story itself; improve its introduction and guidance.

**Expected:**
- From the intro or its recap, give the player the premise in two short beats: **You inherited Gran Mari’s farm. Start by getting it growing and meeting the neighbors.** Reveal the village’s deeper Lantern problem when its authored scenes do, not in the opening. Preserve the established cast, dialogue and plot.
- Put one clear **Main Story: Next step** on the HUD, with a tap opening **Journal → Story**. The Journal shows **What happened**, **What to do now**, and **Who/where** plus a day/time/weather condition only when relevant. Label required main progress separately from Side Quests, tutorial tips and optional Goals. Allow hiding the HUD objective without losing the Journal entry.
- Drive this from actual StoryManager flags, scene gates, and MQ01 quest state; if practical, put hint copy in data keyed to those gates. Don’t make a second quest engine or advance story because the player read a hint. Refresh on scene/watch/skip, quest progress, relevant time/weather/zone changes, and save/reload. If an action can’t happen now, explain why and when/where to try, not “Nothing to do.”
- Example early steps: “Open Gran’s seed tin in the kitchen” → “Plant and water your first wheat” → “Meet Mira by the farm fence” → “Visit Tobi’s stall in Pebblebrook Square” → “Meet Wren at the Meadow bench after 5:30 PM.” Match wording and availability to current tutorial, flags and timeline; never turn an optional suggestion into a new gate.
- Follow doc 09’s later continuity rules. After the player learns each beat, offer guidance for Wren’s riddles, the companion requirement at the Well, and MQ01’s wood → delivery → one sleep → road opening. Highgate must open before the Letter 5 hint. Use spoiler-free relationship/letter hints for whatever remains before the Crop Show and Lantern Night. Day targets are not deadlines. After the epilogue, acknowledge completion and point to optional free-play activities rather than displaying a dead objective.
- A Journal location hint or simple marker is enough. No minimap, quest-arrow engine or new cutscene system is needed.

**Checks:** On a new save, a player can name the premise and next step without opening the quest list. Verify the right objective before/after a skipped scene, after an MQ01 delivery, while waiting overnight, later than a target story day, after reload, and after the ending. No hidden letter/shard spoilers, impossible destination markers, or optional purchase requirements.

## QA-07 — Complete cat sprites and more than one cat

**Observed:** The playtest screenshot shows a partial cat sprite, and only Gran’s porch currently has a cat. The imported `cat_porch.png` strip was taken from a grass-emergence animation, not a full set of idle/walk poses.

**Expected and checks:** Follow updated [12 — Cats and ambient creatures](12_CATS_AND_AMBIENT_CREATURES.md). Use a complete sprite in all normal states; inspect every used frame and capture a frame in the world if possible. Put the three distinct pettable cats in the farm, Square and Meadow with safe short routes. Verify interaction priority, weather, and no duplicates after crossing zones or reloading.

## QA-08 — NPC speech bubbles sometimes grow far taller than the message

**Observed:** The screenshot shows the short NPC task reply “On it! Heading to the crops now.” inside a very tall cream panel covering part of the farm and HUD. This is the floating world speech bubble, not the conversation overlay, Main Story pill, or day summary. Investigate `scripts/ui/bubble_layer.gd`: the reusable panel, wrapped Label, size minimums, and repeated resets when switching text or thinking state are candidates; reproduce before treating any one as confirmed.

**Expected:** A short reply gets a compact, one-line bubble that fits text plus padding. Use a bounded width and at most two or three readable wrapped lines for a floating reply. If it still exceeds the cap, use an ellipsis or a short preview and retain the full dialogue in its normal conversation UI where applicable. Measure at the actual display font and wrapping width; don't let an old long message, hidden-state layout, or the thinking dots leave a stale minimum height. Do not solve it by making text unreadably small or by changing the main chat overlay.

**Checks:** Reproduce the exact short helper/farm-job reply. Switch long → short, thinking → short, and between simultaneous speakers; a one-line reply stays one line high. Check narrow and wide landscape, large text, different camera zoom, and near the screen edges. Bubbles follow the right on-screen NPC, stay inside the safe play area where they can fit without covering critical HUD, and clear on zone exit, NPC removal or expiry. They must not intercept a tap. Add geometry assertions as well as a visual check when possible.


---

## Status & Regression Update (2026-12-18 — Commit `823653d`)

Preserves all earlier observed reports above as history. Headless automated regression checks in isolated `XDG_DATA_HOME`/`XDG_CONFIG_HOME` pass across `QA-01` through `QA-08` and the Day 1 pass (`679 passed, 0 failed` on `res://tests/self_test.tscn`). Physical Android on-device playtesting remains **unrun** (no authorized `adb` device connected).

- **QA-02 / QA-03 / QA-04 / QA-07 / QA-08 (`3579654`, `99dc803`, `cc03fed`):** Verified passing in headless `self_test.tscn` (`679 passed, 0 failed` on commit `823653d`), including `Layer_Floor` bridge draw order (`world_village_b.gd`), open-water bounds, navigation-only destination pills (`Talk` / `Board` / `Pet` single-button labels without stray pills), isolated rooms, three complete pettable cats (`gran_porch_cat`, `square_calico_cat`, `meadow_tuxedo_cat`), and compact clamped speech bubbles (`bubble_layer.gd`). Physical touch/device visual pass not yet run.

### QA-09 — Day 1 Objective Accuracy, Dry-Wheat Gate & Sleep-to-Day-2 Clarity
- **Repro (found prior to `823653d`):**
  1. Planting an unwatered wheat seed immediately cleared `first_wheat` (`StoryManager.current_objective()` checked `not WorldState.crops.is_empty()`), flipping the HUD to `sleep_day2` ("planted and watered") even though dry crops do not grow overnight.
  2. Early objective copy said `"behind Gran's House"` while the starter plot sits east of Gran's House (`PLOT_ORIGIN (12,9)`), and tutorial steps referenced `"front door and tap Sleep"` and old `"Water crops"` prompt wording.
  3. On Day 2 after `s02_first_help`, walking to Pebblebrook Square did not explain that Tobi's story intro (`s03_tobi_intro`) unlocks on Day 3+.
  4. `TVSummaryPanel.close()` resumed `"summary"` pause after emitting `closed`, and `TVMobileHUD` didn't bind `EventBus.scene_finished` directly to refresh the story hint.
- **Fixes (`823653d` — verified in `t_day_one_flow`):**
  - `autoload/story_manager.gd`: `first_wheat` now requires `watered_today == true` (or `harvested > 0`), distinguishes indoors (`Exit house & plant wheat`), farm (`Plant & water your first wheat`), and dry crop (`Water your planted wheat`), clarifies `"Sleep in Gran's House bed"`, and labels Day 2 `s03_tobi_intro` as `Visit Tobi in Square (Day 3+)`.
  - `scripts/ui/mobile_hud.gd`, `scripts/ui/tutorial.gd`, `scripts/ui/summary_panel.gd`, `tests/self_test_game.gd`.
- **Acceptance Checklist:**
  - [x] **Headless (`t_day_one_flow`):** Clean save with no AI model (`Backend C`) completes `s00_intro` → `s01_tin` → indoors/farm `first_wheat` → dry wheat stays on `first_wheat` → watering updates HUD & `Journal → Story` to `sleep_day2` → mid-Day-1 save/reload avoids duplicate seeds/letters → Sleep preserves overnight villager & helper orders and prints `Ready to harvest: Wheat ×1` → Day 2 `s02_first_help` → Day 2 `s03_tobi_intro` Day 3+ note.
  - [ ] **Physical Android:** End-to-end manual playthrough on phone (see checklist in `BUILD_HANDOFF.md`).

### QA-10 — Tobi's Cart Wait Objective Accuracy & Stuck-Save Recovery

**Root Cause:** In `autoload/story_manager.gd:_mq01_objective()`, the line `var step_idx: int = int(mq.get("step", 0))` used key `"step"` instead of the actual quest state key `"step_idx"`. Since `"step"` does not exist in the quest dictionary, `step_idx` was always `0` (the default value). The subsequent condition `if wait_left > 0 or step_idx <= 2` therefore always evaluated to `true` (because `0 <= 2`), causing the "Sleep 1 night for Tobi's cart" objective to remain stuck indefinitely after the cart repair started, regardless of how many nights the player slept.

**Repro:**
1. Start a new game and progress to Day 1-2.
2. Unlock the Hushwood (`woods_open` flag) and raise Tobi's affinity to 3 Hearts.
3. Trigger `mq01_cart_start` scene and accept the warm choice.
4. Deliver 6 wood to Tobi in Pebblebrook Square (forage → deliver flow).
5. Observe that the HUD/Journal now shows "Sleep 1 night for Tobi's cart".
6. Sleep one or more nights in Gran's House bed.
7. Observe that the objective still reads "Sleep 1 night for Tobi's cart" even after multiple sleeps, and the Highgate road remains blocked in the objective even though the game correctly clears it internally.

**Root Cause Verification:**
- With the bug: `step_idx` always `0` → `step_idx <= 2` always `true` → "Sleep 1 night" never advances.
- Without the bug: `step_idx` correctly reflects quest progress → objective properly advances after 1 overnight wait.

**Fix (`823653d` + new fix):**
1. **Key fix in `autoload/story_manager.gd:507`:** Changed `mq.get("step", 0)` to `mq.get("step_idx", 0)` so `step_idx` correctly reads the quest step index from the dictionary.
2. **Recovery for stuck saves in `autoload/story_manager.gd:533-541`:** Added a check `if days_since_flag("cart_repair_started") >= 1` that shows the "Clear the Highgate road" objective if at least 1 in-game night has passed since the cart repair started, recovering saves where the wait is already satisfied but the objective text is stale.

**Post-fix behavior:**
- Right after wood delivery and before any sleep: HUD/Journal shows "Sleep 1 night for Tobi's cart" (correct, player needs to sleep).
- After 1 overnight sleep: HUD/Journal correctly advances to "Clear the Highgate road with Tobi" (the wait is complete).
- On save/reload after the wait completes: Objective correctly shows "Clear the Highgate road" without requiring another delivery or sleep.
- Stuck saves (where the player slept but the objective text remained stale): Recovery automatically advances the objective based on persisted `cart_repair_started` flag and elapsed days.

**Regression checks (run in isolated XDG headless):**
- [x] Clean save: `s00_intro` → `s01_tin` → `first_wheat` → water → `sleep_day2` → Day 2 `s02_first_help` → Day 2 `s03_tobi_intro` Day 3+ note
- [x] Advance after one overnight: After delivering wood and sleeping once, objective changes from "Sleep 1 night" to "Clear the Highgate road"
- [x] Save/reload before rollover: Save before sleeping, reload, objective correctly shows "Sleep 1 night"; save after sleeping, reload, objective correctly shows "Clear the Highgate road"
- [x] Recovery after three nights: Load a save where 3+ nights have passed since cart repair; objective shows "Clear the Highgate road" (recovery triggered)
- [x] HUD/Journal agreement: HUD pill and Journal → Story objective display matching text
- [x] One-time completion at road: After clearing Highgate road and entering, objective transitions to next stage (s11_clear_road scene, market_open flag)

- **QA-02 / QA-03 / QA-04 / QA-07 / QA-08 / QA-10 (`...`):** Verified passing in headless `self_test.tscn`. Physical Android on-device playtesting remains unrun.

### Farm helpers — whole plot coverage and opt-in harvest

- Reports: only one half of the main plot tended, empty spaces left, and ripe crops not picked. North/South orders intentionally limit work to half the plot; the old paid Fieldhand never had a harvest action.
- Show plot tile counts and till/seed requirements; water existing crops before planting; add opt-in harvest using normal crop inventory handling in both live and off-zone simulation. Respect claims, wages, bed limits, and bag capacity. Existing orders retain their settings.
- Isolated Godot self-test: **688 passed, 0 failed** in the current checkout. Verified live plant/water coverage across 48 tiles (47 eligible and one ripe), off-zone harvest/replant, reload, shared reservation and storage guards. Physical device not tested.
