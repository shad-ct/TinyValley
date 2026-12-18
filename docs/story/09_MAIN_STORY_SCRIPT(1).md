# 09 — Main Story Script: *The Lantern at Marigold Acre*

Rules, voices and system limits live in `08_STORY_BIBLE.md`. This doc is the **script**: the calendar, every main scene, the heart events, Gran's letters, the finale and the epilogues. Side content is in `10_QUESTS_SECRETS_EVENTS.md`.

Conventions: `{player}` is the Heir's name. Lines are max 140 characters. Emotes are `happy sweat anger heart sleep question none`. `[beat]` = 0.6 s pause. Tone choices show the tag in brackets; the tag is shown to the player.

---

## 1. Shape of the story
| Act | Days | Name | Job of the act |
|---|---|---|---|
| Prologue | 1 | Plant First | Teach the farm loop, meet Gran through a letter |
| I | 2-7 | Roots | Meet Mira, Tobi, Wren; first rain; first Market Day; a stranger appears |
| II | 8-14 | Neighbors | Open the Hushwood; side quests bloom; the offer to sell; first hearts |
| III | 15-21 | Letters | Letters, the Well, the road to Highgate, the three shards |
| IV | 22-28 | Lantern Night | Heart 9s, the Crop Show, the lighting |
| Epilogue | 29+ | Quiet Days | Letter 8, epilogue vignette, free play, post-game |
Real-time estimate: 28 days x 8 minutes = about 3.7 hours of clock time; most players will take 4-6 hours including side quests. (The earlier "30-40 min" estimate in the GDD is replaced by this.)

**Pacing guard:** if the player is behind on Day 28, the festival waits. Each morning Wren says "Tomorrow, then." and the day counter keeps running. The Lantern Night scene starts on the first day that is >= 28 **and** `shards_all` is set.

## 2. Calendar and day beats
`W` = weather (S sunny, R rain). Weather is **scripted** on marked days and random (30% rain) otherwise. "Opens" means the scene or quest becomes available, not that it forces itself on the player.

| Day | W | Main beats (opens) | Other unlocks |
|---|---|---|---|
| 1 | S | `s00_intro` card + name, `s01_tin` (Letter 1), plant first wheat, Gran's sticky notes tutorial | |
| 2 | S | `s02_first_help` (meet Mira, delegation tutorial) | village east door |
| 3 | S | `s03_tobi_intro` (square, seed stall) | seed stall, SQ03, SQ05, SQ06 |
| 4 | S | `s04_wren_intro` (meadow bench, evening); first harvest possible | goal tier 1 |
| 5 | **R** | `s05_first_rain` (Mira at the door), bookshelf Letter 2 | SQ10 on later rain days |
| 6 | S | Heart 3 events become eligible (Mira, Tobi) | |
| 7 | S | Market Day 1: `s06_market_day_1`, `s07_quill_arrives` | Dill's mailbox rumor |
| 8 | S | `s08_woods_open` (Wren, Hushwood gate) | woods, forage, SQ04 riddle 1, SQ07, SQ08, SQ09 |
| 9 | S | Wren Heart 3 eligible (`w_h3`, at Three Stones) | SQ01, MQ Tobi's cart |
| 10 | S | | SQ02, SQ16 |
| 11 | S | | SQ18 (Sable on rainy days), SQ20 |
| 12 | **R** | rainy day: SQ10 Mira reading | |
| 13 | S | Heart 6 eligibility begins (needs the flags in 08 section 8.2) | |
| 14 | S | Market Day 2: `s09_quill_offer` (farm, 18:00) | Quill leaves card |
| 15-16 | | Mira Heart 6 eligible (`m_h6`); Letters 3, 4, 6 hunt | |
| 16 | | `s10_well_found` eligible (needs riddle 3 + a follower) | |
| 17 | | Tobi's cart finished -> `s11_clear_road` -> market opens | `market_open` |
| 18 | | `s12_first_market`; Tobi Heart 6 eligible (`t_h6`) | SQ11, SQ12, SQ13 |
| 19-20 | | Wren Heart 6 eligible (`w_h6`) after `well_found`; Letter 5 hunt in Highgate | |
| 21 | S | Market Day 3: Lark, Sable, Juniper out in force | |
| 22 | S | `s13_festival_announce` (Wren in the square) | festival prep events begin |
| 23 | | `s14_shards_hum` if all shards obtained | |
| 24 | | Heart 9s eligible (`m_h9`, `t_h9`, `w_h9`) | |
| 25-26 | | Prep; side quests tie up | |
| 27 | S | `s15_crop_show` (square, 10:00) | |
| 28 | S | Market Day 4 / Lantern Night: `s16_lantern_night` | |
| 29 | S | `s17_epilogue` + Letter 8 + vignette | `post_game` |

### 2.1 Weather script
| Day | W | Reason |
|---|---|---|
| 5 | R | first rain scene |
| 12 | R | rainy day scene (SQ10) |
| 15 | R | Mira heart 6 (cozy rain evening; if she is not ready it is just rain) |
| 20 | R | Sable's forecast pays off; rain garden nook |
| 28 | S | Lantern Night: always clear |
Other days: random 30% rain except day 27 and 28 (always sunny).

---

## 3. Prologue

### 3.1 s00_intro (card sequence, not skippable the first time)
```
SCENE s00_intro | zone: interior | when: new_game | skip: no
  [fade in on a letter on a kitchen table, morning light]
  CARD: "Gran Mari left you three things."
  CARD: "A farm. A seed tin. And a letter that begins: 'Plant first. Unpack later.'"
  CARD: "What do they call you in Pebblebrook?"
  [name entry, 12 chars, default "Sprout"]
  CARD: "Welcome home, {player}."
  [fade to Gran's House bed, Day 1, 06:00]
  set_flag(intro_done)
```

### 3.2 Gran's sticky notes (Day 1 tutorial; each is a world prop with a pulsing marker)
| Where | Note text | Teaches |
|---|---|---|
| Door hook | "Hoe's by the door. It sulks if left outside." | select Hoe |
| Porch rail | "Till behind the house. Soft ground, hard feelings." | till |
| Seed tin | "Five wheat. No more. Plant, then pout." | plant |
| Pond edge | "Water twice if nervous. Once if not." | water |
| Shipping bin | "Things go in, coins come out. I've never understood it either." | bin |
| Bed | "Sleep is when the wheat does its homework." | sleep |

### 3.3 s01_tin
```
SCENE s01_tin | zone: interior | when: day==1 and intro_done | skip: yes
  [cam: kitchen table. The tin is dented. A kettle ticks on a cold stove.]
  say(none, none, "A tin, a note, and a kettle that looks lucky.")
  [open tin] give_item(seed_wheat, 5) set_flag(tin_opened) journal(letter, 1)
  [Letter 1 opens in the Letter UI. Text in section 8.]
  [beat]
  say(none, happy, "Gran's handwriting. Every 'g' has a little tail.")
  [the kettle clicks once, very quietly. Nobody comments.]
```

---

## 4. Act I: Roots (Days 2-7)

