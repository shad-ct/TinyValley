# 10 — Side Quests, Hidden Places, Events, and Everyday Life

Main story: doc 09. Tone, cast, reaction rules: doc 08. This doc is everything the player does *between* story scenes. All of it follows the Cozy Rules (08 section 1): nothing can fail, expire, or be missed forever.

---

## 1. Quest system (rules the code must follow)

### 1.1 Step types (the only mechanics a quest may use)
| Step | Params | Completed when |
|---|---|---|
| `forage` | item, n | player picked up n of item (since the quest started) |
| `harvest` | crop, n | n of crop harvested |
| `plant` | crop, n | n of crop planted |
| `ship` | item, n, distinct_days? | n shipped; `distinct_days` requires different days |
| `deliver` | item, n, npc | handed to npc via the Talk node |
| `gift` | npc, item | gift chip used with item |
| `talk` | npc, node | scripted Talk-node played (the Talk button, not free chat) |
| `visit` | marker, window? | player within 2 tiles; optional `window` = time and weather (`dusk`, `rain`, `night`) |
| `interact` | prop_id | player interacted with the prop |
| `delegate` | npc, action | npc completed that action (chip or free text) |
| `follow` | npc, marker | npc reached marker while following the player |
| `sit` | marker, seconds | "Sit still" button held at marker (real seconds) |
| `wait` | days | n in-game days passed |
Rewards: `gold`, `item`, `keepsake` (display on the Keepsake Shelf), `perk` (see 1.3), `affinity`, `unlock`, `flag`.

### 1.2 States and UI
`locked -> available -> active -> done`. Max 5 active quests appear in the HUD tracker; the rest stay in the Journal. A quest becomes `available` when its unlock condition is true; the player starts it by talking to the giver (never auto-forced unless marked `auto`). Journal text per step is written by hand (below), not by the LLM.

### 1.3 Perks (permanent, small, cozy)
| Perk id | Effect | From |
|---|---|---|
| `mira_row` | +8 self-tended plot tiles at the farm (Mira grows carrots, shares 50% of harvest) | m_h6 or SQ01 |
| `tobi_discount` | -10% seed prices at Tobi's stall | SQ03 |
| `old_pump` | pump auto-waters 6 tiles every morning | SQ15 |
| `mailbox` | daily mail: 1 small gift (seed or 10-30 gold) | SQ07 |
| `forecast` | weather of tomorrow shown on the clock | SQ18 |
| `bell` | ring tin bell: idle villagers gather, mood +1 | m_h3 |
| `plain_chip_wren` | "Say it plainly" chip in Wren chat | w_h9 |
| `market_discount` | +10% sell at Highgate Market | t_h9 |

### 1.4 Quest JSON (for `data/story/quests.json`)
```json
{
  "id": "SQ01",
  "title": "The Gap in the Fence",
  "giver": "mira",
  "unlock": {"day_min": 9, "flags": ["woods_open"]},
  "start_node": "sq01_start",
  "steps": [
    {"id": 1, "type": "forage", "item": "wood", "n": 5, "journal": "Find five bits of wood in the Hushwood."},
    {"id": 2, "type": "deliver", "item": "wood", "n": 5, "npc": "mira", "journal": "Bring the wood to Mira at the fence gap."}
  ],
  "rewards": [{"type": "perk", "id": "mira_row"}, {"type": "affinity", "npc": "mira", "n": 2}],
  "done_flag": "sq01_done"
}
```

### 1.5 Writing rules for quests
1. Every quest has: a **start line**, a **middle nudge** (if idle for 2 days, the giver mentions it once), a **finish line**, and a **Journal entry** per step.
2. Steps must be doable in one to three in-game days. No quest needs more than 8 distinct actions.
3. Every quest rewards at least one **feeling** (a line, a keepsake) not just gold.
4. If an item the quest needs is unavailable (e.g., wood before the woods open), the quest simply isn't offered yet.

---

## 2. Side quests (20)
Format: `ID Name` — giver (zone) — unlock — steps — reward — key lines — art notes.

### Mira
**SQ01 The Gap in the Fence** — Mira (farm) — Day >= 9, `woods_open` — forage 5 wood, deliver to Mira — reward: `mira_row` perk, +2 affinity.
- Start: MIRA (sweat): "Fence has a gap. Mari's hens never got out. They don't exist. Habit."
- Finish: MIRA (happy): "Look at that. Four posts, one dignity. Row's yours, partner."
- Art: Sprout Lands fence tiles; fallback any fence tile. Mira's Row marker `field_mira`.

**SQ02 Carrots for the Cook** — Mira (farm) — Day >= 10 — deliver 3 carrots, ship 10 carrots — reward: 120 gold, keepsake `recipe_carrot_cake`, +2 affinity.
- Start: MIRA (happy): "I make a carrot cake. Mari's recipe. It needs more carrots than I have patience for."
- Middle: MIRA (none): "Three carrots first. Taste test. Then ten, for the festival."
- Finish: MIRA (heart): "Cake's in the oven. It smells like a good decision."
- Art: Honeyfield food props.

**SQ10 Rainy Day Reading** — Mira (interior) — any rain day D5+ (not Day 5) — visit Gran's House at 15:00, talk — reward: +2 affinity, keepsake `cocoa_card`.
- Scene beats: Mira sits curled in Gran's armchair with *A Field Guide to Patience*. 
- MIRA (sleep): "Don't tell the carrots I'm reading. They'll want a story."
- MIRA (none): "Mari wrote in the margins. 'Pay attention' on every page. She was bossy even to books."
- Choice tone (Warm / Playful / Honest) changes one reply line and gives +1 mood.

**SQ15 The Old Pump** — Mira (farm) — SQ01 done — forage 6 wood, `interact` buried pump, wait 1 day — reward: `old_pump` perk, nook 12.
- MIRA (question): "There was a pump behind the house. Mari filled it in. 'Too much work,' she said."
- MIRA (happy): "I think she meant too much work *for one person*."
- Finish: pump clanks to life, water arcs, Mira whoops.
- Art: stone ring prop; fallback: any well tile.

### Tobi
**SQ03 Tobi's Lost Price List** — Tobi (village_a) — Day >= 3 — ship wheat, carrot, pumpkin on 3 different days — reward: 150 gold, `tobi_discount`.
- Start: TOBI (sweat): "I've lost my price list. Between you and me and the ledger: I never wrote it down."
- Middle: TOBI (none): "Wheat, carrot, pumpkin. Three days, three bins. Teach me what the valley is worth."
- Finish: TOBI (happy): "You're a natural. I will now overcharge you slightly less."

**SQ08 Tobi's Famous Stew** — Tobi (village_a) — `woods_open` — forage 3 mushrooms, 1 herb; deliver 1 carrot; wait 1 day — reward: 100 gold, keepsake `recipe_stew`, +2 affinity.
- Start: TOBI (happy): "My famous stew! It has never been tasted. By anyone. By design."
- Finish: TOBI (sweat): "It's... edible. It's actually good. I don't know how I feel."
- Mira joke (if nearby): MIRA (anger): "It has mushrooms in it."  TOBI (none): "Mushrooms of distinction."

