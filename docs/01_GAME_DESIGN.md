# 01 — Game Design Document (GDD)

## 1. Vision
**TinyValley** is a short-session, cozy, offline farming life sim. The hook: three villagers you can *talk to in plain language* to delegate farm work, and who behave like small characters (moods, memories, opinions).

### Design pillars
1. **Cozy, never punishing.** No death, no hunger, no timers that expire your progress.
2. **Fast on a phone.** Sessions of 5-10 minutes. Every tap does something visible.
3. **Talk = Do.** Chatting changes the world (a villager walks off and waters your crops).
4. **Works without AI.** Chips and keywords deliver the same actions; the LLM adds personality.
5. **Small and finished** beats big and abandoned.

### Target player
Casual mobile players who like Stardew/Sprout Lands vibes, ages 13+ (not a children's app).

## 2. Core loop
```
Wake up -> check farm -> till/plant/water (or delegate to villager)
   -> talk to villagers (affinity up, tasks done) -> harvest ripe crops
   -> ship at bin (gold) -> buy seeds -> sleep (day advances, crops grow, autosave)
```
Short loop (1 min): water + plant + chat. Long loop (a few days): expand crops, befriend villagers, unlock more plots.

## 3. Systems

### 3.1 Time
- 1 in-game day = **~8 real minutes** (tunable `DAY_LENGTH_SEC`). Clock runs 06:00 -> 24:00.
- At 24:00 (or sleeping) the day ends: crops advance, bin pays out, autosave.
- Day/night via `CanvasModulate` color gradient: dawn warm, noon neutral, dusk orange, night blue.
- Time pauses when chat overlay is open or app is paused.

### 3.2 Weather (v1: minimal)
Sunny / Rainy. Rain auto-waters all planted tiles at day start. Chosen randomly (30% rain), saved in state.

### 3.3 Farming
| Step | Tool | Tile state change | Notes |
|------|------|-------------------|-------|
| Till | Hoe | `UNTILLED -> TILLED` | Only on grass tiles marked farmable |
| Plant | Seeds | tilled tile gets crop (stage 0) | Consumes 1 seed |
| Water | Watering Can | `TILLED -> WATERED`, `watered_today=true` | Resets each day |
| Grow | (automatic) | stage +1 per day **if watered** | Unwatered crops pause, never die |
| Harvest | Scythe / hand | crop removed when `stage == max_stage` | Adds produce to inventory |

Starting farm: a fenced plot area of **8x6 = 48 tiles** (expandable post-MVP).

### 3.4 Crops (tunable data in `data/crops.json`)
Use only crops that exist in the chosen art packs (confirm in Sprout Lands / Honeyfield before finalizing).
| crop_id | seed cost | days to grow (watered) | sell price | stages |
|---------|-----------|------------------------|-----------|--------|
| wheat | 10 | 3 | 25 | 4 |
| carrot | 15 | 4 | 40 | 4 |
| pumpkin | 40 | 6 | 120 | 5 |
Balance rule: payback within 2 days for wheat, 3 for carrot; gold is easy early, meaningful later.

### 3.5 Inventory & tools
- Hotbar of 4 tools: Hoe, Watering Can, Seed Bag (selected seed type), Scythe.
- Backpack: 12 slots, stack size 99. Gold is a number, not an item.
- Seeds are bought at the Village seed stall (Phase 1 uses a simple shop panel from the farm until the Village exists). Rare or rotating seeds are sold at the Citadel Market.

### 3.6 Economy
- Shipping Bin on farm: items dropped in are paid at day end (summary popup: items sold, gold earned).
- Seeds and (post-MVP) fence/plot upgrades are the gold sinks.
- v1 goals give direction: *"Earn 500g"*, *"Reach affinity 5 with each villager"*, *"Harvest 20 pumpkins"*.

### 3.7 Villagers (3)
| Name | Role | Personality (persona line) | Likes | Dislikes |
|------|------|----------------------------|-------|----------|
| **Mira** | Farmhand | "Mira: cheerful, hardworking farmer." | carrots, rain | mud, laziness |
| **Tobi** | Trader | "Tobi: shrewd but friendly trader." | gold, gossip | waste |
| **Old Wren** | Elder | "Wren: calm, wise, speaks in short riddles." | pumpkins, quiet | noise, rushing |

Each villager stores: `mood (0-10)`, `affinity (0-10)`, `current_task`, `memories[]` (max 4), `home`, `schedule`.

**Delegable tasks:** water crops, harvest crops, plant seeds, follow player, go to a place, rest.
- Mira is best at farm tasks (works faster). Tobi can sell your produce for a small bonus (+10%). Wren gives hints and flavor (does not farm; refuses politely).
- Affinity rises by: finishing requested tasks, gifts of liked crops (v1 optional), daily chat (+1 once per day). Falls by: ignoring, gifting disliked items.
- Low mood (<=2): villager refuses tasks once ("Not feeling it today...") and recovers overnight. Never punishing, just flavor.

### 3.8 Villager daily schedule (deterministic)
| Time | Behavior |
|------|----------|
| 06:00-08:00 | At home -> walks to farm/plaza |
| 08:00-18:00 | WANDER near work area or execute player task |
| 18:00-21:00 | Village Square (gossip templates fire between nearby villagers) |
| 21:00+ | Walk home -> SLEEP |
Player tasks always override the schedule; schedule resumes when task completes. Unfinished watering, planting, and harvesting pause at bedtime, then resume at dawn using the current crop state. Following, resting and other temporary actions end for the night.

### 3.9 Progression & goals (v1)
Four tiers of soft goals shown in a Goals panel:
1. **First Harvest** (plant, water, harvest one crop; tutorial-driven)
2. **Friendly Neighbor** (talk to all 3 villagers; give 1 task each)
3. **Tiny Tycoon** (reach 500g, ship 20 crops)
4. **Wanderer** (visit all 5 zones; forage 10 items in the woods)
Completing all 4 unlocks a "Thanks for playing!" screen and keeps free play going.

### 3.10 Zones (each is its own scene; art detail in `07_ASSET_PLAN.md`)
| Zone | Tile | What the player does there |
|---|---|---|
| Z1 Home Farm | 16 | Farm, ship crops, sleep (door to Z3 home), watch villagers work |
| Z2 Village (A: Square, B: Meadow Outskirts) | 16 | Talk to villagers, buy seeds at the stall, overhear gossip, exits to woods and market road |
| Z3 Interiors | 16 | Player home (bed: sleep and save), Mira's home, Tobi's shop, Wren's cottage |
| Z4 Deep Woods | 16 | Forage herbs, berries, mushrooms, wood; calm exploring; Wren's hints; ambient critters (no combat) |
| Z5 Citadel Market | 32 | Rare and rotating seeds, +10% sell prices, travelers with template dialogue |

### 3.11 Foraging (Z4)
Spawn 6-10 forage items per day at fixed spots (data in `data/forage.json`): berry, mushroom, herb, wood. Picking is one tap. Items sell at the shipping bin or Tobi's shop. No tools, no energy, no danger. This is what makes the woods worth visiting after the first time.

### 3.12 Market and travelers (Z5)
- Market stalls: buy seeds (daily rotating stock of 1-2 rare seeds plus the 3 basic ones); sell crops at +10%.
- 3-4 traveler NPCs per day (random from a pool). Template dialogue only, never the LLM. Each has one flavor line per day and an optional "hint" about a crop price.
- Z5 is the only 32x32 zone; the camera zoom is chosen so tiles look the same size on screen (see `07`, section 9).

### 3.13 Villagers across zones
Villagers live in Z2/Z3 and work in Z1. When the player is in another zone, their tasks are **simulated** (see `02_ARCHITECTURE.md` section 15): you can say "water the wheat", walk off to the woods, and the crops are watered when you come back.

### 3.14 Hired helpers (optional progression)
After the first harvest and Village seed-stall intro, visit the stall's help board to hire an NPC with in-game gold. Give them standing instructions to buy seeds, plant, or water designated beds, and pay wages only when work gets done. Hiring does not replace free one-off requests to story villagers or gate the story. See [11 — Hired helpers and NPC chat](11_HIRED_HELPERS_AND_NPC_CHAT.md) for prices, schedules, and safeguards.

### 3.15 Pettable cats and ambient creatures
Add at least one pettable cat near Gran’s porch, with a small wander-and-nap routine and a simple Pet interaction. Birds, butterflies and ducks can add life without introducing animal husbandry. See [12 — Cats and ambient creatures](12_CATS_AND_AMBIENT_CREATURES.md).

## 4. Content scope (v1)
- 5 zones as in 3.10; 3 villagers, 3 crops, 4 forage items, 4 tools, 1 shipping bin, 1 seed stall, 1 market, 1 bed.
- Release order: 1.0 = zones 1-3 (closed test), then zones 4-5 added during the test window (see `05_PHASES_ROADMAP.md`).
- ~30-40 min to see everything once; free play after.

## 5. Out of scope (post-MVP backlog)
Fishing, animal husbandry, combat, seasons, multiplayer, cloud saves, voice, localization, in-app purchases/ads, relationships/romance.

## 6. Tunable data files (no hardcoded balance)
`data/crops.json`, `data/villagers.json` (persona, schedule), `data/prices.json`, `data/dialogue_templates.json`, `data/goals.json`.

## 7. Dialogue template families (zero-LLM)
Task accepted / task done / low mood refusal / greeting by time of day / weather comment / gossip pairs / idle muttering. Each family has 4+ variants per villager so repetition stays low.