### 4.1 s02_first_help (Day 2, farm, 06:30)
```
SCENE s02_first_help | zone: farm | when: day>=2 and tin_opened | skip: yes
  [cam: pan to Mira at the fence with a bucket, pretending she wasn't waiting]
  MIRA (happy): "Morning! You're alive. Good. Mari said you would be."
  MIRA (none): "I'm Mira. I've kept an eye on the place. Mostly the wheat. Mostly the weeds."
  CHOICE:
    [Warm]     "Thank you. I didn't know anyone was looking after it."  -> affinity(mira,+1) memory(mira,"You thanked me first thing")
    [Playful]  "The weed-whisperer! I've heard stories."                -> affinity(mira,+1) mood(mira,+1) memory(mira,"You joked on day two")
    [Honest]   "I have no idea what I'm doing."                         -> affinity(mira,+1) memory(mira,"You were honest on day two")
  MIRA (reply to Warm):     "Oh. Well. Anytime. ...Right. To work."
  MIRA (reply to Playful):  "Whisperer, shouter. Whatever works. They do not listen."
  MIRA (reply to Honest):   "Good. Nobody does. I'll show you the trick."
  MIRA (happy): "Don't do everything yourself. Ask. I'm good at asking-shaped jobs."
  [tutorial: open chat overlay, highlight chip "Water crops"]
  [player taps the chip]
  MIRA (happy): "On it. Four dry. Watch."
  [Mira waters. 5 seconds of real work. Cheerful hum.]
  MIRA (happy): "Done. Four rows, no fuss."
  [tutorial: highlight chip "Rest"]
  MIRA (question): "Rest? I'll rest when the wheat does."   [refuses the Rest chip until mira_h3]
  MIRA (none): "East gate's past the pond. Tobi sells seeds. Try not to buy his patter."
  set_flag(met_mira) unlock(village_a) journal(story, "Mira keeps the farm running. Village is east.")
```
*Heads-up:* this is the **wow moment**. Keep it under 90 seconds and never block it behind choices (the choice is optional; if skipped, Mira picks Honest).

### 4.2 s03_tobi_intro (Day 3, Village Square, daytime)
```
SCENE s03_tobi_intro | zone: village_a | when: day>=3 and met_mira and enter(village_a) | skip: yes
  [cam: pan across the square: bakery smoke, post office door, a stall with too many signs]
  TOBI (happy): "A customer! A sight rarer than a dry spring. Welcome to Pebblebrook Seeds."
  TOBI (none): "I'm Tobi. Seeds, scraps, solutions. Between you and me and the ledger, mostly seeds."
  TOBI (question): "You're Mari's. I'd know the chin anywhere."
  CHOICE:
    [Warm]     "She talked about you." (she didn't)           -> affinity(tobi,+1)
    [Playful]  "Do all your signs shout?"                      -> affinity(tobi,+1) mood(tobi,+1)
    [Honest]   "I'm just trying to keep her farm going."       -> affinity(tobi,+1)
  TOBI (reply W):  "Did she? ...Did she. Well. I'd have liked to ask what she said."
  TOBI (reply P):  "Only the true ones. Marketing is a kind of honesty, dressed up."
  TOBI (reply H):  "Ah. Then you're the right kind of stubborn. Seeds?"
  [shop opens: wheat 10, carrot 15, pumpkin 40]
  TOBI (happy): "A first-timer's special! Ten wheat for... nearly nothing."
  TOBI (none): "I'd call at the farm, but my schedule is... road repairs. Of my schedule."
  [beat]
  TOBI (sweat): "Anyway! Buy. Browse. Believe."
  set_flag(met_tobi) unlock(seed_stall) start_quest(SQ03) start_quest(SQ05) start_quest(SQ06)
```

### 4.3 s04_wren_intro (Day 4, evening 18:00, Meadow Outskirts bench)
```
SCENE s04_wren_intro | zone: village_b | when: day>=4 and met_tobi and time>=17:30 | skip: yes
  [cam: low golden light, an old woman on a bench with stones in her lap, sorting them]
  WREN (none): "The sun leans. The stones lean back. ...Sit."
  WREN (none): "I am Wren. You are the wheat-planter."
  [player sits]
  WREN (question): "I have a riddle. It has been waiting for someone."
  WREN (none): "What grows bigger every time you give it away?"
  CHOICE:
    [Warm]     "Kindness?"        -> affinity(wren,+1) memory(wren,"You said kindness")
    [Playful]  "Gossip."          -> affinity(wren,+1) mood(wren,+1) memory(wren,"You said gossip")
    [Honest]   "I give up."       -> affinity(wren,+1) memory(wren,"You were honest about giving up")
  WREN (happy, to W): "Close. Light would say it was kind. ...mm."
  WREN (happy, to P): "Gossip! Granny Pim would adopt you."
  WREN (none, to H):  "A good answer. Giving up is how most riddles begin."
  WREN (none): "Mari asked me that the day we met. I forgot my answer."
  WREN (none): "Isn't that funny."
  [beat]
  WREN (none): "Come back when the road breathes out. I will have another."
  set_flag(met_wren) journal(story, "Wren speaks in riddles. She and Gran were close.")
```
*Writer note:* the correct answer is "light" (and, in spirit, "company"). The scene never says so; Wren's gloss is soft on all three answers, so no player feels wrong.

### 4.4 s05_first_rain (Day 5, scripted rain, farm, 07:00)
```
SCENE s05_first_rain | zone: farm | when: day==5 | skip: yes
  [rain. Mira knocks at Gran's door, soaked, grinning like a child.]
  MIRA (happy): "Rain! Free watering! Best day of the week!"
  MIRA (none): "Roof leaks over the pantry. You didn't know. I didn't tell you. We're even."
  [Mira steps in, drips on the floor, notices, winces]
  MIRA (sweat): "Sorry. Mud. I'll mop."
  [player: tea (tap kettle)]
  [the kettle warms on its own without the stove]
  MIRA (question): "...Did the kettle just—"
  MIRA (happy): "Mari said it was lucky. I thought she meant for finding it."
  [beat]
  MIRA (none): "She'd be pleased you stayed."
  set_flag(first_rain_seen) affinity(mira,+1) journal(letter-hint, "Gran's bookshelf feels interesting.")
```
After this scene the bookshelf is interactive (Letter 2).

### 4.5 s06_market_day_1 (Day 7, Village Square)
```
SCENE s06_market_day_1 | zone: village_a | when: day==7 and enter(village_a) | skip: yes
  [cam: the square is full. Hobb's pies. Dill running with a mailbag. Marn's cheese cart.]
  DILL (sweat): "Sorry! Late! You're {player}? Letters! I have letters, somewhere."
  HOBB (anger): "My pies are not 'rustic.' They are 'honest.'"
  PIM (none): "Mari's grandchild. Hm. You've got her chin."
  PIM (none): "Everyone says that. I'm only saying what everyone's thinking, dear."
  [Tobi waves over a stall, mouths: BUY SOMETHING]
```
(ambient lines only; no flags. This scene is a sound-and-motion postcard. Keep it under 30 seconds.)

### 4.6 s07_quill_arrives (Day 7, evening, Village Square, after s06)
```
SCENE s07_quill_arrives | zone: village_a | when: day==7 and time>=17:00 | skip: yes
  [a man in a stiff grey coat measures the view with a small brass tool]
  QUILL (none): "Hm. Pleasant slope. Excellent drainage."
  QUILL (question): "Oh! Forgive me. Quill. Of Quill and Associates."
  QUILL (none): "Fair Offers for Fair Land. You're the owner of Marigold Acre, I believe?"
  CHOICE:
    [Warm]     "I am. It's home, now."                       -> memory(mira,"You said 'home' to a stranger")
    [Playful]  "Depends who's asking and how big the sign is." -> mood(tobi,+1)
    [Honest]   "I'm still working that out."                  -> none
  QUILL (none): "Of course. Just admiring. I'll leave my card."
  [he hands over a card, bows, leaves toward the Highgate road]
  [Mira stands behind the player, arms crossed, silent]
  MIRA (none): "Mm-hm. Just admiring."
  MIRA (sweat): "I'm sure it's nothing. ...Right. Wheat."
  set_flag(met_quill) journal(story, "A land agent named Quill was measuring the view.")
```

---

## 5. Act II: Neighbors (Days 8-14)

