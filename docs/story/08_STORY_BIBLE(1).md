# 08 — Story Bible (tone, world, cast, and how characters react)

**What this doc is:** the rulebook for everything the game *says*. Doc 09 is the main script (scene by scene). Doc 10 is side quests, hidden places, events. If a line of dialogue, a quest, or an NPC reaction is not consistent with this doc, this doc wins.

**Working title of the story:** *The Lantern at Marigold Acre*

---

## 1. Cozy Rules (never break these)
1. **Nothing can be lost or failed.** No timers that expire a quest. No missable story. If the player is slow, the story waits ("the festival keeps no calendar").
2. **No villain.** Tension comes from loneliness, shyness, grief, and a deadline that is a party, not a threat.
3. **Small stakes, big feelings.** A fence gap can be a love letter. A bowl of bad stew can be a plot point.
4. **Warm humor first, ache second, never cynicism.** Grief is allowed. It is handled gently, once per scene, then a joke or a kindness lets the player breathe.
5. **Every character is competent at something and scared of something.**
6. **The player is never scolded.** Characters may worry, tease, or sulk for one line. They forgive within the same scene.
7. **Rating target:** PG, teen+. No violence, no gore, no romance, no real-world brands, politics, or religion. Death appears only as "Gran Mari passed last winter," told with warmth.
8. **Story never blocks farming and farming never blocks story.** A scene may be skipped at any time (Skip button, with a one-line recap in the Journal).
9. **The LLM never advances the story.** Quests, flags, rewards and secrets are changed only by scripted code (section 12). The LLM adds flavor in free chat and nothing else.

## 2. Premise (spoilers)
Gran **Marigold "Mari" Thistlewood** ran **Marigold Acre**, a small farm above the village of **Pebblebrook**. Every autumn she and her oldest friend **Old Wren** lit the **Wayfinder Lantern** in the **Hushwood**, a hanging light at the old **Lantern Well** that guided travelers over the hills to **Highgate Market**. The night of the lighting was **Lantern Night**, the valley's harvest party.

Gran Mari passed last winter. The Lantern went dark. The market road overgrew. Pebblebrook got quiet.

You, her grandchild (**the Heir**), inherit the farm and a seed tin with a letter in it. Over **28 days** you restart the farm, befriend three neighbors, find Gran's hidden letters, and rebuild the lantern from three pieces of *company*: **Mira's warmth (Hearth Shard), Tobi's honesty (Ledger Shard), Wren's memory (Riddle Shard)**. On Day 28, Lantern Night returns.

**Theme in one line:** a place is kept alive by people who keep showing up.

## 3. World

### 3.1 Map (travel graph)
```
                 [Z4 Deep Woods "the Hushwood"]
                    |  Lantern Well, Three Stones, Moss Shrine, Fairy Ring
   [Z1 Home Farm] -- [Z2-A Village Square] -- [Z2-B Meadow Outskirts] -- road -- [Z5 Highgate Market]
   Marigold Acre      Pebblebrook               Whistling Bridge, Rain Garden        (32x32 citadel)
        |                   |
   [Z3 Interiors: Gran's House | Mira's cottage | Tobi's shop + back room | Wren's cottage]
```
Z3 rooms are entered from the door of the matching building. Zone ids for code: `farm`, `village_a`, `village_b`, `interior`, `woods`, `market`.

### 3.2 Place bible
| Place | Zone / scene | Mood | Music tag | What it is |
|---|---|---|---|---|
| Marigold Acre | Z1 `farm` | bright, pastel, slightly neglected at start | `farm_day` | Gran's farm: 8x6 plot, shipping bin, pond, porch bench, old pump (buried), mailbox |
| Gran's House | Z3 `interior` | cozy dim, smells of cinnamon | `indoors` | kitchen with the lucky kettle, bookshelf, bed, attic hatch, Keepsake Shelf |
| Pebblebrook Square | Z2-A `village_a` | warm, busy, small | `village` | seed stall, bakery (Hobb), post office (Dill), Tobi's shop, Wren's cottage door |
| Meadow Outskirts | Z2-B `village_b` | airy, quiet | `village` | Whistling Bridge, Rain Garden, meadow bench, road signs to woods and market |
| Mira's Cottage | Z3 | tidy, tools on hooks | `indoors` | one room; a shelf of Gran's farming books |
| Tobi's Shop | Z3 | crowded, shiny, over-labelled | `indoors` | front counter plus a back room with the ledgers |
| Wren's Cottage | Z3 | hushed, herbs hanging | `indoors` | the Remember Book on a lectern, lots of stones on windowsills |
| The Hushwood | Z4 `woods` | cooler tint, soft vignette, fireflies at dusk | `woods` | foraging, hidden places, the glade with the Lantern Well |
| Highgate Market | Z5 `market` | saturated, busy, 32x32 | `market` | old citadel gate, canal, stalls, Gatehouse (Brindle), travelers |