### Wren
**SQ04 Wren's Three Riddles** — Wren (woods chain) — starts at `s08_woods_open` — three `visit`/`interact` steps (bridge at dusk, Fourth Stone, Well with a follower) — reward: Letters 4 and 6, nooks 3, 4, 6.
- R1: "A road that sings when the sun goes low, though it has no throat. Stand where the water hums." -> Whistling Bridge, dusk.
- R2: "Three old sisters in a ring, gossiping in moss. Count them, then count again." -> Three Stones, `w_h3`.
- R3: "I hold the dark so light has somewhere to go. Come empty. Bring company." -> Well, `follow` step.
- Journal after each riddle shows Wren's gloss once affinity >= 6; or on demand via the plain chip after `w_h9`. Before that the Journal shows a soft hint: "Water. Dusk. A bridge, maybe."

**SQ09 The Quiet Hour** — Wren (woods) — `woods_open`, Wren affinity >= 3 — `sit` at moss shrine for 60 seconds at dusk — reward: hush-sprite sighting (cutscene), keepsake `sprite_feather`.
- Start: WREN (none): "Be still where the moss is soft. ...Not with your feet. With all of you."
- During: UI shows a calm glowing circle; any movement or tap resets gently ("The wood waits.").
- Finish: [three small lights wake and drift near]. WREN (heart), later: "They like you. Do not tell them I said so."
- Accessibility: the "Sit still" button replaces holding; works with a one-tap toggle.

**SQ16 Moss Shrine Offerings** — Wren (woods) — SQ09 done — `interact` shrine with wheat, carrot, pumpkin (one each) on one day — reward: nook 05 completes, 40 gold, keepsake `moss_lantern`.
- Clue: WREN (none): "A shrine likes variety. A little of each of what your hands have made."
- Finish: three small lights bloom into a ring; moss lanterns glow permanently at dusk in that glade.

### Village (ambient NPCs, template dialogue only)
**SQ05 Hobb's Pumpkin Pies** — Hobb (village_a) — Day >= 3 — deliver 3 pumpkins before Day 26 (soft deadline, no failure) — reward: keepsake `pie_token`, +festival feast dish.
- Start: HOBB (anger): "Festival pies need pumpkins! Mine rotted. Don't ask."
- Middle: HOBB (sweat): "Three pumpkins, friend. I'm a baker, not a miracle."
- Finish: HOBB (happy): "Behold! A pie that argues with other pies!"

**SQ06 Pim's Whisper Chain** — Granny Pim (village_a) — Day >= 3 — `talk` chain: Pim -> Tobi -> Mira -> Wren -> Pim — reward: 80 gold, hint for nook 11.
- Each stop applies a mutation: "new hat" -> "new hat with feathers" -> "a bird on the hat" -> "a dragon on the hat" -> "a dragon in the woods".
- Pim (finish): "I'm only saying what everyone's thinking, dear. A dragon. Obviously."
- Each villager reacts in voice: MIRA: "A dragon? Seen no dragons. Four dry, though."  TOBI: "Dragons are bad for margins."  WREN: "Dragons are only large hush-sprites."

**SQ07 Dill's Lost Letter** — Dill (village_a) — `woods_open` — `visit` Lost Letter Spot (woods), `deliver` letter to Wren — reward: `mailbox` perk, +2 Wren affinity.
- Start: DILL (sweat): "A letter fell out of my bag in the Hushwood. Years ago. The sender was Mari. I'm so sorry."
- Wren, if delivered before `w_h6`: WREN (none): "...Mari. From before. I will read it when the light is soft." (mood +1; no more)
- Wren, if delivered after `w_h6`: she reads it aloud. Content: *"Stop hiding words in riddles, you old stone. I'll understand you anyway. I always did. — M."*
  WREN (heart): "...Well. She did."
- Art: letter sprite; fallback: any small paper icon.