### 5.1 s08_woods_open (Day 8, Meadow Outskirts, gate to the Hushwood)
```
SCENE s08_woods_open | zone: village_b | when: day>=8 and met_wren and enter(woods_gate) | skip: yes
  [cam: a green wall of vines across a stone arch; Wren waits, hands folded]
  WREN (none): "The wood is shy. It opens for those who ask."
  CHOICE:
    [Warm]     "Please open. We mean well."                    -> affinity(wren,+1)
    [Playful]  "Open sesame? I always wanted to say that."     -> mood(wren,+1)
    [Honest]   "I don't know how to ask. Help?"                -> affinity(wren,+1)
  [vines part slowly. Light spills out. Birdsong.]
  WREN (none): "Walk softly. Pick what you need. Leave what you don't."
  WREN (none): "A road that sings when the sun goes low, though it has no throat."
  WREN (none): "Stand where the water hums."   [Riddle 1 -> Whistling Bridge, SQ04 starts]
  WREN (happy): "That is all. It is a gift. ...mm."
  set_flag(woods_open) unlock(woods) start_quest(SQ04) start_quest(SQ07) start_quest(SQ08) start_quest(SQ09)
  journal(story, "The Hushwood is open. Wren gave a riddle about a humming road.")
```

### 5.2 s09_quill_offer (Day 14, farm, 18:00, requires Market Day 2 done)
```
SCENE s09_quill_offer | zone: farm | when: day==14 and time>=18:00 and met_quill | skip: yes
  [golden hour. Quill at the gate holding a thick envelope. Mira at the fence, hands full of tools, listening.]
  QUILL (none): "{player}, I'll be brief. Highgate Holdings wishes to buy Marigold Acre."
  QUILL (none): "Five thousand gold. A number that looks like a typo."
  QUILL (none): "You would retire comfortably. The valley would be, ah, efficient."
  [Mira's tools clink. She says nothing.]
  CHOICE:
    [Warm]     "Thank you, but this is home."                  -> set tone=warm
    [Playful]  "I'll pay YOU five thousand to stop asking."   -> set tone=playful
    [Honest]   "I don't know... no. No, I do. No."             -> set tone=honest
  QUILL (sweat): "I... see. That is a firm no."
  QUILL (none): "Fair enough. I'll leave the card. In case you ever need a very polite stranger."
  [Quill bows; leaves; his steps are slower than before]
  [beat]
  MIRA, by tone:
    warm:     MIRA (heart): "...Home." [she turns away quickly, wipes her face with a glove]
    playful:  MIRA (happy): "'Pay YOU!' Ha! Oh, I'm going to remember that for a month."
    honest:   MIRA (none):  "That sounded true. Thank you."
  MIRA (sweat): "I wasn't worried. Okay, I was."
  MIRA (happy): "Tea? I'm buying. In wheat."
  set_flag(offer_made) set_flag(offer_refused) affinity(mira,+1) mood(mira,+2) memory(mira,"You said no to Quill")
```
*Note:* Quill is not a villain. After this scene he becomes a recurring traveler and, via SQ17, a shy fan of the valley.

---

## 6. Act III: Letters (Days 15-21)

### 6.1 s10_well_found (Day 16+, Hushwood glade)
Conditions: `woods_open`, `riddle_1_done`, `riddle_2_done`, **and the player enters the glade with a villager following** (`FOLLOW_PLAYER`) while Riddle 3 is active. Riddle 3 (from Wren, given after `w_h3` or on Day 15 if skipped): "I hold the dark so light has somewhere to go. Come empty. Bring company."
If the player enters alone, the glade is quiet and the Journal says: "It wanted company. Maybe someone could follow you." No other penalty.
```
SCENE s10_well_found | zone: woods | when: riddle_3_active and companion_present and day>=16 | skip: yes
  [glade. Moss. Fireflies at dusk. A stone ring with a rusted iron hook.]
  say(none, none, "A stone well with no water. And a hook where something used to hang.")
  [three small notches in the rim, each worn smooth]
  COMPANION line:
    if mira:  MIRA (question): "Mari brought me here once. She said, 'Don't touch.' I touched. Nothing happened. ...Yet."
    if tobi:  TOBI (sweat): "I've heard of this place. In a story. Told, I admit, by me, to sell lantern oil."
    if wren:  WREN (none): "I haven't come in a year. My knees said the road was long. My heart said it was longer."
  [a soft light flickers inside the Well; three faint shapes rise: a flame, a page, a quill-feather]
  [Wren appears at the treeline, as if she had been there all along]
  WREN (none): "The Lantern wakes when someone brings company. ...Hello, you three."
  WREN (none): "It needs three kinds. Warmth that stays. Honesty that costs. Memory that lasts."
  WREN (none): "The hands who hold them are not mine to name."
  say(none, none, "Mira, Tobi, Wren. The shards are people.")
  CHOICE:
    [Warm]     "Then we'll ask them. Gently."     -> affinity(wren,+1)
    [Playful]  "Easy. Just three whole feelings."   -> mood(wren,+1)
    [Honest]   "That sounds like a lot to ask."     -> affinity(wren,+1)
  WREN (happy): "Not asking. Showing up. It is the same, only quieter."
  set_flag(well_found) set_flag(riddle_3_done) set_flag(nook_06) journal(nook, 6) complete_quest(SQ04)
```

### 6.2 s11_clear_road (Day 17+, after the cart is repaired)
Conditions: `tobi_h3`, **Tobi's Cart** main quest complete (bring 6 wood to Tobi at the shop; he repairs the cart in his back room over one in-game day).
```
SCENE s11_clear_road | zone: village_b | when: cart_repaired and day>=17 | skip: yes
  [cam: the road to Highgate, thick with brambles. Tobi with a rickety cart. Mira with shears.]
  TOBI (none): "This road has not had a visitor since the day I sulked."
  MIRA (happy): "Three of us, two shears, one dignity. Let's go."
  [brief montage: cut, cut, cut. Branches fly. A fallen log; the three lift together.]
  [the brambles part: the old gate of Highgate, golden stone, far off]
  TOBI (heart): "...There. After all that."
  CHOICE:
    [Warm]     "You did it, Tobi."                              -> affinity(tobi,+1)
    [Playful]  "Now the real work: pricing it."                 -> mood(tobi,+1)
    [Honest]   "I'm glad you didn't give up."                   -> affinity(tobi,+1)
  TOBI (none): "I... Thank you. I'll pay you back. In goods, in gossip, in whatever you like."
  set_flag(market_open) unlock(market)
```

### 6.3 s12_first_market (Day 18+, Highgate Market, first entry)
```
SCENE s12_first_market | zone: market | when: market_open and enter(market) | skip: yes
  [cam: the zoom is 2x. The gate, the canal, the busy stalls. Everything is bigger, sharper.]
  BRINDLE (none): "Halt. ...Welcome to Highgate. Visitors are permitted. And so it is."
  BRINDLE (none): "You are from the valley. We have missed the valley."
  JUNIPER (happy): "A new face! Do you know cogs? I've lost one. It's been a day."
  [Lark in the distance, practicing a verse badly]
  say(none, happy, "The market is loud. Somehow it feels like Pebblebrook's bigger cousin.")
  set_flag(met_brindle) set_flag(met_juniper) journal(story, "Highgate Market is open again.")
```

### 6.4 s13_festival_announce (Day 22, Village Square, 09:00)
```
SCENE s13_festival_announce | zone: village_a | when: day>=22 and well_found | skip: yes
  [the square. Wren stands on an upturned crate, small and very upright.]
  WREN (none): "Neighbors. Lantern Night is in six days."
  [murmurs. Hobb drops a tray. Dill says "Six days?!"]
  WREN (none): "Come. Bring a dish. Bring a story. Bring someone who hasn't been in a while."
  PIM (happy): "I'm bringing gossip."
  TOBI (sweat): "I am bringing... a plan. Eventually."
  MIRA (happy): "I'm bringing the heirloom pumpkin. And a spade, just in case."
  WREN (none): "The Lantern needs three pieces. You know who you are."
  [Wren's eyes land on the player, then the three villagers, then the sky]
  set_flag(festival_announced) journal(story, "Lantern Night is in six days. The Crop Show is on Day 27.")
```