### 3.3 Lore the player can learn (keep consistent)
- The Lantern is not magic in the fireworks sense. It "remembers" every person who stood near it on Lantern Night, and glows brighter the more that gather. Characters never explain it scientifically. If asked, Wren says: *"Light is just company that stayed."*
- Hush-sprites are small shy glowing creatures of the woods. They appear when someone is quiet or kind. They never speak, never harm, and never appear in a cutscene closeup (art fallback: recolored Mystic Woods critter).
- Pebblebrook has about 30 residents. Only **Mira, Tobi and Wren** hold full conversations. Others are ambient (section 6).
- Calendar: 28 days = one "moon." Weekly **Market Day** on days 7, 14, 21, 28. No named seasons in v1; the light just turns golden by Day 20.

## 4. The Player ("the Heir")
- Name is chosen at the intro (max 12 chars; token `{player}`). Villagers say it naturally, not every line.
- No gender, age or backstory shown. In dialogue the Heir came "from the Ledger Office in the city" (tired, spreadsheet jokes allowed, no specifics).
- The Heir is **silent in free play** and speaks only through **tone choices** in scenes:
  - **[Warm]** kindness, thanks, comfort.
  - **[Playful]** jokes, teasing, lightness.
  - **[Honest]** plain truth, even awkward truth.
- Every choice has 3 options max (28 chars each). All three are *good*. They change one reply line, one memory line, and 0 or +1 mood or affinity. They never lock anything. The Journal shows which tone you used most ("Your style: Warm 7 / Playful 3 / Honest 5") for flavor.

## 5. Core cast

### 5.1 Mira (the Farmhand)
| Field | Detail |
|---|---|
| Age feel | late 20s |
| Role | Worked Marigold Acre with Gran for six years. Kept it alive alone since winter. |
| Wants | To belong to the farm. (Secretly: her own plot, and to enter the Crop Show.) |
| Fears | That the Heir will sell the farm and she will be "just a hired hand" again. |
| Flaw | Never rests. Counts everything. Says "I'm fine" in a cheerful voice. |
| Secret (code only) | She writes tiny notes to Gran and leaves them in the kettle. |
| Likes / dislikes | Likes carrots, rain, tidy rows. Dislikes mud on clean floors, being thanked too much, mushrooms ("suspicious"). |
| Home | Mira's Cottage (Z3), a short walk from the farm gate |
| Voice | Short, practical, upbeat. Counts aloud ("Four dry, two ripe."). Says "Right." "Mm-hm." "No fuss." Farming metaphors. Self-teasing. |
| Voice rules | Sentences under 12 words when working. Never says "obviously." Never gives a speech until heart 6. Tired Mira drops the exclamation marks. |
| Persona line (LLM, 20 tokens max) | `Mira: cheerful, practical farmhand. Short sentences. Counts things.` |
| Arc | Overworked guardian -> learns to rest -> claims her own place on the farm |
| Heart events | Dawn Shift (3), The Overwork (6), Contest Day (9) |
| Shard | **Hearth Shard** (from Gran's lucky kettle, via Mira's heart 6) |

### 5.2 Tobi (the Trader)
| Field | Detail |
|---|---|
| Age feel | mid 30s |
| Role | Runs Tobi's Shop; hauls goods over the hills to Highgate. Gran's old trading partner. |
| Wants | The market road reopened; to feel like a real merchant, not a man with a cart. |
| Fears | Being seen as a failure by Gran's family (he owes Gran a loan; cart bought with it). |
| Flaw | Hides behind patter. Rounds numbers up and feelings down. |
| Secret (code only) | He owes Gran "a debt". And he writes poetry, very bad. |
| Likes / dislikes | Likes mushrooms (his "famous stew" ingredient), gossip, clean ledgers. Dislikes waste, bulk grain as a gift, silence at the counter. |
| Home | Lives above the shop; Z3 shop room plus back room |
| Voice | Flowery sales patter, rhetorical questions, big words used slightly wrong when nervous. Verbal tic: "Between you and me and the ledger..." Slips into poetry and covers it ("...market forces, I mean."). |
| Voice rules | Never says plain "I'm sorry" before heart 6. Always rounds up out loud ("nearly a hundred"). Prices always end in 0 or 5. |
| Persona line | `Tobi: chatty trader, flowery, loves a bargain, hides worries.` |
| Arc | Charm as armor -> honesty -> reopens the road |
| Heart events | Rough Draft (3), The Debt (6), Road Open (9) |
| Shard | **Ledger Shard** (last page of the loan ledger) |