**SQ20 The Postcard Set** — Dill (village_a) — Day >= 11 — `visit` six viewpoints with the "Take a postcard" interact (farm porch bench, village square center, meadow bench, woods overlook, Highgate canal, Gran's House window) — reward: 120 gold, keepsake `postcard_album`.
- DILL (happy): "Six views. One album. Tourism is a gentle business."
- Art: viewpoint markers are plain `Marker2D`s with an interact icon; no new art.

### Highgate Market
**SQ11 The Cog in the Canal** — Juniper (market) — `market_open` — `interact` three canal dredge spots on one day — reward: `seed_golden_pumpkin` x1, keepsake `lucky_cog`.
- Start: JUNIPER (sweat): "My cog fell in the canal. It's brass. It's brave. It's gone."
- Spots: canal_bank_1, canal_bank_2, canal_bank_3 (animated water tiles; ripples show where).
- Finish: JUNIPER (happy): "You found it! Gears are people too. Small, spiky people."
- Art: Summer Plains water animation demo; fallback: static water with a shiny sparkle sprite.

**SQ12 Brindle's Watch Tea** — Brindle (market) — `market_open` — forage 1 herb, 1 berry, 1 mushroom, deliver — reward: access to Gatehouse Roof (nook 08), +2 affinity (Brindle has no hearts; just a thank-you).
- BRINDLE (none): "The watch drinks tea. The tea has gone missing. ...and so it is."
- Finish: BRINDLE (heart): "Come. The roof. I show it to no one. I will show it to you."
- Roof scene: the valley spread out, small lights, the glade glowing faintly in the distance.

**SQ13 Lark's Missing Verse** — Lark (market, Market Days) — `market_open` — `talk` special nodes with Mira, Tobi, Wren (chip "Tell me something true", visible only during this quest) — reward: 100 gold, Lark's Ballad plays at Lantern Night.
- Start: LARK (sweat): "I have a ballad with a hole in it. A true line from each of your neighbors would fill it."
- Mira's line: "Work is easier when someone knows you did it."
- Tobi's line: "I'm better at counting than at saying. But I'm learning."
- Wren's line: "Light is just company that stayed."
- Finish: LARK (happy): "That's it. That's the bridge. I'll sing it when it matters."

**SQ18 Sable's Forecast** — Sable (market Market Days; village_b rainy days) — Day >= 11 — deliver 2 herbs — reward: `forecast` perk.
- SABLE (none): "Rain. Bring a coat. Or not. I can't make you." (weather forecast voice: calm, practical)
- Finish: SABLE (none): "The clock will show tomorrow's sky now. Don't tell the sky I told you."

**SQ19 The Night Market Lanterns** — Juniper/Brindle (market) — random rainy night (E11) — `interact` 5 paper lanterns blown across the market — reward: 80 gold, keepsake `paper_lantern`.
- Atmosphere: rain, glowing stalls, soft jazz-less music tag `market_night` (a gentler variant).
- Finish: the lanterns re-hang in a loop above the canal. Lark hums behind you.

### Everyone
**SQ14 The Recipe Box** — passive (all villagers) — collect keepsakes `recipe_carrot_cake`, `recipe_stew`, `pie_token` — reward: Lantern Night feast table gets extra dishes (visual and +1 mood for all at the festival), 200 gold.
- Journal: "Gran's recipe box has three empty slots. The neighbors might know."

**SQ17 Quill's Paperwork** — Quill (village_a, after `s09_quill_offer`) — wait 2 days after the offer, then `talk` Quill, `deliver` 2 pumpkins (he wants "a good argument for staying") — reward: Quill attends Lantern Night; keepsake `deed_frame`.
- QUILL (sweat): "I... don't actually enjoy it. The buying. I'd rather like to see a lantern."
- QUILL (happy), finish: "I'll be there. Entirely unofficially."
- Art: Quill's sprite = a 32rogues clerk-type if available; fallback a World Build townsfolk.

---

## 3. Hidden places ("Nooks & Crannies", 12)
Journal tab **Nooks**: each is a blank silhouette until you find it. A **rumor** (from a villager or letter) adds a one-line hint; finding it adds a full entry with a short caption.

### 3.1 Table
| # | Name | Zone / marker | How found | Reward | Rumor source |
|---|---|---|---|---|---|
| 01 | Attic Hatch | interior `attic_hatch` | interact the dusty ceiling cord after Day 8 | Letter 7, keepsake `old_pillow` | Mira: "Mari had an attic. I never got up there." |
| 02 | Hollow Stump | woods `hollow_stump` | interact a stump with a tiny door | Letter 3, 3 berries | Pim: "There's a stump in the Hushwood. Mari used to wave at it." |
| 03 | Whistling Bridge | village_b `whistling_bridge` | stand at dusk (SQ04 R1) | Letter 4, riddle 1 done | Wren's riddle |
| 04 | The Fourth Stone | woods `three_stones` | count again (w_h3) | Letter 6, riddle 2 done | Wren's riddle |
| 05 | Moss Shrine | woods `moss_shrine` | SQ09 + SQ16 | keepsake `moss_lantern`; hush-sprites | Wren in SQ09 |
| 06 | Lantern Well | woods `lantern_well` | bring a follower (SQ04 R3) | main story | Wren's riddle |
| 07 | Gatekeeper's Niche | market `gatekeepers_niche` | interact the hollow in the old gate | Letter 5 | Brindle: "The old gate has a hollow. Pebbles, mostly." |
| 08 | Gatehouse Roof | market `gatehouse_roof` | SQ12 reward | the valley view scene | Brindle |
| 09 | Rain Garden | village_b `rain_garden` | rain day only | keepsake `rain_blossom`, mood +1 for all | Sable: "There are flowers that only open for rain." |
| 10 | Fairy Ring | woods `fairy_ring` | mushroom ring appears 21:00-24:00 | +2 mushrooms forage daily (perk) | Marn's tall tale |
| 11 | Under the Seed Stall | village_a `seed_stall_under` | interact a loose plank | 60 gold and a very old marble | SQ06 hint |
| 12 | The Old Pump | farm `old_pump` | SQ15 | `old_pump` perk | Mira |

### 3.2 Short captions (shown once found)
1. **Attic Hatch:** "Dust, string lights, and a box of unposted letters. The stairs are older than her knees."
2. **Hollow Stump:** "A tiny door and a tiny hook. Someone wanted a place to leave things for the woods."
3. **Whistling Bridge:** "At dusk the planks hum a minor chord. It sounds happy, which is odd."
4. **The Fourth Stone:** "They were never three. They were always four. Gran enjoyed that."
5. **Moss Shrine:** "A circle of stones, a bowl, and a very polite silence."
6. **Lantern Well:** "A dry well and an empty hook. Somewhere in this valley is a light waiting for company."
7. **Gatekeeper's Niche:** "A hollow in the old gate. Children leave pebbles here. Gran left a receipt."
8. **Gatehouse Roof:** "The whole valley, small as a postcard, with one patch of dark that is almost a glade."
9. **Rain Garden:** "Blossoms that only open for rain, as if they're shy of the sun."
10. **Fairy Ring:** "Mushrooms in a perfect ring. The hush-sprites hold their lanterns here."
11. **Under the Seed Stall:** "A purse, an old marble, and thirty years of other people's forgotten things."
12. **The Old Pump:** "Back from the dead. Water arcs, Mira whoops, and the carrots look pleased."

### 3.3 Progress milestones
| Found | Reward |
|---|---|
| 4 | Pim's keepsake `nosy_neighbor_badge`; Pim hints one more nook every other day |
| 8 | Tobi gives a "nook map": Journal shows silhouettes of unfound nooks on each zone's mini-map |
| 12 | Unlocks the **Two Cups** ending beat (doc 09 section 9.2) |

### 3.4 Discovery rules
- Every nook has an **interact prop** (or a time/weather window) and always a visual cue (glint, light, sound) that a player walking by will notice.
- None is behind a skill check. If a nook is time-gated (dusk, rain, night), the Journal tells the player the window once a rumor is known.
- A found nook is never lost: the Journal keeps the caption and the marker on the zone map.

---

## 4. Keepsakes and the Keepsake Shelf
A shelf in Gran's House displays keepsakes as small icons (no placement mechanic). It fills from left to right in the order found; each icon has a tooltip with its one-line memory.
| Keepsake | From | Tooltip |
|---|---|---|
| `old_pillow` | nook 01 | "Mari's reading pillow. Smells of cinnamon." |
| `recipe_carrot_cake` | SQ02 | "Mira's cake. It forgives burnt edges." |
| `recipe_stew` | SQ08 | "Tobi's stew. Surprisingly good." |
| `pie_token` | SQ05 | "Hobb's pie. Argues with other pies." |
| `cocoa_card` | SQ10 | "A rainy day and a borrowed armchair." |
| `sprite_feather` | SQ09 | "Light as a hush-sprite's opinion." |
| `moss_lantern` | SQ16 | "A moss glow that only shows in the dark." |
| `lucky_cog` | SQ11 | "Brass, brave, back." |
| `paper_lantern` | SQ19 | "A lantern that outlasted the rain." |
| `postcard_album` | SQ20 | "Six views of home." |
| `deed_frame` | SQ17 | "A deed Quill never filed." |
| `rain_blossom` | nook 09 | "Opens for rain only." |
| `ribbon_best_crop` | s15 | "A ribbon, a promise." |
| `keepsake_form` | m_h9 | "Mira's form. In her own handwriting." |
| `two_cups` | ending | "Two cups. One steaming. One waiting." |

---

## 5. Everyday life: ambient lines
Template-only. Each NPC has 3 seed lines for each use; the agent writes variants (4+ each) in the same voice.

| NPC | Greeting (morning) | Idle | Farewell |
|---|---|---|---|
| **Dill** | "Late! Always late! Morning!" | "I swear I had a letter for someone." | "Back to the bag. Bye!" |
| **Hobb** | "Pies! The only honest food!" | "If it isn't golden, it isn't done." | "Take a roll. Take two. Don't tell me." |
| **Granny Pim** | "I'm only saying what everyone's thinking, dear." | "That one? Eight years in the same coat." | "Come back with news. Or bring your own." |
| **Brindle** | "State your name and mood. ...and so it is." | "The gate stands. So do I." | "Walk well. And so it is." |
| **Juniper** | "Cogs! Gears! Sprockets! Hello!" | "Humming is thinking in tune." | "If you see a brass thing, it's mine." |
| **Lark** | "A song for the morning? Or a pun?" | "Rhymes are cheaper than bread." | "Remember: every ending is a tune." |
| **Quill** | "Good morning. I'm not selling. Truly." | "The valley has a pleasant slope." | "Good day. Do mind the mud." |
| **Sable** | "The sky has opinions." | "Rain. Or not. I rarely say 'or not.'" | "Bring a coat." |
| **Marn** | "Sample? It's mostly cheese." | "My cheese has seen things." | "Come again! It'll be riper." |
| **Ferris** | "Ahoy, landlubber. Yes, I know." | "I once sailed this very canal. Don't check." | "Fair winds. Fair canals." |

### 5.1 Daily variation rules
- Each NPC's lines are weighted by **weather, time, and recent events**, never random from the whole set.
- Players can ask ambient NPCs "any news?" (a chip) to get **one rumor** per day (nook hint, gossip, or a quest hint).
- Ambient NPCs never repeat the same line twice in a row.

---

## 6. Daily events (`data/story/events.json`)
Rules: max one event per day; none on days with a story scene; each can trigger **at most 3 times** in a playthrough (fresh each time via variants). Odds are per-day.

| ID | Event | Trigger | Effect | Odds |
|---|---|---|---|---|
| E01 | Fog Morning | random, any zone | visual haze until 09:00; Mira whispers "like walking through milk" | 8% |
| E02 | Rainbow After Rain | day after a rain day | all NPC mood +1, a rainbow sprite over the farm | 40% after rain |
| E03 | Bard Day | Market Day (D14, D21 + after D28) | Lark appears at Z5 canal or Z2 square; plays an idle song | 60% |
| E04 | Mira's Baking Day | Mira affinity >= 5, rain day | Mira leaves a slice of carrot cake in the mailbox (gift item, +mood) | 50% on rain |
| E05 | Tobi's Flash Sale | D>=7, non-festival day | seeds -10% for one day, Tobi shouts "SALE!" at noon | 12% |
| E06 | Dill's Mail Mix-up | D>=8 | Dill delivers a letter to the wrong house; the player carries it (3-minute mini-chain, 30 gold) | 10% |
| E07 | Firefly Night | woods, dusk, dry day | +2 forage items spawn near the glade; hush-sprites visible | 15% |
| E08 | Pim's Hot Gossip | any day in village_a | Pim gives a hint for one unfound nook | 20% |
| E09 | Hobb's Burnt Batch | D>=5 | free "smoky pie" in the square; mood +1 for all who eat | 8% |
| E10 | Wren's Quiet Morning | any, before 09:00, `met_wren` | Wren sits on the meadow bench; chatting gives +1 affinity that doesn't count against the daily limit | 10% |
| E11 | Moonlit Market | rain, night, `market_open` | Z5 night variant; SQ19 available | 25% on rain |
| E12 | Hush-sprite Visit | `sprite_feather` owned | a sprite follows the player for one in-game hour; forage items drop 25% more | 10% |

### 6.1 Special calendar days
| Day | Name | What changes |
|---|---|---|
| 7 | Market Day 1 | Square busy (doc 09 s06) |
| 14 | Market Day 2 | Bard day likely; Quill's offer in the evening |
| 21 | Market Day 3 | Highgate packed; Sable and Lark present |
| 22 | Festival Announce | prep chatter; decorations appear each evening |
| 27 | Crop Show | doc 09 s15 |
| 28 | Lantern Night | doc 09 s16 |

### 6.2 Festival prep decorations (progressive, art-free)
Each evening Day 22-27 one set of **string lights** (a tinted sprite row) is added to a building in the Square or farm. By Day 27 the whole Square glows. No new assets: use Honeyfield lantern props or tinted dots.

---

## 7. Post-game: Quiet Days (Day 29+)
- The clock keeps running; weather random; Market Day every 7th day; **Lantern Night repeats every 28 days** (shorter scene, same lighting).
- **Dialogue refresh:** each villager gains 8 new greetings (`post_game`), plus reactions that reference the festival (Mira: "Did you see how bright it was?").
- **Wren speaks plainly** more often; riddles remain, optional.
- **Cozy Log:** a Journal tab tracking: all hearts to 10, 20 side quests, 12 nooks, 8 letters, 15 keepsakes. Completing 100% unlocks keepsake `tin_bell_charm` and a one-line credits stinger: "The valley kept showing up."
- **Hearts continue to 10** (a single small gift line at 10; no new scenes required).
- **New letters:** none. The game ends cleanly; Letter 8 is the last.

---

## 8. Quest-to-system map (for programmers)
| System | Required by |
|---|---|
| `StoryManager` (autoload) | scenes, flags, journal, quest state, `SceneRunner` |
| `QuestManager` | step types, rewards, Journal text |
| `DialogueStore` | greeting/reaction matrices (08 section 9), event reactions |
| `InteractableProp` scene | nook props, notes, mailbox, bell, pump, shrine, stump |
| `KeepsakeShelf` prop | displays collected keepsakes |
| `NPCOfflineSim` | tasks continue when the player is away (doc 02 section 15) |
| `EventScheduler` | rolls daily events (section 6) at day start |
| `SitHold` button | SQ09 "Quiet Hour" |
| `Journal` UI | doc 03 (Journal screen) |
Persistence: flags, quests, found nooks, letters, keepsakes, affinity, mood, memories, event counters go in `save_slot_1.json` under `"story": {...}` (schema in doc 02 section 5, extended below).
```json
"story": {
  "flags": ["intro_done", "tin_opened", "met_mira"],
  "quests": {"SQ01": {"state": "active", "step": 1}},
  "nooks": [1, 2, 3],
  "letters": [1, 2],
  "keepsakes": ["recipe_carrot_cake"],
  "event_counts": {"E01": 1},
  "epilogue_focus": ""
}
```

---

## 9. Markers per zone (so art, code, and scripts agree)
| Zone | Markers |
|---|---|
| `farm` | `spawn_default`, `home_door`, `bin`, `pond`, `field_main`, `field_mira`, `porch_bench`, `bell`, `old_pump`, `mailbox`, `fence_gap`, `portal_village_a`, `postcard_farm_bench` |
| `village_a` | `spawn_default`, `square_center`, `seed_stall`, `tobi_shop_door`, `bakery`, `post_office`, `wren_cottage_door`, `seed_stall_under`, `portal_farm`, `portal_village_b`, `postcard_square` |
| `village_b` | `spawn_default`, `whistling_bridge`, `rain_garden`, `meadow_bench`, `woods_gate`, `market_road`, `portal_village_a`, `portal_woods`, `portal_market`, `postcard_meadow` |
| `interior` | `home_kitchen`, `home_bed`, `home_bookshelf`, `attic_hatch`, `keepsake_shelf`, `mira_home`, `tobi_front`, `tobi_back`, `wren_cottage`, `postcard_window` |
| `woods` | `spawn_default`, `forage_01..10`, `hollow_stump`, `three_stones`, `moss_shrine`, `fairy_ring`, `lantern_well`, `lost_letter_spot`, `woods_overlook`, `portal_village_b` |
| `market` | `spawn_default`, `gate`, `stalls_row`, `canal_bank_1..3`, `gatekeepers_niche`, `gatehouse_door`, `gatehouse_roof`, `lantern_paper_1..5`, `portal_village_b` |
Rule: **a marker name is the contract**. Scripts and code refer to markers, never to coordinates.

## 10. Art needs and fallbacks (for the audit step in doc 07)
| Need | Preferred pack | Fallback if the audit says no |
|---|---|---|
| Hush-sprites | Mystic Woods critters (recolored, glow) | tinted dot with a soft light |
| Fourth stone / Moss Shrine | Pixel Crawler exteriors, Cainos stones | any stone tile + interact icon |
| Whistling Bridge | Summer Village / Cozy Valley bridge | a plank over the stream tile |
| Paper lanterns | Honeyfield props or a tinted small sprite | glowing circle |
| Mira's Row, old pump | Sprout Lands soil, fence; Honeyfield well props | any well or tinted barrel |
| Keepsake icons (16) | Honeyfield icons | simple self-drawn 16x16 icons |
| Quill, Brindle, Lark, Sable, Juniper | 32rogues (Z5) and Summer Plains character demo | World Build character reskin |
| Village NPCs (Dill, Hobb, Pim) | World Build Character Pack | tinted palettes of Mira/Tobi/Wren sprites |
| Rain Garden blossoms | Shining Fields flowers | Sprout Lands flowers |
| Fairy ring mushrooms | Mystic Woods / Cainos plants | tinted tile |
| String lights | Honeyfield props | row of glowing dots |

## 11. Checklist for any new side content
- [ ] ID unique; quest state and flags in `flags.json`.
- [ ] Uses step types in section 1.1 only.
- [ ] Cannot fail; cannot expire.
- [ ] Reward includes a feeling (line, keepsake), not just gold.
- [ ] Fits the zone unlock order (doc 09 section 2).
- [ ] Journal entries written for each step.
- [ ] Voice check against 08 section 5.
- [ ] Art listed with a fallback (section 10).

---

## 12. Completion pass: quest scripts, nooks, and event scenes

This section turns the quest outlines above into the authored interaction contract. It adds no new systems or assets. Existing props, markers, crops, forage items, dialogue choices, and rewards are enough. Quests never expire; text that mentions a day is an earliest unlock or a festival target, not a deadline.

### 12.1 Quest safety and state rules

1. **Quest progress is event-based.** Only the matching harvest, forage, ship, deliver, visit, interact, talk, follow, sit, or wait event advances a step. LLM replies never advance it.
2. **Deliveries are explicit.** A deliver step consumes the specified quantity only after the player selects the quest's Talk option and confirms. If the backpack lacks the quantity, show the remaining amount without consuming anything.
3. **Shipping quests count actual bin sales.** An item sold at Tobi's or Highgate does not satisfy a `ship` step. A partial ship is retained; a `distinct_days` step records unique in-game dates.
4. **Forage quests count new pickups after activation.** Items already in the backpack may be delivered only when the quest specifies a deliver step; they do not retroactively satisfy forage.
5. **Time windows repeat.** Dusk, rain, and night conditions recur. If a scene is missed, the marker remains and the Journal names the next window.
6. **No quest can be permanently blocked by an NPC schedule.** If the giver is home, asleep, or in another zone, a Talk marker appears at the giver's usual public location. It does not teleport the NPC into the scene.
7. **No day-based quest fails.** SQ05's “before Day 26” wording is flavor: Hobb still accepts pumpkins after Day 26 and bakes the pie for the next festival. The same rule applies to every festival-target quest.
8. **Skip and replay.** A quest scene can be skipped. Its default branch applies all progress, the Journal recap is added, and a one-line version remains in Talk for the rest of the day.

### 12.2 Quest dialogue keys and shared scene shape

Each quest uses the same five authored nodes, even when one is only a one-line nudge:

| Node | Stable key pattern | Behavior |
|---|---|---|
| Start | `story.sq##_start.*` | Giver explains the small problem; opens the Journal entry |
| Step update | `story.sq##_step##_*` | One line on first progress and a Journal update; no repeated popup per item |
| Nudge | `story.sq##_nudge.*` | One gentle reminder after two sleeps; then no more until progress changes |
| Finish | `story.sq##_finish.*` | Object/action payoff, reward, one relationship line, done flag |
| Afterward | `dialogue.<npc>.sq##_after.*` | A short optional line when revisited; no extra rewards |

### 12.3 Completed quest scripts and Journal text

The quest start/finish lines already listed in section 2 remain canonical. The beats below fill in the missing action, nudge, payoff, and Journal details.

#### SQ01 — The Gap in the Fence

- **Start:** At the fence gap, Mira pins a bent twig across the opening to demonstrate the problem. “See? That is not a fence. That is a suggestion.” She explains that Mari used to leave the space open for the imaginary hens.
- **Journal:** “Gather five pieces of wood in the Hushwood. Mira will mend the gap with you.” Step 2: “Bring the five pieces to Mira at the fence.”
- **Progress:** First wood pickup: Mira's next Talk line is “One post's worth. Good.” At five, a small fence icon appears above the deliver chip.
- **Nudge:** “No rush. The imaginary hens have excellent manners.”
- **Finish:** Mira and the player set four posts. The fence stops one tile short, leaving a deliberate gate. Mira hands the player a seedling for the new row. Award `mira_row`, +2 affinity (within daily cap), and set `sq01_done`.
- **Afterward:** “The gap is a gate now. Much less philosophical.”

#### SQ02 — Carrots for the Cook

- **Start:** Mira shows the recipe card, with a carrot stain over one ingredient. “Gran wrote ‘enough carrots.’ She knew that was unhelpful.”
- **Journal:** “Bring Mira three carrots for a test cake.” Step 2: “Ship ten carrots on any days you like; Hobb will save the best one for the recipe box.”
- **Middle:** After the three-carrot delivery, Mira takes one bite of the test cake. “Needs more cinnamon. Or fewer opinions from Tobi.” The shipping amount can be completed over any number of days.
- **Nudge:** “The recipe card is still here. It is patient. I am practicing.”
- **Finish:** Hobb delivers a small cake to the farm. Mira cuts it unevenly and gives the larger piece to the player. Add `recipe_carrot_cake`, 120 gold, +2 Mira affinity, and `sq02_done`.
- **Afterward:** “The burnt edge is the best bit. Don't tell Hobb.”

#### SQ03 — Tobi's Lost Price List

- **Start:** Tobi turns an empty clipboard over twice. “My price list has disappeared. It may never have existed. We will investigate with commerce.”
- **Journal:** “Ship wheat on one day, carrots on another, and pumpkins on a third. The bin's day summary records each shipment.”
- **Middle:** On the first and second qualifying day, Tobi checks his clipboard and adds a handwritten column: “The valley sells what it grows.”
- **Nudge:** “The clipboard remains blank. It has grown comfortable with the arrangement.”
- **Finish:** Tobi writes the three crop names in a real ledger and lowers the seed price. “There. A list with proof behind it.” Award 150 gold, `tobi_discount`, +1 Tobi affinity, and `sq03_done`.
- **Afterward:** “The list is on the wall. I checked twice. It stayed.”

#### SQ04 — Wren's Three Riddles

- **Start:** Wren hands over a folded scrap with three empty circles. “Three places. The wood will tell you where. It is not a loud teacher.”
- **Riddle 1 Journal:** “Find the Whistling Bridge at dusk in the Meadow Outskirts. Listen where the water passes under it.” At the marker, the planks hum; add Letter 4 and nook 03. Wren says, “It is happy to be heard.”
- **Riddle 2 Journal:** “At the Three Stones, count the ring, then look once more.” This step can only be completed through `w_h3`; if Wren's heart event is not ready, the step stays active and Wren reminds the player that the stones will wait. Add Letter 6 and nook 04 when the fourth stone is found.
- **Riddle 3 Journal:** “Bring a neighbor to the Lantern Well at dusk. The path is on your map.” Complete when a follower reaches the marker; use the companion-specific blocking from doc 09 section 12.5. Add nook 06 and start the main Well scene.
- **Nudge:** Wren gives only the current riddle's next visual clue; never repeats all three at once.
- **Finish:** “Three circles. Three answers. One road home.” Complete the quest after `well_found`; no duplicate letter or nook reward.

#### SQ05 — Hobb's Pumpkin Pies

- **Start:** Hobb's oven gives one small puff of flour. He points at a pie tin. “The festival needs three pumpkins. The pie needs one. My arithmetic has become emotional.”
- **Journal:** “Deliver three pumpkins to Hobb. He will keep the recipe ready until you have them.” No deadline and no crop can spoil.
- **Middle/nudge:** Hobb taps the empty tin: “It is still a tin. It is not judging you.”
- **Finish:** Hobb bakes a pie with the player nearby. If pumpkins are unavailable, the oven scene waits until delivery; no ingredient is taken on opening. Award `pie_token`, add the pie to the Lantern Night feast, +1 affinity with Hobb (ambient-only relationship value), and set `sq05_done`.
- **Afterward:** “I have named it the Patient Pie. It has earned the title.”

#### SQ06 — Pim's Whisper Chain

- **Start:** Pim leans close. “I heard a thing. The thing has a hat. Find out what kind.” Start mutation string at `new_hat`.
- **Journal:** “Carry Pim's rumor to Tobi, Mira, and Wren, then return to Pim. Each retelling changes one detail.”
- **Tobi node:** “A new hat? Excellent. Hats have a strong resale value.” Set `hat_with_feathers`.
- **Mira node:** “A bird on a hat? I hope it has a dry place to stand.” Set `bird_on_hat`.
- **Wren node:** “A dragon in the wood? Perhaps a very large hush-sprite.” Set `dragon_in_woods`.
- **Finish at Pim:** She pauses, looks at the woods, and says, “Well. If you see it, ask whether it likes hats.” Award 80 gold, the `nosy_neighbor_badge` keepsake at the four-nook milestone if not already granted, and the hint for nook 11. Set `sq06_done`.
- **Afterward:** Pim occasionally asks, “Any word from the dragon?” but never claims one exists.

#### SQ07 — Dill's Lost Letter

- **Start:** Dill recognizes the old paper at the post office and becomes unusually still. “I lost this years ago. It has Mari's writing. I should have looked sooner.”
- **Journal:** “Visit `lost_letter_spot` in the Hushwood, then bring the sealed note to Wren.” The note is a quest object, not one of Gran's eight Journal letters.
- **At the spot:** The envelope is tucked beneath a flat stone, dry despite the moss. Add a small paper icon to the inventory quest slot and show the first visit line: “Someone left it where the path becomes quiet.”
- **Wren delivery before/after `w_h6`:** Use the two canonical responses in section 2; the letter's quoted content appears only after Wren has spoken about forgetting. Never force Wren to read it aloud.
- **Nudge:** Dill apologizes once: “The bag is checked. The letter is the important part.”
- **Finish:** Award `mailbox`, +2 Wren affinity (subject to daily cap), set `sq07_done`. First daily mail is a small seed bundle or 10–30 gold; never a required story item.
- **Afterward:** Wren: “Mari wrote on both sides. She always did.”

#### SQ08 — Tobi's Famous Stew

- **Start:** Tobi lays out a recipe with one ingredient crossed out and rewritten. “I have made this stew many times. In theory.”
- **Journal:** “Gather three mushrooms and one herb, bring them to Tobi, then bring one carrot. Sleep once while he cooks.”
- **Middle:** After the first delivery, Tobi keeps the mushrooms in separate bowls. “They are easier to appreciate individually.” After the carrot, he places the recipe beside the pot.
- **Nudge:** “The pot is ready. It is waiting with professional patience.”
- **Finish:** Tobi tastes the stew; Mira (if present) takes a spoonful and says, “It is good. That is inconvenient.” Tobi quietly writes “good” on the recipe. Award 100 gold, `recipe_stew`, +2 Tobi affinity, and `sq08_done`.
- **Afterward:** Tobi offers the recipe to anyone who asks, but does not give a second keepsake.

#### SQ09 — The Quiet Hour

- **Start:** At the Moss Shrine, Wren leaves a berry in the bowl. “We can sit without solving anything.”
- **Journal:** “Use Sit Still at the Moss Shrine for one uninterrupted real-time minute. The button toggles the sit; no finger needs to be held down.”
- **While sitting:** A soft circle grows around the player. Ambient sound lowers. If the player moves, the progress pauses and a small text says “The wood waits.” It does not reset completed seconds.
- **Nudge:** Wren: “One minute is a very small forest.”
- **Finish:** Three dim lights drift near the bowl, then settle in the trees. Wren pretends not to watch them. Award `sprite_feather`, set `sq09_done`, and add the hush-sprite Journal entry.
- **Afterward:** “They come when they like. That is how you know they are guests.”

#### SQ10 — Rainy Day Reading

- **Start:** On any rain day after the tutorial, find Mira curled in Gran's armchair with the field guide. “I am checking a fact. The book has chapters, so it is taking a while.”
- **Journal:** “Visit Gran's House while it is raining and talk to Mira. If you miss today, the next rainy day works.”
- **Scene:** Mira reads a margin note aloud: “Pay attention.” She turns the book around. On the next page Mari wrote, “Especially when you are resting.”
- **CHOICE:** [Warm] “She knew you well.” -> affinity(mira,+1); [Playful] “The book is giving orders.” -> mood(mira,+1); [Honest] “You can stay as long as you like.” -> affinity(mira,+1). All branches continue: “I think I'll finish the chapter.”
- **Finish:** Add `cocoa_card`, +2 affinity (daily cap applies), set `sq10_done`. The rain scene adds a warm room tint only; no new art is required.
- **Afterward:** “The book has one chapter left. It is a very long chapter.”

#### SQ11 — The Cog in the Canal

- **Start:** Juniper points to three ripples. “Brass cog, small teeth, larger personality. It went in somewhere between here and here.”
- **Journal:** “Check the three marked canal banks on the same day. If it rains or night comes first, the ripples return tomorrow.”
- **At each bank:** First bank: a fish bubble. Second: a clink beneath the edge. Third: the cog rolls into view. No fishing or water tool is required.
- **Nudge:** Juniper: “The canal is not deep. My confidence is.”
- **Finish:** Juniper fits the cog into a hand-cranked music box; it plays three uneven notes. Award `seed_golden_pumpkin` x1, `lucky_cog`, and `sq11_done`.
- **Afterward:** “It is a gear. It is a friend. It is currently employed.”

#### SQ12 — Brindle's Watch Tea

- **Start:** Brindle stands at the gatehouse with an empty cup. “The watch tea is missing. The watch is still here. And so it is.”
- **Journal:** “Bring Brindle one herb, one berry, and one mushroom. The ingredients may be gathered on different days.”
- **Middle:** Brindle identifies each ingredient with formal seriousness; after the second: “A balanced supply. The cup is optimistic.”
- **Nudge:** “The tea leaves remain patient. I have followed their example.”
- **Finish:** Brindle brews the tea and invites the player to the Gatehouse Roof, opening nook 08. “There is a view here I have kept for myself. I can share it now.” Add the roof scene, +2 Brindle thanks points (flavor only), and `sq12_done`.
- **Afterward:** The roof remains accessible from `gatehouse_roof`; no second delivery is required.

#### SQ13 — Lark's Missing Verse

- **Start:** Lark sings a tune with a held pause where a line should be. “A song can have a hole. It is still a song. I would like help with the hole.”
- **Journal:** “Ask Mira, Tobi, and Wren for one true sentence using the quest-only Talk chip. Bring the three lines back to Lark.”
- **Mira:** “Work is easier when someone knows you did it.”
- **Tobi:** “I'm better at counting than at saying. But I'm learning.”
- **Wren:** “Light is just company that stayed.”
- **Finish:** Lark writes each sentence in the notebook and sings the completed verse once, softly. Award 100 gold, set `larks_ballad`, and `sq13_done`.
- **Festival payoff:** Use the ballad performance in doc 09. If unfinished, Lark hums the melody without the new lyric.

#### SQ14 — The Recipe Box

- **Start:** The recipe box is found in Gran's kitchen. Three shallow spaces are labeled “something sweet,” “something warm,” and “something for sharing.” The Journal supplies a short hint for each missing keepsake.
- **Journal:** “Collect Mira's carrot cake recipe, Tobi's stew recipe, and Hobb's pie token. No delivery or extra cooking is required.”
- **Progress:** The recipe-box lid opens one notch for each keepsake. It never consumes a keepsake.
- **Finish:** When all three are registered, the box releases a folded linen napkin embroidered with a tiny lantern. Award 200 gold, add `recipe_box_cloth` keepsake, and set `sq14_done`. At Lantern Night, add three visual dishes and +1 mood to each present villager.
- **Afterward:** “The box is full. There is still room on the table.”

#### SQ15 — The Old Pump

- **Start:** Mira finds a round stone edge under the dirt near the old pump marker. “Gran covered this. She said it took too much work for one person.”
- **Journal:** “Bring Mira six wood at the pump. Sleep once so she can brace the handle, then interact with the pump.”
- **Middle:** Mira lays out the wood and asks the player to hold the handle steady. The scene is an interaction montage: lift, brace, turn. No tool durability or strength check.
- **Nudge:** “The pump can wait until tomorrow. I checked.”
- **Finish:** Water arcs into the small irrigation channel. Mira laughs, then sits on the stone edge. Award `old_pump`, nook 12, +1 affinity, and `sq15_done`.
- **Afterward:** The pump waters six marked tiles each morning. It never waters crops outside its radius and never replaces hand watering elsewhere.

#### SQ16 — Moss Shrine Offerings

- **Start:** After SQ09, Wren gestures to three shallow bowls. “A little of each. Not a price. A hello.”
- **Journal:** “Offer one wheat, one carrot, and one pumpkin at the Moss Shrine on any day. Confirm before the items are consumed.”
- **Middle:** Each item leaves a tiny colored light. If an item is missing, the bowl waits; partial offerings persist across days and are not lost.
- **Nudge:** Wren: “The empty bowl is not impatient.”
- **Finish:** The lights form a small ring above the moss. Award `moss_lantern`, 40 gold, nook 05, and `sq16_done`.
- **Afterward:** The lantern glow appears at dusk in the glade; this is a tint on an existing prop.

#### SQ17 — Quill's Paperwork

- **Start:** After the sale refusal and two day transitions, Quill waits by the village square with an unsigned form. “I have been reviewing my offer. I dislike the word ‘reviewing.’ It sounds as if I am trying to sell it again.”
- **Journal:** “Talk to Quill, then bring him two pumpkins. He wants a reason to stay for Lantern Night.”
- **Middle:** On delivery, Quill starts writing “The land is…” and stops. “No. That is how the form begins. I want to write about the people.”
- **Nudge:** “The form can wait. I have learned that from the farm.”
- **Finish:** Quill crosses out “purchase” and writes “visitor” on the card. “I will come as myself. That is less official and much harder.” Award `deed_frame`, set `quill_attends`, and `sq17_done`.
- **Afterward:** Quill's greeting changes to a valley observation; he never repeats the purchase offer.

#### SQ18 — Sable's Forecast

- **Start:** Sable studies the sky from the meadow or market. “The clouds are bringing rain. I have asked them to be polite.”
- **Journal:** “Bring Sable two herbs. Once she has them, tomorrow's weather appears beside the clock.”
- **Middle:** After delivery, Sable presses two herbs between paper. “One for the page. One for the tea. Forecasts need both.”
- **Nudge:** “The weather will arrive whether we guess or not.”
- **Finish:** Award `forecast`, set `sq18_done`; Sable gives tomorrow's weather without certainty language (“Likely rain” / “Likely sun”). If random weather differs, the UI says “The sky changed its mind.”
- **Afterward:** One forecast per day; the perk does not promise a perfect prediction.

#### SQ19 — The Night Market Lanterns

- **Start:** During any rainy night after Highgate opens, Juniper chases paper lanterns along the canal. “Five lanterns escaped. They are paper. They cannot be held responsible.”
- **Journal:** “Pick up the five paper lanterns marked by glints. If the rain stops or the night ends, they return on the next rainy night.”
- **At each marker:** Juniper says one short line: “One rescued.” / “Two have reconsidered their journey.” / “Three are no longer a fleet.” / “Four. The canal is losing.” / “Five. I have negotiated with the weather.”
- **Finish:** Brindle rehangs them; Lark hums. Award `paper_lantern`, 80 gold, and `sq19_done`.
- **Afterward:** Lanterns hang above the canal on future rainy nights, using existing lantern props or glow dots.

#### SQ20 — The Postcard Set

- **Start:** Dill finds a blank album beneath the post office counter. “Six places. Six cards. One stamp. I have misplaced the stamp, but that is not relevant.”
- **Journal:** “Use Take Postcard at the farm bench, square, meadow bench, woods overlook, Highgate canal, and Gran's House window. You can collect them in any order.”
- **Progress:** The Journal lists six views with small silhouettes. Interact only once per marker; duplicate visits show the captured caption and do not consume a day.
- **Nudge:** Dill: “The album is not in a hurry. It is an album.”
- **Finish:** The album opens to a hand-drawn map showing the little walking loop between zones. Award `postcard_album`, 120 gold, and `sq20_done`.
- **Afterward:** The six captions remain readable from the album; no photograph asset or camera permission is needed.

### 12.4 Hidden-place discovery beats

Every nook is a small narrative payoff. When the player has heard its rumor, show its marker hint. When discovered, set `nook_##`, record the caption, and grant rewards once. The following scripts are optional one- or two-box moments; they never block movement.

| Nook | Discovery beat | Follow-up line / record |
|---|---|---|
| 01 Attic Hatch | The cord lowers a narrow stair. A pillow sits beside a box of unposted letters. | “The attic smells of dust and cinnamon.” Add Letter 7 and `old_pillow`. |
| 02 Hollow Stump | A tiny door swings inward; a berry rests on the sill. | “The woods had a mailbox before the village did.” Add Letter 3 and three berries. |
| 03 Whistling Bridge | At dusk, a low chord moves through the bridge planks. | “The bridge keeps the sound for whoever stops.” Add Letter 4 and mark Riddle 1. |
| 04 The Fourth Stone | The hidden stone has a seam shaped like a smile. | “Four. Mari was right. Wren is allowed to be right too.” Add Letter 6 and mark Riddle 2. |
| 05 Moss Shrine | After SQ09 and SQ16, the offering lights settle over the bowl. | “A small place can hold a great deal of quiet.” Add `moss_lantern`. |
| 06 Lantern Well | With a companion present, one light appears beneath the hook. | “The Well was waiting for people, not water.” Start/complete the matching SQ04 step and the main Well scene. |
| 07 Gatekeeper's Niche | A receipt is folded behind a loose gate stone. | “Paid in full. The ink has faded, not the decision.” Add Letter 5. |
| 08 Gatehouse Roof | Brindle opens the roof door after the tea quest. | “From here, the valley fits in one quiet breath.” Add a postcard view, no second reward. |
| 09 Rain Garden | On a rainy day, flowers open one by one along the path. | “The blossoms keep a little water in their cups.” Add `rain_blossom`; mood +1 once for each main villager. |
| 10 Fairy Ring | The circle appears between 21:00 and midnight. The player can approach slowly or simply interact. | “Nobody says hello. Three tiny lights blink instead.” Add the daily +2 mushroom forage perk. |
| 11 Under the Seed Stall | A loose plank reveals an old marble and a purse with 60 gold. | “A child left the marble. Someone left enough to buy a seed.” Add gold and the marble keepsake; hint comes from SQ06. |
| 12 The Old Pump | After SQ15, the handle turns without a squeak. | “The water reaches the row that waited longest.” Add pump perk; do not duplicate it if SQ15 already granted it. |

### 12.5 Rumor delivery and hidden-place dialogue

Rumors are one per character per day and never require free chat. Use the first eligible rumor the player has not heard. After all available rumors have been heard, the NPC gives a non-spoiler local observation.

| Source | Rumor line | If the player asks again before discovery |
|---|---|---|
| Mira → Attic | “There is a cord in the house ceiling. Gran said not to pull it with a full basket.” | “The cord will still be there after the work.” |
| Pim → Hollow Stump | “Mari used to wave at one stump. I waved too. It was polite.” | “The stump is in the woods. The waving is optional.” |
| Wren → Whistling Bridge | “At dusk, the water gives the bridge a voice.” | “Listen where the planks cross the stream.” |
| Wren → Fourth Stone | “Count what you can see. Then ask what is hiding.” | “There is no prize for answering quickly.” |
| Wren → Lantern Well | “A dark place can hold light. Bring someone who knows your name.” | “The gate will wait until a neighbor can walk with you.” |
| Brindle → Gate niche | “The old gate has a hollow. Pebbles, mostly. One paper.” | “The paper has been there longer than my post.” |
| Brindle → Roof | “The roof is safe. The view is better when shared.” | “Bring the tea. I will open the door.” |
| Sable → Rain Garden | “Some flowers only open when the sky is speaking softly.” | “If it is sunny, come back when it rains.” |
| Marn → Fairy Ring | “A perfect ring of mushrooms. I saw it. The cheese saw it too.” | “The cheese is not a reliable witness.” |
| Pim / SQ06 → Stall | “There is a loose plank beneath Tobi's counter. Old things settle there.” | “Ask Tobi before you move his boxes.” |
| Mira → Old Pump | “The farm has a stone ring under the grass. I think it is a pump.” | “The handle is buried, not gone.” |

### 12.6 Ambient daily events: playable micro-scripts

Only one event may run on a day, and no event interrupts a main story or heart scene. Events are 5–20 seconds, skippable, and award no story-critical item. The event scheduler can skip a roll and offer it on a later eligible day.

| ID | Playable beat | Dialogue | Persistence |
|---|---|---|---|
| E01 Fog Morning | Soft haze on farm until 09:00; Mira's silhouette appears near the fence. | MIRA: “Like walking through milk.” / TOBI: “I have misplaced the horizon.” / WREN: “The hill is keeping a secret.” | Once per day at most; clear at 09:00 or on zone return. |
| E02 Rainbow After Rain | Rainbow appears above the farm; villagers look up if present. | MIRA: “We watered the sky back.” / TOBI: “A bridge with no toll. Excellent.” / WREN: “Color stays for a little while.” | +1 mood to present villagers once; never stacks over the cap. |
| E03 Bard Day | Lark tunes at the market or square; player can listen or keep walking. | LARK: “This tune is nearly ready. It only needs one honest line.” | No quest state unless SQ13 is active. |
| E04 Mira's Baking Day | A cake slice appears by the mailbox in a covered plate. | MIRA: “I made too much. This is a lie. I made exactly this much.” | Gift can be collected later; no expiration; one active slice maximum. |
| E05 Tobi's Flash Sale | Tobi flips a small sign at noon. | TOBI: “Today only: seeds at a friendlier price. Tomorrow they will be ordinary friends.” | Price reduction applies through the day; no timer in real minutes. |
| E06 Dill's Mail Mix-up | Dill hands over a parcel addressed to the player, then notices the street number. | DILL: “This one is yours. I checked twice. I am learning.” | One simple deliver step to the correct home marker; if missed, parcel remains in the mailbox. |
| E07 Firefly Night | Two extra forage glints appear near the glade. | WREN: “The lights have come out. They do not need a reason.” | Forage remains until picked or day reset; never blocks the main quest. |
| E08 Pim's Hot Gossip | Pim leans over the bench and shares one unfound nook rumor. | PIM: “I am not gossiping. I am distributing context.” | Marks one rumor as heard; no duplicate hint that day. |
| E09 Hobb's Burnt Batch | A slightly dark pie sits on a cooling rack; Hobb offers a slice. | HOBB: “Smoky is a flavor. I have decided.” | Eating is optional; +1 mood to the eater only. |
| E10 Wren's Quiet Morning | Wren sits on the meadow bench before 09:00. | WREN: “The day has not asked anything yet. Sit with me.” | One extra affinity point on first talk that day, never more than once per event. |
| E11 Moonlit Market | Rainy-night market lights glow; five loose lanterns appear if SQ19 is active. | BRINDLE: “The canal is carrying the lights. I am carrying the umbrella.” | SQ19 can be accepted on any later rainy night if the event roll is skipped. |
| E12 Hush-sprite Visit | One sprite follows at a respectful distance for one in-game hour. | WREN: “It has chosen your pace.” | Existing forage drops only; no new item or mechanic beyond the stated temporary bonus. |

### 12.7 Nook and side-quest completion checklist

Before implementation, put every quest's IDs, rewards, flags, Journal strings, and repeat lines into `data/story/quests.json` and the dialogue data. Use the marker contract in section 9. Make the four-nook and eight-nook rewards additive to quest rewards without double-awarding. The 12 nooks, eight letters, three Shards, and 20 side quests all remain available after Lantern Night.