### 6.5 s14_shards_hum (Day 23+, when `shards_all` becomes true, Gran's House kitchen)
```
SCENE s14_shards_hum | zone: interior | when: shards_all and first_time | skip: yes
  [three shards in the player's pack glow; the kettle begins to whistle with no flame]
  say(none, happy, "The kettle sings. It sounds almost like laughter.")
  MIRA (heart): "She's pleased." (only if Mira is in the house; otherwise omit)
  set_flag(shards_all_seen)
```

---

## 7. Act IV: Lantern Night (Days 22-28)

### 7.1 s15_crop_show (Day 27, 10:00, Village Square)
Rules: any ripe crop can be displayed; judges (Hobb, Pim, Dill) rate by "stage and size" (visible stats: crop type and day grown). It is **never competitive**: every entrant gets a ribbon. Rank is flavor ("Best Pumpkin," "Most Courageous Wheat," "Mira's Row Special").
```
SCENE s15_crop_show | zone: village_a | when: day==27 and time==10:00 | skip: yes
  [cam: a row of tables with crops, ribbons, a small crowd]
  HOBB (happy): "Welcome to the Pebblebrook Crop Show! Judging will be loud and gentle!"
  PIM (none): "I've judged forty years. I've never given a bad ribbon. It's a policy."
  DILL (sweat): "Sorry, I'm the clerk. Also the delivery boy. Also the ribbon cutter."
  [the player's best ripe crop is shown automatically; if none: "Wheat, courageously"]
  [Mira's entry appears if m_h9 is set; she stands very straight]
  HOBB (happy): "Best Pumpkin goes to... Mira's Row! A round of applause for the farm!"   [if m_h9]
  HOBB (happy): "Best Wheat goes to... {player}! Wheat of the Season!"                    [if no m_h9]
  MIRA (heart): "...That's mine. That's... mine."                                          [if m_h9]
  [crowd applause; the three villagers exchange a look; Wren smiles]
  set_flag(crop_show_done) give_item(ribbon_best_crop,1) journal(keepsake, ribbon)
```

### 7.2 s16_lantern_night (Day 28 or later, 17:30 onward)
```
SCENE s16_lantern_night | zone: village_a -> woods | when: day>=28 and shards_all and crop_show_done | skip: yes (recap on skip)
  [PART 1: Gathering]
  [cam: the square at golden hour. Lanterns on every doorway. Tables. Pies. A hundred small sounds.]
  HOBB (happy): "Pie! Pie! Pie for the brave!"
  PIM (none): "Eat. Talk. I'm only saying what everyone's thinking: this is lovely."
  [travelers arrive from the Highgate road: Juniper, Brindle (gate left in someone else's care), Lark, Sable, Quill (if SQ17 done)]
  QUILL (sweat): "I came. In an official capacity, you understand. Entirely unofficial."   [if SQ17]
  WREN (none): "Come. The wood is waiting. It will not wait long."

  [PART 2: Procession]
  [fade to the Hushwood path, lit by small lamps; the villagers carry lanterns in a long line; hush-sprites flicker between trees]
  say(none, none, "Everyone walks softly. Even the loud ones.")
  [beat]
  [the glade. The Well. The empty hook. A circle of moss. Villagers fill the edges.]

  [PART 3: Three shards]
  WREN (none): "Warmth that stays. Honesty that costs. Memory that lasts. ...Let us begin."
  [Mira steps forward with the Hearth Shard in a folded cloth]
  MIRA (none): "She said the kettle was lucky. I never said thanks. I'm saying it now."
  [Mira sets it in the first notch. A warm amber glow starts.]
  [Tobi steps forward with the Ledger Shard held like a hat]
  TOBI (none): "For years I hid behind patter. Here's the plain version: I owed, I was ashamed, I was forgiven."
  [Tobi sets it in the second notch. A clear blue glow.]
  [Wren steps forward with the Riddle Shard, steady hands]
  WREN (none): "I will forget this. I will remember it today. That is enough."
  [Wren sets it in the third notch. A silver glow.]

  [PART 4: The Heir]
  [All three lights hang in the air, waiting. A hush. Everyone looks at the player.]
  say(none, none, "Three lights, and a hook, and everyone you know.")
  CHOICE:
    [Warm]     "Thank you, all of you. This was never mine alone."
    [Playful]  "Don't look at me. I only planted wheat."
    [Honest]   "I didn't know I'd miss this place before I found it."
  [whatever the player chooses, the glow rises, merges, and settles on the hook as a single warm lantern]
  [the Lantern lights.]
  set_flag(lantern_lit)

  [PART 5: The light travels]
  [cam: wide. The light pulses once and a thread of gold runs down the valley: each village door lantern lights in sequence; then the road to Highgate; then the far gate.]
  BRINDLE (none), from the far gate (radio-style voice over): "...The lamps are lit. And so it is."   [if Brindle present, he is silent and blinks]
  [hush-sprites circle the Lantern in a slow spiral]
  LARK (happy): "I have a verse. May I?"                         [if SQ13 done: ballad plays; else Lark hums a theme]
  [Feast table appears with dishes from SQ02, SQ05, SQ08]        [if SQ14 done: extra dishes]

  [PART 6: Sit together]
  say(none, none, "People settle on the moss in little groups. The Lantern hums.")
  CHOICE (who to sit with; sets epilogue_focus):
    [Warm]    "Sit with Mira."   -> epilogue_focus=mira
    [Playful] "Sit with Tobi."   -> epilogue_focus=tobi
    [Honest]  "Sit with Wren."   -> epilogue_focus=wren
  [short exchange with the chosen villager]
  if mira: MIRA (sleep): "I rested. Properly. Think it counts if you're there."
  if tobi: TOBI (heart): "I'd write a poem. I won't. ...Tell me you want me to."
  if wren: WREN (heart): "Mari. Mira. Tobi. {player}. See? I remembered them all."
  [fade to stars; the Lantern glows steady]
  set_flag(festival_done) journal(story, "Lantern Night returned to the valley.")
```
If a player has **not** completed a heart 9 for a villager, that villager's PART 3 speech uses the shorter "Heart 6" variant (one line each). All scenes still play.

---

## 8. Gran Mari's Letters
Each letter is a keepsake object in the Journal. Letters 1-7 are found; Letter 8 appears after Lantern Night.