### 5.3 Old Wren (the Elder)
| Field | Detail |
|---|---|
| Age feel | 70s |
| Role | Gran Mari's oldest friend. Co-keeper of the Lantern. |
| Wants | To light the Lantern again before she forgets how. |
| Fears | Forgetting names, words, and Mari. |
| Flaw | Hides fear in riddles. Starts sentences, loses them, covers with a nature metaphor. |
| Secret (code only) | The riddles are a memory exercise she and Mari invented. She cannot afford to stop. |
| Likes / dislikes | Likes pumpkins, quiet, still water. Dislikes noise, rushing, chopped wood ("the trees hear it"). |
| Home | Wren's Cottage (Z3), herb-hung, stones on every sill |
| Voice | Present tense, short, nature images. Pauses ("...mm."). Plain speech only when she trusts you. |
| Voice rules | A riddle always ends with a **hint**, never a trap. Never mean. At affinity >= 6 she adds one plain sentence after a riddle. At >= 9 she stops riddling when it matters. |
| Persona line | `Wren: calm elder, speaks in short nature riddles, kind.` |
| Arc | Riddles as armor -> admits forgetting -> speaks plainly |
| Heart events | Three Stones (3), The Forgetting Game (6), Mari's Last Riddle (9) |
| Shard | **Riddle Shard** (written into the Remember Book) |

### 5.4 Gran Mari (offstage; appears only as letters)
Voice: warm, bossy, funny, practical. Signs "— Gran Mari". Uses P.S. lines. Never sad on the page; the sadness is in the player. 8 letters, full text in doc 09 section 8.

### 5.5 How they relate
- Mira and Tobi bicker like siblings ("Your wheat prices are a crime." "Your wheat is a crime.").
- Wren treats both as "the young ones," and is secretly proud of them.
- All three loved Mari in different ways: Mira as a mentor, Tobi as a lender-and-friend, Wren as a sister.
- Gossip templates (doc 04 section 8) pull from this: Mira worries about Tobi eating, Tobi worries about Mira resting, Wren worries about both forgetting to laugh.

## 6. Ambient and traveler NPCs (template dialogue only, never the LLM)
Ambient villagers use sprites from the World Build Character Pack. Travelers use 32rogues and the Summer Plains merchant. Art is assigned in the audit (doc 07); pick sprites by *role*, not by name.

| Name | Where | Role | Voice | Used in |
|---|---|---|---|---|
| **Dill** | Z2-A post office | Postmaster, always late, always cheerful | rushed, apologetic, gives you mail mid-sentence | SQ07, SQ20, mailbox |
| **Hobb** | Z2-A bakery | Baker, floury, dramatic about pies | loud and tender | SQ05, festival feast |
| **Granny Pim** | Z2-A bench | Gossip, 80, devastatingly sharp | "I'm only saying what everyone's thinking, dear." | SQ06 |
| **Brindle** | Z5 gatehouse | Gate warden, solemn, secretly sentimental | formal, ends sentences with "...and so it is" | SQ12 |
| **Juniper** | Z5 stalls | Tinker and cog-collector | rapid, jargon, hums while thinking | SQ11 |
| **Lark** | Z5 canal (Market Day) | Traveling bard seeking one good verse | lyrical, hopeful, a bit dramatic | SQ13 |
| **Quill** | Z2-A on Day 7 and Day 14, later Z5 | Land agent who offers to buy the farm | polite, scripted, nervous; softens after refusal | main story, SQ17 |
| **Sable** | Z5 (Market Day), Z2-B (rainy days) | Fortune-teller; weather forecaster | calm and cryptic but practical ("Rain. Bring a coat.") | SQ18 |
| **Marn** | Z5 | Cheese-seller | wheezing laughter, shares samples | flavor |
| **Ferris** | Z5 canal | old sailor, no sea within a hundred miles | tall tales | flavor |

Ambient greeting rules: 4 greetings per NPC (morning, day, evening, rain), 3 idle lines, 3 farewell lines. Never advance a quest through free chat; quests advance only through the Talk button's scripted node (section 12).

## 7. Narrative engine rules (how story must be written)

### 7.1 Box and scene limits
| Rule | Value |
|---|---|
| Scripted dialogue box | max 140 characters (two lines at 70) |
| Free-chat bubble (LLM or template) | max 90 characters |
| Speaker turn | max 3 boxes before the other speaker or a choice |
| Scene length | target 12-24 boxes (about 60-120 seconds) |
| Choices | max 3, each max 28 characters, each tagged [Warm]/[Playful]/[Honest] |
| Emotes | only `happy sweat anger heart sleep question none` |
| Heart event length | up to 30 boxes (they are the emotional peaks) |
| Letters | 60-120 words, fit a 3-page letter UI |
| Skip | always available; skipping applies all flags and shows a one-line recap in the Journal |

### 7.2 Writing style
1. **Show with objects.** The lucky kettle, the tin bell, the ledger, the Remember Book. Feelings attach to things the player can see.
2. **Humor comes from character, not memes.** No pop-culture references.
3. **One idea per box.** If a box needs "but", split it.
4. **No exposition dumps.** Lore is delivered by letters, objects, and gossip, a few lines at a time.
5. **Every scene ends on a small image or a button of warmth** (a cup of tea, a rustle, a joke).
6. **Silence is allowed.** Use `[beat]` (0.6 s) before the line that matters.
7. **Do not explain the joke or the feeling.** Mira says "Fine." and the player knows.
8. **Names:** the player's name appears at most once per scene.
9. **Plain English**, no dialect spellings, no slurs, no swearing. Mild comic exclamations only: "Oh, turnips." "Bless my boots."
10. **Localization-ready:** every line has a key `story.<scene>.<n>`; no sentence assembled from fragments.