| # | Where found | Zone | Unlock |
|---|---|---|---|
| 1 | Seed tin | interior | Day 1 |
| 2 | Bookshelf (in Gran's House) | interior | after `s05_first_rain` |
| 3 | Hollow Stump (nook 02) | woods | `woods_open` |
| 4 | Whistling Bridge (nook 03) | village_b | `woods_open`, dusk |
| 5 | Gatekeeper's Niche (nook 07) | market | `market_open` |
| 6 | Fourth Stone (nook 04) | woods | `w_h3` or riddle 2 |
| 7 | Attic Hatch (nook 01) | interior | Day >= 8 |
| 8 | Porch bench | farm | `lantern_lit` |

**Letter 1 (Seed Tin)**
> Dear you,
> If you're reading this, the tin made it past the mice. Good tin.
> There are five wheat seeds inside. Don't unpack. Don't sulk. Plant them behind the house, water them, and then, only then, sit on the porch and be overwhelmed.
> The soil forgives almost everything. So do I.
> — Gran Mari
> P.S. The kettle is lucky. Don't let anyone move it.

**Letter 2 (Bookshelf)**
> Dear you,
> Mira will tell you she's fine. She's counting. When Mira counts out loud she's holding her breath, and she hasn't exhaled since winter.
> Feed her. Make her sit. Let her win an argument now and then; she's too good at losing them politely.
> She thinks the farm is a debt she owes me. It's a gift I gave her. Please explain this slowly, with biscuits.
> — Gran Mari
> P.S. The third drawer sticks. Lift, then pull.

**Letter 3 (Hollow Stump)**
> Dear you,
> The Hushwood is shy. Don't talk at it. Sit, and let it decide it likes you.
> If you see a light the size of a thumbnail, that's a hush-sprite. Don't chase it. They find chasing rude.
> Leave a berry sometimes. I've never known why. It just works.
> — M.
> P.S. If you found this before Wren told you where, you cheated. Lovingly.

**Letter 4 (Whistling Bridge)**
> Dear you,
> There's a Lantern. Wren has pretended otherwise for a year, for reasons I'll let her tell.
> It hangs at the Well in the glade. It needs no oil. It needs people, and it's picky.
> Three kinds. I'll let the right people tell you which. Bring someone with you when you go. It doesn't light for the lonely, only for the accompanied.
> — M.
> P.S. Listen to the bridge at dusk. It hums in a minor key when it's happy. I've never understood that either.

**Letter 5 (Gatekeeper's Niche)**
> Dear you,
> Tobi will tell you about the cart. Let him. He's carried that cart's price on his shoulders longer than the cart ever carried him.
> I wrote the loan off the day he bought it. I didn't tell him, because he'd have argued, and I wanted to win just once.
> The receipt is here, in the old gate, where he walks past every market day and has never once looked up.
> — M.
> P.S. Tell him I said his poems have enthusiasm. It's true. It's the only true kind of praise I could manage.

**Letter 6 (Fourth Stone)**
> Dear you,
> Wren speaks in riddles when she means plain things. Answer plainly anyway.
> When she goes quiet in the middle of a sentence, don't finish it for her. Wait. She finds the word. She always does.
> If she ever asks you to write in her book, do it neatly. It matters more than the riddle.
> — M.
> P.S. There are four stones. We always argued about the number. I'm very pleased with myself.

**Letter 7 (Attic Hatch)**
> Dear you,
> If you're reading this, you've stayed more than a week, which is longer than I bet Wren you would. (Don't tell her I bet.)
> A farm isn't land. It's a promise you keep every morning to people who aren't there yet: the crops, the neighbors, you in October.
> You don't have to keep it forever. You only have to keep it today. Today's usually enough.
> — M.
> P.S. The attic stairs are older than my knees. Mind your head.

**Letter 8 (Porch Bench, after Lantern Night)**
> Dear you,
> You lit it. Of course you did.
> I wasn't sure, you know, about leaving it to you. I just knew somebody should have to show up. And you did. Now look at all of them.
> Go inside. The kettle's on its own again. It does that when it's happy.
> Love always,
> Gran Mari
> P.S. Lantern Night is every year. Bring pie.

---

## 9. Epilogue (Day 29+)

### 9.1 s17_epilogue (Day 29, 07:00, farm)
```
SCENE s17_epilogue | zone: farm | when: festival_done | skip: yes
  [cam: porch. The bench. Morning light. The mailbox red as a mitten.]
  say(none, happy, "The farm looks the same. It feels different.")
  [bench becomes interactive: Letter 8]
  [Mira rings the tin bell: three clear notes]
  MIRA (happy): "Work's done. Everything. For today."
  MIRA (none): "Mari used to say that. I never could, before."
  set_flag(epilogue_done) set_flag(post_game) set_flag(letter_8) journal(letter, 8)
  play vignette by epilogue_focus (section 9.2), then credits card, then free play
```

### 9.2 Epilogue vignettes (45-60 seconds each; the Heart 9 flag adds the second half)
**Mira** (`epilogue_focus=mira`)
```
  [Mira's Row has new signage: "Mira's Row. Est. This Year."]
  MIRA (happy): "I put my name on a sign. A real one. With letters."
  MIRA (none): "Rest chip works now. I tested it on myself."
  [if m_h9] MIRA (heart): "And the Crop Show ribbon's in the kettle. Where else would I put it?"
```
**Tobi** (`epilogue_focus=tobi`)
```
  [Tobi at the gate, with a banner: "Tobi & Heir: Seeds, Stories, Solutions."]
  TOBI (happy): "I've hired Dill for deliveries. He's still late. It's charming."
  TOBI (none): "Between you and me and the ledger... it's a good ledger now."
  [if t_h9] TOBI (heart): "I wrote a poem about you. It's terrible. Want to hear it?"
```
**Wren** (`epilogue_focus=wren`)
```
  [Wren at the Well with the Remember Book, a candle lit even in daytime]
  WREN (none): "I wrote them all down. Mari, Mira, Tobi, you."
  WREN (happy): "Each morning I read the names. And each morning, they are mine again."
  [if w_h9] WREN (heart): "Ask me anything, plainly. I'll answer plainly. I have the time."
```
**Completionist** (`nook_01 ... nook_12` all found before Lantern Night): a hidden extra beat plays after the vignette:
```
  [night. The Lantern's glow forms a second path in the glade that wasn't there. At its end: a small stone bench with two cups.]
  say(none, heart, "Two cups. One steaming. One waiting.")
  journal(keepsake, two_cups)  set_flag(ending_two_cups)
```

### 9.3 Credits card
Sequence: title, three lines of story thanks ("To everyone who keeps a lantern lit."), cast list (villagers), assets credits (`LICENSES.md` list), "Thanks for playing." Then free play resumes at Day 29.

---

## 10. Heart events (full scripts)
Gate summary (final, replaces 08 section 8.2 where different):
| Event | Affinity | Day | Extra conditions |
|---|---|---|---|
| m_h3, t_h3 | >= 3 | 6 | scene intro seen |
| w_h3 | >= 3 | 9 | `woods_open` |
| m_h6 | >= 6 | 15 | `m_h3`, `offer_refused` |
| t_h6 | >= 6 | 18 | `t_h3`, `market_open` |
| w_h6 | >= 6 | 16 | `w_h3`, `well_found` |
| m_h9, t_h9, w_h9 | >= 9 | 24 | matching h6 + shard, `festival_announced` |

### 10.1 Mira
**m_h3 "Dawn Shift"** (farm, 05:30-06:30, any morning, Mira outside before the player)
```
SCENE m_h3 | zone: farm | when: mira affinity>=3 and day>=6 and morning | skip: yes
  [still dark. Lantern light bobs. Mira hauls water, tools on her back, yesterday's clothes.]
  MIRA (sweat): "Oh! Morning. I'm early. Or late. Hard to say."
  CHOICE:
    [Warm]     "Come have breakfast with me."                  -> affinity(mira,+1)
    [Playful]  "Did you sleep here? I'm charging rent."        -> mood(mira,+1)
    [Honest]   "You look exhausted."                            -> affinity(mira,+1)
  MIRA (none): "...I do. Don't tell Mari. She'd say I'd earned a nap and make me take it."
  [she walks to the porch; a tin bell hangs by the door; she touches it, then lets go]
  MIRA (none): "She'd ring this when the work was done. Three notes. Nobody's rung it since winter."
  MIRA (sweat): "If I stop, I'd have to hear that nobody rings it."
  [beat]
  CHOICE:
    [Warm]     "Then let's ring it together."                   -> next
    [Playful]  "I volunteer as tribute. Ring, ring."            -> next
    [Honest]   "I'll ring it. You don't have to be alone."      -> next
  [the player rings it: three notes. Birds lift from the fence.]
  MIRA (happy): "...Done. For today."
  [Mira sits on the bench. First time.]
  MIRA (none): "Huh. The porch looks different from down here."
  set_flag(mira_h3) unlock(bell) unlock(rest_chip_mira) affinity(mira,+1) memory(mira,"You rang the bell with me")
```
Bell mechanic: ring once per day from the porch. All villagers who are idle gather within 15 seconds, mood +1. It never ends the day.

**m_h6 "The Overwork"** (Gran's House, evening 19:00-21:00)
```
SCENE m_h6 | zone: interior | when: mira affinity>=6 and day>=15 and offer_refused and evening | skip: yes
  [Gran's kitchen. The lamp is low. Mira slumped over a farm ledger asleep, a pencil in her hand.]
  say(none, none, "Mira is asleep on the accounts. The kettle is quietly warm.")
  [player drapes a blanket over her; she stirs]
  MIRA (sweat): "I wasn't asleep. I was resting my eyes. For six hours."
  [beat]
  MIRA (none): "When you said no to Quill, I... I've been holding my breath since winter."
  CHOICE:
    [Warm]     "You can breathe out now."                       -> affinity(mira,+1)
    [Playful]  "You've turned blue. Nice colour."              -> mood(mira,+1)
    [Honest]   "I couldn't have kept it without you."           -> affinity(mira,+1)
  MIRA (none): "Mari left you the farm. Not me. And that's right."
  MIRA (sweat): "I just didn't know where I fit."
  CHOICE:
    [Warm]     "You fit here. You always did."                 -> affinity(mira,+2)
    [Playful]  "Between the carrots and the stubbornness."      -> mood(mira,+1)
    [Honest]   "I don't want a farmhand. I want a partner."    -> affinity(mira,+2)
  MIRA (heart): "...Oh."
  [the kettle whistles on its own; steam curls; a warm amber shard forms in the steam]
  MIRA (happy): "She said it was lucky."
  [Mira folds it into a cloth and hands it over]
  MIRA (none): "Keep it warm. I think it's for something."
  give_item(shard_hearth,1) set_flag(shard_hearth) set_flag(mira_h6) unlock(mira_row)
  memory(mira,"The kettle gave us the Hearth Shard")
```

**m_h9 "Contest Day"** (farm, morning, Day 24+)
```
SCENE m_h9 | zone: farm | when: mira affinity>=9 and day>=24 and festival_announced and mira_h6 | skip: yes
  [Mira's Row. A single pumpkin, round as a lantern, glowing in dawn light.]
  MIRA (none): "I've been growing this since the rain. Thirty-one days."
  MIRA (sweat): "The Crop Show form says 'Hired hands may not enter.' I put my name on it anyway."
  CHOICE:
    [Warm]     "You're not a hired hand. You're Mira of Marigold Acre."  -> affinity(mira,+1)
    [Playful]  "I'll fight the form. It's no match for us."             -> mood(mira,+1)
    [Honest]   "Enter it. I'll stand beside you."                       -> affinity(mira,+1)
  MIRA (none): "Okay. Okay. I'm not nervous."
  MIRA (sweat): "Thirty-one. Thirty-two. I'm counting. That means I'm nervous."
  CHOICE:
    [Warm]     "You can count out loud. I'll hold the sheet."   -> next
    [Playful]  "Let's make the pumpkin do the nervous part."    -> next
    [Honest]   "You can be scared and still go."                 -> next
  [the player rings the tin bell with her: three notes]
  MIRA (happy): "Right. Signed. Mira, of Marigold Acre."
  set_flag(mira_h9) set_flag(crop_show_entry_mira) give_item(keepsake_form,1)
```
Fallback if no ripe pumpkin: Mira asks the player to **gift** a pumpkin; the scene continues with "You grew this. We'll enter it together."

### 10.2 Tobi
**t_h3 "Rough Draft"** (Village Square, 17:30, shop closing)
```
SCENE t_h3 | zone: village_a | when: tobi affinity>=3 and day>=6 and time 17:30-18:30 | skip: yes
  [Tobi flips the sign to CLOSED, humming. A scrap of paper flutters out of his apron.]
  [player picks it up. A poem in tidy handwriting.]
  say(none, none, "O barrel, O bin, O ledger of tin, / where does the gold go when the day wears thin?")
  TOBI (sweat): "That's an inventory rhyme. A mnemonic. For tin."
  CHOICE:
    [Warm]     "I think it's lovely."                             -> affinity(tobi,+1)
    [Playful]  "Tin and thin? Bold rhyme."                         -> mood(tobi,+1)
    [Honest]   "It's rough. But I felt something."                 -> affinity(tobi,+2)
  TOBI (none): "Mari said my poems had enthusiasm. She never said 'good.'"
  TOBI (none): "Between you and me and the ledger: I've written a hundred. Eight rhyme."
  TOBI (question): "Do you think she'd have liked the cart?"
  [Tobi glances at the road, the way someone glances at an unpaid bill]
  TOBI (sweat): "Never mind. Market forces."
  set_flag(tobi_h3) affinity(tobi,+1) unlock(tobi_poem_of_day) memory(tobi,"You read my poem")
```
Effect: each morning, Tobi's greeting can be replaced with a one-line poem (data/dialogue/tobi_poems.json, 20 lines, all slightly terrible).

**t_h6 "The Debt"** (Tobi's back room, 19:00)
```
SCENE t_h6 | zone: interior | when: tobi affinity>=6 and day>=18 and market_open and tobi_h3 | skip: yes
  [the back room. Ledgers stacked like books. Tobi sits with a single page, hands shaking.]
  TOBI (none): "Come in. Shut the door. Nobody hears the ledger."
  [beat]
  TOBI (none): "'M.T. — cart.' Eight hundred. With interest I never paid."
  TOBI (none): "She lent it to me, years ago. The cart was my future. Then the road overgrew."
  TOBI (sweat): "I could have walked it. I couldn't walk past her door. So I... talked. A lot."
  CHOICE:
    [Warm]     "She'd never want you to hide."                          -> affinity(tobi,+1)
    [Playful]  "Is there a late fee?"                                    -> mood(tobi,+1)
    [Honest]   "Show me the number."                                     -> affinity(tobi,+1)
    [Honest, only if letter_5]  "She wrote it off."                       -> affinity(tobi,+3) branch=forgiven
  if branch==forgiven:
    TOBI (question): "...How would you know that?"
    [player hands him Letter 5]
    [Tobi reads it. A long beat. He laughs, then cries, then laughs.]
    TOBI (heart): "She won the argument. After all this time. She won."
    [the page in his hand glows pale blue; the ledger line 'cart' fades; a clear shard forms]
    give_item(shard_ledger,1) set_flag(shard_ledger)
  else:
    TOBI (none): "I'll pay it back. Whatever it takes. Whatever it costs."
    [the page glows faintly but stays dark at its centre]
    journal(story, "Tobi still carries the page. Maybe Gran left an answer somewhere in Highgate.")
    set_flag(tobi_h6_coda_pending)
  set_flag(tobi_h6) memory(tobi,"You helped me with the ledger")
```
**t_h6_coda** (any time after `letter_5` if `tobi_h6_coda_pending`; shown next time the player talks to Tobi)
```
  [Player presents Letter 5. Same reading beat as above.]
  give_item(shard_ledger,1) set_flag(shard_ledger) clear_flag(tobi_h6_coda_pending)
```
**t_h9 "Road Open"** (Highgate gate, 08:00)
```
SCENE t_h9 | zone: market | when: tobi affinity>=9 and day>=24 and tobi_h6 and festival_announced | skip: yes
  [the gate wide open. A line of carts from the hills; Tobi at the front with a ribbon on the gate and a sign: "TOBI & HEIR — Seeds, Stories, Solutions."]
  TOBI (none): "Today the road works. Today the cart works. Today I... work."
  CHOICE:
    [Warm]     "Cut the ribbon, Tobi. You earned it."                 -> next
    [Playful]  "Do I get a pair of giant scissors?"                    -> next
    [Honest]   "I'm proud of you."                                     -> next
  [Tobi hands scissors to the player; they cut together]
  [crowd cheers: Brindle, Juniper, Lark, Marn]
  TOBI (none): "I wrote something. It isn't good. I'm reading it anyway."
  [Tobi reads a short, truly bad poem to the crowd. Awkward silence. Brindle sobs openly.]
  TOBI (heart): "I have never been so happy to owe someone nothing."
  give_item(seed_golden_pumpkin,3) set_flag(tobi_h9) unlock(market_discount)
```

### 10.3 Wren
**w_h3 "Three Stones"** (Hushwood, dusk, at the Three Stones)
```
SCENE w_h3 | zone: woods | when: wren affinity>=3 and woods_open and day>=9 and dusk | skip: yes
  [three tall stones in a ring, each topped with a smaller stone; moss everywhere]
  WREN (none): "Three old sisters in a ring, gossiping in moss. Count them."
  [player counts: three]
  WREN (happy): "Count again."
  [a bush rustles; the player pushes it aside; a fourth, small stone with a seam]
  say(none, happy, "A fourth stone, half hidden. It has a little door.")
  [Wren covers her mouth. She laughs, small and surprised.]
  WREN (happy): "Mari! She hid a stone from me. For thirty years."
  CHOICE:
    [Warm]     "She wanted you to find it."                        -> affinity(wren,+1)
    [Playful]  "Four. I win. Pay me."                               -> mood(wren,+1)
    [Honest]   "Do you want to open it?"                            -> affinity(wren,+1)
  WREN (none): "...You open. My hands know the stones too well. Yours are new."
  [inside: Letter 6]
  WREN (none): "She wrote you something. Of course she did."
  WREN (none): "I count them every Lantern Night. I have never counted four."
  WREN (none): "Here is your next riddle. I hold the dark so light has somewhere to go."
  WREN (none): "Come empty. Bring company."   [Riddle 3 -> Lantern Well]
  set_flag(wren_h3) set_flag(riddle_2_done) set_flag(nook_04) journal(letter,6)
```

**w_h6 "The Forgetting Game"** (Wren's Cottage, afternoon)
```
SCENE w_h6 | zone: interior | when: wren affinity>=6 and day>=16 and well_found and wren_h3 | skip: yes
  [the cottage. Herbs. A lectern with a big plain book. Wren stands, then stops mid-sentence.]
  WREN (none): "I wanted to show you the... the... thing with the water."
  [beat]
  [Wren's hand opens and closes. She looks at the window. She is searching.]
  CHOICE:
    [Warm]     [stay silent and wait]                               -> best outcome
    [Playful]  "Kettle? Bucket? Duck?"                               -> funny, mood+1, still fine
    [Honest]   "Take your time."                                      -> good
  WREN (none, after waiting): "...Pump. The pump by the Well. There."
  WREN (happy): "Mari always waited. It's why I could stand her."
  WREN (none): "The riddles are my stones. I skip them across the water to hear if they still land."
  WREN (sweat): "I'm losing words, {player}. Small ones first. Then names."
  CHOICE:
    [Warm]     "Then I'll remember for both of us."                 -> affinity(wren,+2)
    [Playful]  "Good thing I'm unforgettable."                      -> mood(wren,+1)
    [Honest]   "I'm scared too. Let's write it down."                -> affinity(wren,+2)
  WREN (none): "The Remember Book. Names. Dates. Small things."
  [the lectern: a pen; the player writes four names in turn: Mari, Mira, Tobi, {player}]
  [each name glows faintly as written; the last one hums]
  WREN (heart): "...Thank you. I will forget this too. Write it anyway."
  [the Book's page lifts a silver shard like a leaf from a pond]
  give_item(shard_riddle,1) set_flag(shard_riddle) set_flag(wren_h6)
  memory(wren,"You wrote the names in my book")
```

**w_h9 "Mari's Last Riddle"** (the Well, dusk)
```
SCENE w_h9 | zone: woods | when: wren affinity>=9 and day>=24 and wren_h6 and festival_announced | skip: yes
  [the Well, empty hook, moss. Two small stools, set side by side.]
  WREN (none): "Sit. I will say it plainly today."
  WREN (none): "Mari's last riddle: what grows brighter when nobody keeps it for themselves?"
  CHOICE:
    [Warm]     "A lantern."                          -> next
    [Playful]  "A bad idea shared among friends."     -> next
    [Honest]   "People."                              -> next
  WREN (heart): "I never answered. I thought I had to be clever."
  WREN (none): "It was always this. Company. She was telling me to stop riding the riddle and just... sit."
  [beat]
  WREN (none): "From now, if you ask me plainly, I will answer plainly. Even about this."
  set_flag(wren_h9) unlock(plain_chip_wren) memory(wren,"We sat by the Well")
```
`plain_chip_wren` adds a chip "Say it plainly" in Wren's chat: she restates any current riddle's meaning in one plain sentence. This keeps riddles from becoming a wall for players who don't enjoy them.

---

## 11. Scene index (for the agent's checklist)
| Scene id | Day gate | Zone | Doc section |
|---|---|---|---|
| s00_intro | new game | interior | 3.1 |
| s01_tin | 1 | interior | 3.3 |
| s02_first_help | 2 | farm | 4.1 |
| s03_tobi_intro | 3 | village_a | 4.2 |
| s04_wren_intro | 4 | village_b | 4.3 |
| s05_first_rain | 5 | farm | 4.4 |
| s06_market_day_1 | 7 | village_a | 4.5 |
| s07_quill_arrives | 7 | village_a | 4.6 |
| s08_woods_open | 8 | village_b | 5.1 |
| s09_quill_offer | 14 | farm | 5.2 |
| s10_well_found | 16 | woods | 6.1 |
| s11_clear_road | 17 | village_b | 6.2 |
| s12_first_market | 18 | market | 6.3 |
| s13_festival_announce | 22 | village_a | 6.4 |
| s14_shards_hum | 23+ | interior | 6.5 |
| s15_crop_show | 27 | village_a | 7.1 |
| s16_lantern_night | 28+ | village_a -> woods | 7.2 |
| s17_epilogue | 29 | farm | 9.1 |
| m_h3 / m_h6 / m_h9 | 6 / 15 / 24 | farm / interior / farm | 10.1 |
| t_h3 / t_h6 / t_h6_coda / t_h9 | 6 / 18 / any / 24 | village_a / interior / any / market | 10.2 |
| w_h3 / w_h6 / w_h9 | 9 / 16 / 24 | woods / interior / woods | 10.3 |
Quest-owned scenes (SQ and nooks) are in doc 10.

---

## 12. Canonical pacing, late saves, and missing main quest

This section resolves timing contradictions and fills in the cart repair that the story already depends on. It adds no new feature beyond the existing forage, deliver, wait, follow, visit, and interact actions.

### 12.1 Target days are earliest days, not deadlines

The calendar in section 2 is the intended first-playthrough rhythm. A listed day is an **earliest day** unless the row explicitly says “target.” No scene expires. If the player is elsewhere, farming, or in another scene, queue the beat until the next safe opportunity. Weather dates are targets too: if the player misses the rain interaction, the same letter clue and conversation become available on the next rainy day.

The story's completion dependencies are:

1. Day 1 intro and seed tin.
2. Meet Mira, Tobi, and Wren; open village routes.
3. Open the Hushwood and complete the three Wren riddle markers.
4. Find the Well with a companion; receive the purpose of the Shards.
5. Earn each Shard through the corresponding heart event. Tobi's Shard may wait until Letter 5 is found.
6. Clear the Highgate road through the Tobi's Cart main quest.
7. Announce Lantern Night after the Well is found. The announcement can repeat as a one-line reminder.
8. Hold the Crop Show and Lantern Night when the player is ready and all required flags are true.

The intended first Lantern Night is Day 28. If its requirements are incomplete, the festival is postponed to the first evening after `shards_all` and `crop_show_done`. The Crop Show is also postponed if its Day 27 window is missed. A player never loses the Crop Show entry, festival rewards, letters, or ending by taking extra days.

### 12.2 Intro skip and optional dialogue

The `s00_intro` first card sequence must allow Skip after the player enters a name or accepts the default name. If skipped before name entry, use `Sprout`. The intro is skippable on every first run; `skip: no` in section 3.1 is superseded by this rule.

All three tone choices in every main scene are optional in the sense that the player can Skip the scene; no scene waits for a long free-text answer. If a player opens a scene and leaves the dialogue overlay, pause the scene and resume at the same line. Skip resolves the same flags, grants, quest states, and default branch as watching through.

### 12.3 MQ01 — Tobi's Cart (complete scripted chain)

This is a **main quest**, not one of the 20 side quests. It opens after `woods_open` and Tobi's Heart 3. It has no deadline and uses wood already available through the Hushwood forage spawns. Tobi can receive the wood through the scripted Talk node even when the player has it in a stack; the quest consumes exactly six wood.

#### MQ01-A: The Cart in the Back Room

```
SCENE mq01_cart_start | zone: village_a | when: woods_open and tobi_h3 and not cart_repaired | skip: yes
  [in the square, Tobi rolls a squeaking handcart past the stall; one wheel wobbles]
  TOBI (happy): "Behold: my transport division. It has one wheel and three opinions."
  [the wheel comes off; the cart settles gently into a hay bale]
  TOBI (sweat): "I was going to repair it before you saw. A bold plan."
  TOBI (none): "Six pieces of wood would brace the axle. No hurry."
  CHOICE:
    [Warm] "I'll help you fix it." -> memory(tobi,"You offered to help with the cart")
    [Playful] "Does the wheel have a name?" -> mood(tobi,+1)
    [Honest] "You could have asked sooner." -> affinity(tobi,+1)
  TOBI (none): "I could have. I am practicing."
  start_quest(MQ01)
  journal(quest, "Tobi needs six pieces of wood to mend the cart.")
```

#### MQ01-B: Bring the wood

```
QUEST MQ01 step 1 | type: forage | item: wood | n: 6
  Journal: "Gather six pieces of wood in the Hushwood. It will wait."
QUEST MQ01 step 2 | type: deliver | item: wood | n: 6 | npc: tobi
  Journal: "Bring the wood to Tobi's shop."
```

On delivery:

```
SCENE mq01_cart_deliver | zone: interior | when: MQ01 step 2 ready | skip: yes
  [the back room is crowded with ledgers, jars, and a cart with one wheel missing]
  TOBI (question): "Six pieces. Precisely six. Did you count them or did they?"
  [Tobi kneels beside the axle; the player steadies the frame]
  TOBI (none): "Hold there. I will try the honest version of a hammer."
  [three taps; one squeak; a much smaller squeak]
  TOBI (happy): "It rolls! It rolls in a direction I chose!"
  [the cart sits ready by the door; Tobi does not take it outside yet]
  TOBI (none): "Tomorrow we can clear the road. Today I want to admire this wheel."
  take_item(wood,6) set_flag(cart_repair_started)
  advance_quest(MQ01,3) journal(quest,"Tobi has repaired the cart. Meet him tomorrow by the market road.")
```

#### MQ01-C: A day to set the brace

```
QUEST MQ01 step 3 | type: wait | days: 1
  Journal: "Let the repaired axle settle. Tobi will meet you by the road tomorrow."
```

The wait counts a normal sleep/day transition. The player can continue farming or side quests during it. On the next day, the cart is parked at `market_road`. Tobi waits there until the player arrives.

#### MQ01-D: Clear the road

This hands off to `s11_clear_road` in section 6.2. That scene is available at any time after the wait, not only Day 17. The player may bring Mira by selecting Follow, or use the built-in default staging with Mira already at the road. When the scene ends, set `cart_repaired`, `market_open`, and `mq01_done`; unlock the market portal and complete MQ01. The market remains open permanently.

If Tobi's Heart 3 occurs after Day 17, this whole quest starts later and the rest of the story shifts with it. No dialogue should say that a calendar deadline was missed.

### 12.4 Corrected scene availability table

| Beat | Earliest condition | Safe fallback |
|---|---|---|
| `s00_intro`, `s01_tin` | New save / Day 1 | Can replay the letter from Journal after first viewing |
| `s02_first_help` | Day 2 and `tin_opened` | Trigger at farm after wake-up; tutorial chip can be opened later |
| `s03_tobi_intro` | Day 3 and `met_mira` | Tobi waits at the stall; shop intro is replayable from Talk |
| `s04_wren_intro` | Day 4 and `met_tobi` | Trigger on next visit to the meadow after 17:30 |
| `s05_first_rain` | Day 5 | If skipped, give the same kettle clue on the next rain and unlock Letter 2 |
| `s06_market_day_1` | Day 7 | First visit on or after Day 7; ambient crowd can remain after the intro |
| `s07_quill_arrives` | After the first market postcard | If the player is absent, Quill leaves his card at the farm mailbox |
| `s08_woods_open` | Day 8 and Wren met | Starts at the meadow gate on first interaction; never closes again |
| `s09_quill_offer` | Day 14 and Quill met | If absent, Quill visits the farm at dusk on the next day; the player always refuses the sale politely, playfully, or honestly |
| `s10_well_found` | Three riddles, Day 16+, companion at Well | Companion can be invited at the woods entrance; entering alone shows the non-blocking hint |
| `s11_clear_road` | MQ01 wait complete | Runs on the next interaction at `market_road`; market opens afterward |
| `s12_first_market` | First market entry | One-time welcome; if skipped, Brindle's greeting carries the information |
| `s13_festival_announce` | Day 22+, `well_found` | Repeats as short village chatter until viewed; does not consume a day |
| `s14_shards_hum` | `shards_all` | Can play in the house or on next entry; Shards remain in the Journal if inventory is full |
| `s15_crop_show` | Day 27 target and `festival_announced` | Waits until viewed and can be entered without a crop; everyone receives a ribbon |
| `s16_lantern_night` | `shards_all` and `crop_show_done` | Occurs on the first chosen evening after gates; Day 28 is a target, never a cutoff |
| `s17_epilogue` | `festival_done` | Runs on the next morning, not necessarily Day 29 |

### 12.5 Companion presence and the Well scene

For Riddle 3, the player must have a companion following **at the moment they enter** the `lantern_well` marker. The party may include Mira, Tobi, or Wren. If the companion is Wren, omit her extra arrival beat and have her wait at the Well with the player. If Mira or Tobi is following, Wren enters from `woods_overlook` after the light appears. This prevents two Wren actors from appearing.

The visitor is never required to use a new item or reach a hidden skill check. If the player has not learned Follow, offer a one-tap “Come with me” action at the trailhead. The Journal hint remains: “It wanted company. Ask a neighbor to walk with you.”

### 12.6 Repaired Shard and festival branches

- If the player reads Letter 5 before `t_h6`, the Honest choice “She wrote it off” can be selected immediately and Tobi receives the Ledger Shard in `t_h6`.
- If the player reads Letter 5 later, `tobi_h6_coda` plays at the next safe Talk interaction. `shards_all` is recalculated when the Shard is granted, not when the Heart 6 scene first ends.
- If an inventory is full, Shards and keepsakes go directly to the Journal/Keepsake Shelf with a visible “saved to keepsakes” notice. They are not dropped on the ground.
- The festival uses a short fallback line for any villager whose Heart 9 is unfinished. No absent Heart 9 blocks the gathering or ending.
- If Lark's quest is unfinished, Lark hums the established theme; if complete, the authored ballad is performed. If Quill's quest is unfinished, he may still attend after the ending as a quiet visitor, but he does not get a speaking cameo in the main festival.
- If the Recipe Box quest is incomplete, the feast contains the standard pies and soup. Completion only adds the three visual dishes and a shared mood bonus.

### 12.7 Story bible corrections carried forward

The phrase “not skippable the first time” on `s00_intro` is replaced by section 12.2. Calendar rows and heart-event day numbers are earliest-day gates, not hard dates. The story runtime estimate in section 1 replaces the older GDD estimate of 30–40 minutes. The festival waits for `shards_all` and `crop_show_done`; `festival_announced` alone is not enough. Update `08_STORY_BIBLE.md` section 8.2 and `01_GAME_DESIGN.md` section 4 when these story docs are merged into the project.