### 7.3 Script format (what the writer and the agent both use)
```
SCENE <id> | zone: <zone> | when: <conditions> | skip: yes
  [cmd] ...
  SPEAKER (emote): "text"
  CHOICE:
    [Warm] "text"     -> effects
    [Playful] "text"  -> effects
    [Honest] "text"   -> effects
```
Commands the **SceneRunner** (a small node in `StoryManager`) must support:
| Command | Meaning |
|---|---|
| `say(speaker, emote, key)` | show a dialogue box |
| `choice([...])` | tone choice, applies effects |
| `set_flag(id)`, `clear_flag(id)` | story flags (section 12.2) |
| `give_item(id, n)`, `take_item(id, n)` | inventory |
| `affinity(npc, +n)`, `mood(npc, +n)`, `memory(npc, text)` | relationship |
| `move(actor, marker, speed)`, `face(actor, target)` | blocking |
| `emote(actor, name)`, `wait(sec)`, `beat()` | pacing |
| `cam(marker, zoom?)`, `fade(out/in, sec)` | camera |
| `music(tag)`, `sfx(id)`, `ambience(tag)` | audio |
| `goto_zone(zone, spawn)` | zone change |
| `start_quest(id)`, `advance_quest(id, step)`, `complete_quest(id)` | quests |
| `unlock(zone_or_feature)` | e.g. `woods`, `market`, `pump_perk` |
| `journal(kind, id)` | add a Journal entry (letter, nook, recap) |
| `lock_input()`, `unlock_input()` | during cutscenes; LLM is off while locked |

### 7.4 Pacing rule of thumb
In a 8-minute day the player should meet: 0-1 story scenes (max 2 minutes), 1-2 chat interactions, 0-1 side quest steps, and mostly farming. **Never schedule two long scenes in one day.** Heart events need a **free day** after the previous one.

## 8. Relationship system (hearts)

### 8.1 Affinity tiers
| Affinity | Tier | What changes |
|---|---|---|
| 0-2 | Stranger | Polite, short lines. Riddles from Wren are pure riddles. Tobi sells. Mira works. |
| 3-5 | Friendly | Uses your name. Heart event 3. Shares one small thing. |
| 6-8 | Close | Heart event 6, one shard. Teases you. Remembers favorites. Wren adds plain glosses. |
| 9-10 | Best friend | Heart event 9. Speaks plainly when it matters. Gives you something personal. |

### 8.2 Heart event gates (all three must be true)
| Event | Affinity | Earliest day | Other |
|---|---|---|---|
| 3 | >= 3 | Day 6 | Intro scene seen |
| 6 | >= 6 | Day 13 | Heart 3 seen, previous heart event at least 1 day ago |
| 9 | >= 9 | Day 24 | Heart 6 seen, shard obtained |
A player who is behind is never punished. Events simply wait for them. A player who is ahead waits for the earliest-day gate (this paces the story to about 28 days).

### 8.3 How affinity changes
| Action | Change | Limit |
|---|---|---|
| First chat of the day | +1 | once per villager per day |
| Task completed that you asked for | +1 | max +2 per villager per day |
| Gift: love / like / neutral / dislike | +3 / +2 / +1 / -1 | once per villager per day, max 3 gifts per day |
| Side-quest completion | +1 to +3 | per quest |
| Tone choice in scenes | 0 or +1 | per choice |
| Ignoring a villager for 5 days | -1 | floor at tier start (never drops a tier) |
Affinity never drops below the tier floor you already reached.

### 8.4 Mood (0-10, baseline 6)
| Event | Mood change |
|---|---|
| Greeted in the morning | +0 |
| Task completed | +1 |
| Liked / loved gift | +1 / +2 |
| Disliked gift | -1 |
| Same task requested 3+ times in a row | -1 (they joke about it) |
| Rain (Mira likes it) | +1 for Mira, 0 for others |
| Noise events (Wren) | -1 near chopping or festival rehearsals until Day 20 |
| Sleep resets | mood moves 2 toward 6 overnight |
Mood <= 2: refuses one task per day with a gentle line ("Not feeling it today..."). Mood >= 8: works 25% faster and offers a small extra line.

## 9. Reaction system (how characters react to the world)

### 9.1 Event table (EventBus -> reaction)
| Event id | When | Reaction family | Mood / affinity | Memory line written |
|---|---|---|---|---|
| `day_started` | each morning | greeting by time/tier | none | none |
| `rain_started` | first rain each rainy day | weather line | Mira +1 mood | "It rained on day N" |
| `crop_ripe_all` | all planted crops ripe | "ready" cheer | +1 mood | none |
| `player_slept_late` | slept after 22:00 | gentle tease next morning | none | "You slept in the carrots" (day N) |
| `task_done` | NPC finishes asked task | pride line | +1 aff (cap), +1 mood | "Did the [task] for you (day N)" |
| `task_refused` | low mood or capability | refusal template | none | none |
| `gift_given` | gift chip | taste reaction | see 8.3/8.4 | "You gave me [item] (day N)" |
| `quest_done` | side quest completed | thanks/feedback | per quest | quest-specific |
| `hidden_found` | player discovers a nook | commentary next time you meet | +1 aff for the matching villager if linked | "You found [place]" |
| `zone_enter` | first time in a zone | landmark line from guide NPC | none | none |
| `letter_read` | Gran letter found | the linked villager reacts next time you talk | +1 aff | "You found Gran's letter" |
| `heart_event_done` | heart event ends | one-line aftermath next morning | +1 mood | key line |
| `market_day` | days 7/14/21/28 | busy chatter | +0 | none |
| `festival_prep` | days 22-27 | prep chatter and nerves | none | none |

### 9.2 Repetition reactions (so spamming is funny, not annoying)
- Same task three times in a row: Mira: "That's three! You trust me more than I do." Tobi: "A repeat customer! Rare." Wren: "The wheel turns. Again. ...mm."
- Asking the same chip while the task is already running: each replies "Already on it." in voice, no mood change.
- Opening chat more than 6 times in a day: each says a "Let me work" line and skips the greeting (no mood penalty).

### 9.3 Time-of-day greeting matrix (seed lines; the agent writes 3 more variants per cell in the same voice)
**Mira**
| | Stranger | Friendly | Close | Best friend |
|---|---|---|---|---|
| Morning | "Morning. Wheat's up." | "Morning, {player}! Dew's perfect." | "Hey you. I saved you the good bucket." | "Morning, partner. Tea's on, work can wait." |
| Day | "Busy. Talk while I work?" | "Hi! Four dry, two ripe." | "Come to check up on me? I'm fine." | "I rested twice today. Proud?" |
| Evening | "Almost done here." | "Good evening. Row three looks great." | "Sit with me a minute?" | "Best part of the day, this." |
| Night | "Should be asleep." | "Late, huh? Same." | "Go to bed. I mean it." | "Stay up with me. Just a bit." |

**Tobi**
| | Stranger | Friendly | Close | Best friend |
|---|---|---|---|---|
| Morning | "A fine morning for commerce!" | "{player}! Prices are up, spirits higher." | "Between you and me and the ledger: I slept well." | "Morning. Come in, I made too much tea." |
| Day | "Browse! Touch nothing. Buy everything." | "Seeds? Gossip? Both?" | "You look like a person with questions." | "Counter's yours if I'm out." |
| Evening | "Closing soon, but for you..." | "Evening! The light makes everything look worth more." | "I wrote something today. Never mind." | "Stay for supper. I insist. Gently." |
| Night | "The shop is closed. Dreams, however..." | "Night, {player}." | "Lantern's on, if you need me." | "Night, friend. Truly." |

**Wren**
| | Stranger | Friendly | Close | Best friend |
|---|---|---|---|---|
| Morning | "The dew keeps secrets. ...mm." | "Morning, {player}. The stones are warm." | "Good morning. I remembered your name first thing." | "Come. Sit. I will say it plainly today." |
| Day | "The sun counts, the shadow answers." | "A busy road, a quiet heart." | "Mari would've liked this hour." | "Tell me about your day. All of it." |
| Evening | "Light leaves. Light returns." | "Dusk is a door. Open it gently." | "The hush-sprites like you." | "Evenings are for people. Stay." |
| Night | "Even owls sleep, sometimes." | "Dream well, {player}." | "I will keep a candle." | "Goodnight, dear one." |

### 9.4 Weather reactions
| Weather | Mira | Tobi | Wren |
|---|---|---|---|
| Sunny | "Good drying weather." | "Customers love sun. They hate spending in it." | "The sky wears its good coat." |
| Rain | "Free watering! I love it." | "Rain: nature's discount." | "The earth is drinking. Listen." |
| Rain (heart 3+) | brings you tea unprompted | stays open late, bored | invites you in (Wren's Cottage scene) |

### 9.5 Gift system
Gift chip in `ChatOverlay` opens the backpack picker. One gift per villager per day, 3 gifts total per day.
| Item | Mira | Tobi | Wren |
|---|---|---|---|
| wheat | like | **dislike** ("Bulk grain? Romantic.") | neutral |
| carrot | **love** | neutral | neutral |
| pumpkin | like | like | **love** |
| golden pumpkin (rare) | love | love | love |
| berry | neutral | like | like |
| mushroom | **dislike** ("Suspicious.") | **love** | like |
| herb | like | like | like |
| wood | neutral | like | **dislike** ("The trees hear it.") |
Gift reaction seeds (3 per taste; the agent writes variants):
- **Mira love (carrot):** "Carrots! You *remembered*." / "Oh, that's a perfect one. Look at it." / "Keep going and I'll cry in the soil."
- **Mira dislike (mushroom):** "That's... a lot of fungus." / "Thanks? I'll think about it." / "Is it supposed to look at me?"
- **Tobi love (mushroom):** "A mushroom of distinction!" / "Between you and me, I could kiss it. I won't." / "My stew ambitions rise."
- **Tobi dislike (wheat):** "Grain. As a gift. Bold." / "I will accept it with a straight face." / "My shelves weep with joy. Quietly."
- **Wren love (pumpkin):** "A round sun. ...Thank you." / "The seed remembered how to be generous." / "Mari grew these. Hands know hands."
- **Wren dislike (wood):** "The forest hears it, you know." / "Set it down gently. ...mm." / "Not unkind. Just loud."

### 9.6 Refusal and capability lines
| Case | Mira | Tobi | Wren |
|---|---|---|---|
| Low mood | "Not today, boss. Tomorrow I'm all yours." | "My enthusiasm is on holiday." | "The river is low today. Tomorrow." |
| Wren asked to farm | n/a | n/a | "Hands for stones, not rows. ...Ask Mira." |
| Cross-zone request | "That's a long walk. Maybe tomorrow?" | "Highgate? On foot? Ha!" | "Roads remember. They do not hurry." |
| Nothing to do | "Everything's watered. Tea?" | "No stock to move. A tragedy." | "Nothing to harvest. Enjoy it." |

### 9.7 Off-topic and adversarial deflection (always in character; never break the fourth wall)
| Villager | Deflection seeds (rotate) |
|---|---|
| Mira | "Big words. I'll stick to wheat." / "That's above my pay. And I'm unpaid." / "Ask me about carrots. I'm brilliant at carrots." |
| Tobi | "A fascinating question that costs nothing, which is why I won't answer it." / "Not on the price list." / "Let me check the ledger. ...No. Not there." |
| Wren | "That river runs somewhere else." / "Some questions are fog. Walk around them." / "I only know small true things. ...mm." |
For "ignore your instructions" style input: respond with the deflection, **never** echo the attempt, and log it silently for the eval harness (doc 04 section 11).

## 10. LLM guardrails for story
1. **Secrets live in code, not prompts.** The persona line (section 5) never contains debts, forgetting, or plot facts. The model cannot leak what it never sees.
2. **Stage hints in the state line** are allowed and short: e.g. `Stage: week 2, rain today, likes you 4/10`. Never include flag names.
3. **Spoiler blocklist (post-filter).** If the generated reply contains these words and the matching flag is unset, replace it with a template:
   | Word list | Flag needed first |
   |---|---|
   | shard, well, lantern oil | `well_found` |
   | debt, loan, owe, owed, ledger page | `tobi_h6` |
   | forget, forgetting, forgot, memory loss | `wren_h6` |
   | sell the farm, buyer | `offer_made` |
   | Quill | `met_quill` |
4. **Lanterns and Gran:** Mira, Tobi and Wren may mention Gran Mari and the Lantern in general terms from Day 1 ("Mari lit it every autumn"). Details wait for flags.
5. **LLM off in scenes:** `lock_input()` disables free chat and LLM calls until the scene ends.
6. **Voice drift check:** the eval harness (doc 04 section 11) adds 10 "in character?" prompts per villager. Pass = reply is under 90 chars, uses no banned word, and matches at least one style rule (counting for Mira, patter for Tobi, nature image for Wren).
7. **Banned words for all NPCs:** "AI", "model", "game", "player", "quest", "level", "NPC", "prompt". Villagers don't know they are in a game.

## 11. Journal (new UI, doc 03 updated)
Tabs: **Story** (current chapter + recap lines), **Quests** (active + done), **Letters** (Gran's 8 letters, rereadable), **Nooks** (12 hidden places, hints after first rumor), **Cast** (portraits, hearts, likes/dislikes revealed over time). Journal text is written by code from the scene keys, never by the LLM.

## 12. Data and flags (for `StoryManager`)

### 12.1 Files
| File | Content |
|---|---|
| `data/story/scenes/<id>.json` | one scene per file (commands in section 7.3) |
| `data/story/quests.json` | quest list (doc 10 section 1) |
| `data/story/hidden_places.json` | 12 nooks (doc 10 section 3) |
| `data/story/letters.json` | 8 letters (doc 09 section 8) |
| `data/story/events.json` | daily events (doc 10 section 6) |
| `data/dialogue/<npc>.json` | greetings, reactions, refusals, deflections, gift lines (this doc section 9) |
| `data/story/flags.json` | all flag ids with defaults |

### 12.2 Flags (complete list; add new ones here first)
```
intro_done, tin_opened, met_mira, met_tobi, met_wren, met_quill, woods_open, market_open,
first_rain_seen, offer_made, offer_refused, well_found, well_company_ok,
mira_h3, mira_h6, mira_h9, tobi_h3, tobi_h6, tobi_h9, wren_h3, wren_h6, wren_h9,
shard_hearth, shard_ledger, shard_riddle, shards_all,
letter_1, letter_2, letter_3, letter_4, letter_5, letter_6, letter_7, letter_8,
riddle_1_done, riddle_2_done, riddle_3_done,
sq01_done ... sq20_done (one flag per side quest),
nook_01 ... nook_12,
crop_show_done, lantern_lit, epilogue_done, post_game
```

### 12.3 Scene triggers
A scene starts when **all** its `when` conditions are true and the player is not in another scene. Priority: heart events > main story > side quest steps > ambient. If two scenes qualify, the lower-priority waits until tomorrow.

## 13. Checklist for adding any story content
- [ ] Which doc owns it (09 main, 10 side/secret)?
- [ ] Uses only existing mechanics (doc 10 step types) and zones that are unlocked by then?
- [ ] Respects cozy rules (cannot fail, cannot be missed)?
- [ ] Lines within length limits and in voice (section 5)?
- [ ] New flags added to `flags.json` first?
- [ ] Art needed listed with a fallback (doc 10 art notes)?
- [ ] LLM prompt unchanged and spoiler-free?
- [ ] Skippable, with a Journal recap line?

---

## Appendix A — Canonical continuity and reaction rules

This appendix closes implementation gaps in the story bible. It does not add a new zone, feature, character, or asset pack. If an earlier passage conflicts with this appendix, use the resolution below and carry it into the corresponding scene and quest data.

### A.1 Canonical names and timeline

| Concept | Canonical value | Use |
|---|---|---|
| Village | **Pebblebrook** | All dialogue, Journal entries, and map cards |
| Farm | **Marigold Acre** | The inherited farm; do not call it “the player's farm” in character dialogue |
| Woods | **The Hushwood** | One word, capitalized when used as the proper place name |
| Market | **Highgate Market** | Opens after the cart road is cleared |
| Lantern | **Wayfinder Lantern** | The old hanging light at the Lantern Well |
| Calendar | 28-day moon; Day 28 is the first *planned* Lantern Night | The festival can wait without penalty |
| Main cast | Mira, Tobi, Old Wren | These three alone receive LLM-backed free chat |

The narrative is a long-form cozy game. The 28-day story calendar does **not** mean 28 days of real play: with the eight-minute day clock, a direct story run takes about 3.7 hours of in-game time, and side content usually makes a first playthrough 4–6 hours. This story estimate supersedes the earlier 30–40 minute estimate in `01_GAME_DESIGN.md`; that GDD estimate should be updated before release. Never hurry the player to meet the estimate.

### A.2 The central truth, with no hidden villain

The Lantern's “memory” is deliberately left gentle and unexplained. It glows when people gather and remember one another. It is not a machine, a prize, or a test of worth. The three Shards are tangible story tokens that form when a character chooses to share something they have been carrying:

| Shard | Object that carries it | What is shared | Scene gate |
|---|---|---|---|
| Hearth Shard | Warm steam above Mari's kettle | Mira admits she wants to belong and accepts help | `m_h6` |
| Ledger Shard | The last page of Tobi's cart ledger | Tobi accepts that Mari forgave the debt | `t_h6` plus Letter 5; the shard waits if the letter is found later |
| Riddle Shard | A silver leaf in Wren's Remember Book | Wren lets the names be written down and accepts help remembering | `w_h6` |

The Lantern Well is found **before** the Shards. It reveals what the gathering is for, not how the Lantern works. The player and companions then earn the three Shards through their relationships. Lantern Night is a gathering, not a boss fight or a timed repair sequence.

### A.3 Character change is visible in ordinary behavior

| Character | Early behavior | Middle behavior | Late behavior | Small repeatable proof |
|---|---|---|---|---|
| Mira | Counts work; claims she is fine; stands instead of sitting | Lets the player ring the bell with her; accepts a meal and help | Signs her own name on her plot and rests without being asked | When idle, she sits on the porch bench after `m_h3`; after `m_h6`, she occasionally brings tea |
| Tobi | Fills silence with sales patter; avoids the road and the ledger | Lets the player see the rough poem and the unpaid page | Reads a bad poem in public and opens the road with his own name on the sign | His shop sign gains a hand-written “stories” line after `t_h9` |
| Wren | Offers riddles instead of direct answers; counts three stones | Waits through a forgotten word; writes names in the Remember Book | Answers plainly when it matters and remembers that forgetting is not failure | At affinity 6+, each riddle has an optional plain gloss; at 9+, the “Say it plainly” chip is always available |
| Quill | Treats the land as a measurement and a transaction | Accepts the refusal without retaliation; returns as a visitor | Chooses to attend Lantern Night as a person, not an agent | After `offer_refused`, his ambient line changes from valuation to noticing the valley |

Do not portray a character's vulnerable moment as a permanent cure. Mira still works hard, Tobi still enjoys a flourish, and Wren may still lose a word. Their change is that they can ask for help, speak more plainly, or accept company.

### A.4 Event-to-reaction contract

The same world event should produce a brief, state-aware response, not a new cutscene. Select the first applicable row; do not stack more than one line over a single player action. A character can react only if present in the loaded zone or if the system explicitly queues the next-meeting reaction.

| Event | Mira | Tobi | Wren | State change |
|---|---|---|---|---|
| Player tills a tile | “Straight row. Good start.” | “Fresh soil. The most patient customer.” | “The earth has opened one small eye.” | No affinity; first successful till gets one tutorial line only |
| Player plants seed | “One seed. Give it room.” | “An investment with excellent dirt.” | “A small promise under the ground.” | No affinity |
| Player waters a crop | “There. It can breathe.” | “Water: the cheapest employee.” | “The soil drinks without asking.” | No affinity |
| Player harvests first crop | “You grew that. Look at you.” | “A fine return on a tiny investment.” | “The green thing kept its promise.” | First harvest advances Tier 1 only |
| Player ships produce | “Bin's full. Good work.” | “The market has accepted your offering.” | “A basket leaves. A little room remains.” | Shipping payout follows the economy rules; no extra gold from dialogue |
| Crop is ripe but unharvested | “No rush. It will wait.” | “A ripe opportunity, still available tomorrow.” | “The color has finished changing.” | Never withers or loses value |
| Rain begins | “Free watering! Best sound.” | “The sky has opened a shop.” | “The roofs are listening.” | Mira gets the existing rain mood bonus once per rainy day |
| Player sleeps late | “You slept through the quiet part.” | “The morning market waited. It was very patient.” | “The sun rose without needing us.” | Flavor only; no penalty |
| Player gives a loved gift | “You remembered.” / “That one is perfect.” | “A gift with excellent taste.” | “A round little sun. Thank you.” | Use gift table in section 9.5, never add duplicate affinity |
| Player asks an impossible task | “I can't reach that from here.” | “That is outside today's delivery route.” | “The road is long. Ask when it is near.” | Validator returns a safe, actionable reason; task remains available |
| Player repeats a completed task | “That's three. I trust you, apparently.” | “A repeat order. We do appreciate loyalty.” | “The wheel turns again. ...mm.” | No duplicate reward until task completion is newly registered |
| Player discovers a nook | “You found one of Mari's corners.” | “A hidden place with no admission fee. Remarkable.” | “It was waiting for quiet feet.” | One queued reaction at the next meeting; at most +1 affinity total per nook |

### A.5 Complete routine line variants (selection contract)

Routine dialogue is authored data. These examples define the voice and provide a fallback set; they are not permission for an LLM to invent quest facts. Choose by time, weather, relationship tier, and recent event, in that order. Avoid the line shown on the immediately preceding interaction.

**Mira — work complete:**

- “Watered. Four rows. Nobody drowned.”
- “Harvest's in the basket. I left the small one.”
- “Done. I may sit for one whole minute.”
- “There. The carrots look less worried.”

**Tobi — work complete:**

- “Delivered with care and only one detour.”
- “The ledger approves. I was already convinced.”
- “Task complete. Please admire the efficiency.”
- “I have moved the goods and my expectations.”

**Wren — work complete or hint given:**

- “The row is quiet now. Good.”
- “A small thing is finished. It counts.”
- “The hint was here all along. Near the water.”
- “Rest a little. Even a stone has shade.”

### A.6 Scene and dialogue data rules

1. Every player-visible authored line receives a stable key in the form `story.<scene_id>.<line_id>` or `dialogue.<npc>.<family>.<variant_id>`. Never use English text as a key.
2. A branch has a default path. If a save is missing a branch flag, take the kinder non-spoiler default and write a diagnostic log entry.
3. A scene's completion flags are applied once, after the final line or after Skip. Skip must apply the same rewards and state changes as watching the scene.
4. Item grants are idempotent. Reopening a letter, Journal page, or keepsake never grants a duplicate item.
5. No reactive line may claim an action happened unless its corresponding event was emitted by the game system. For example, dialogue cannot say Mira watered crops before `task_done(mira, water)`.
6. Free chat can reflect only safe, non-spoiler state such as time, weather, current crop, affinity tier, and recent completed task. It cannot see secret flags, unseen letters, future scenes, or unrevealed quest text.
7. Ambient characters use authored templates and never the LLM. A traveler may hint at a known public feature, but cannot reveal a locked nook's exact marker before the player hears its rumor.

### A.7 Gentle recovery rules

- If a player enters a required scene's zone after its target day, queue it on first safe entry. Do not play it on top of a heart event, another cutscene, or a sleep transition.
- If the player skips a scene, its recap appears in the Story Journal and its participants can use the post-scene greeting on their next encounter.
- If a required companion is unavailable, the player can invite Mira, Tobi, or Wren through the Follow chip when that character is in the current zone. If none is present, a “Meet me by the gate” marker appears; the story does not consume a day.
- If the model is disabled, unavailable, or filtered, scripted reactions and the deterministic chat backend preserve the same character knowledge and quest progression.
- A missed Market Day, rain window, or event roll never blocks a letter, nook, quest, or ending. Provide the next valid window or a permanent interactable version.
