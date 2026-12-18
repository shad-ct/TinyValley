# 11 — Hired helpers and in-character NPC chat

**Status:** Planned feature, not implemented. Build it as optional progression on top of the working farm and story systems. All prices below are initial tuning values in in-game gold, never real-money purchases.

## Hire and pay helpers

- Unlock the **Help Board** at the Village seed stall after the player's first harvest and Tobi's shop introduction. Hiring is optional; the player can still farm manually and use existing free one-off requests to Mira and other eligible story villagers.
- **First hire: 100g upfront, 10g per worked in-game day.** Choose one role. **Later hires: 1,000g upfront, 25g per worked day each**, with up to three active helpers total. The higher tier is a late-game expansion, not a story requirement. Put costs, caps and budgets in balance data so they can be tuned without code changes.
- Start with two roles: **Fieldhand** (harvest if enabled, water dry crops, and plant on tilled soil) and **Runner** (buy approved seeds and deliver them to farm storage). Multiple staff can hold a role. No model is required.
- A helper works the normal daytime shift in game time. There is no real-time/offline accrual when the game is closed. On a day when the player is in another zone, advance the same deterministic job state with off-zone simulation.
- Reserve a worker's daily wage before the first useful action. Charge it **once per worker per in-game day** if work succeeds; release the reservation if no work succeeds. Show wages separately in the day summary. If gold is insufficient the helper rests and explains why; there is no debt, automatic dismissal, reputation loss or crop spoilage.
- The board shows name, role, active routine, schedule, next action, and costs. **Pause** keeps the hire and preferences with no wage on future days unless work already succeeded that day. **End contract** stops future actions; show the non-refundable upfront fee and confirm before ending it. Neither action penalizes story affinity.

## Standing orders

| Job | Player configures | What the game does |
|---|---|---|
| Buy seeds | Approved shop, seed type, target stock, per-order/shift gold cap | Buy only the shortfall against the chosen stock target, within shop stock, current price, farm storage capacity and the approved cap. Skip if the shop is closed or route is locked. Credit seeds to farm storage once after a completed order. |
| Plant seeds | Plot, crop, seed source, optional per-day cap | Use existing seeds from the selected farm stock. Plant only eligible empty tilled tiles in that plot; don't remove or replace crops. |
| Water crops | Plot | Water only dry planted tiles within that plot. On rain days skip tiles already watered by rain. |

- Example: choose a Runner with “keep 8 wheat seeds in storage, max 40g per day” and a Fieldhand with “plant wheat on the north bed, then water it.” Once confirmed, both routines repeat on later workdays without another request.
- A buying budget is separate from wages. Display both before confirmation. Confirm the seed type, shop, stock target, and cap when creating or editing a purchase routine. Never substitute goods, enter a locked zone, borrow gold or change the cap automatically.
- Reserve resources and claim tiles before dispatching work. Settle stock, gold and progress atomically so reloading, pausing, two workers, or crossing a zone boundary cannot buy/order/plant/charge twice. Prioritize assigned purchase → delivery → planting → watering when actions depend on each other. If work can't proceed, show a specific reason and retry on the next eligible shift. A player action wins over an uncommitted helper job.
- Persist contracts, role/capability IDs, assignments, budgets, pause state, last paid day, and in-progress jobs using stable IDs. An old save starts with no hires. Existing villager schedules, one-off jobs, economy, and story triggers remain intact.

## Chat in each NPC's own voice

- **Chat** is a conversation, not an implicit job. If you ask “Why do you like the rain?” Mira answers from her practical farmhand perspective. Tobi answers with merchant patter; Wren uses quiet images and gives plain wording when her story state permits. Helpers answer in a consistent first-person voice tied to their role and work they've actually done.
- Keep Mira, Tobi and Wren's current canon. Each hire gets an authored persona profile with a display name, role, voice cues, likes/dislikes, a short public backstory, approved local knowledge, permitted jobs, and sample lines. Give profiles stable IDs. Don't add hires to the main story cast by default; other ambient villagers and travelers remain template-only.
- For model-backed chat, supply only the active speaker's compact profile, time/weather, known location, public farm/work facts, visible relationship state if applicable, and at most two event-backed memories. Filter context by what the NPC can know at that story stage. Do not include another NPC's private knowledge, locked plot, unseen letters or arbitrary save data. Keep one shared optional local model; no model per worker and no background inference for chores.
- Use authored in-character templates for offline play, an unloaded or failed model, unsupported questions, or a filtered reply. All core functions, including hiring and recurring jobs, must work with the model disabled. Keep free-chat replies within the existing 90-character limit; retain safe filtering and Report.
- Use distinct **Chat**, **Ask for help**, and **Manage jobs** actions. A clearly phrased one-off command can still use the existing rules; a question, hypothetical, quoted instruction, or negated request must not start a task. Free text may suggest a structured order, but only the player's confirmed UI action plus deterministic validation creates or changes a paid contract or purchase routine. The model never spends gold, grants rewards, updates flags, or says an action succeeded before the matching game event.

## Acceptance checks when implemented

1. Hiring previews the fee and wage, refuses insufficient funds without a change, and adds a working roster entry only after confirmation.
2. With the model disabled, an authorized Runner buys under budget, a Fieldhand plants and waters, and both continue correctly across save/reload and zone travel.
3. No charge on a no-work or paused day; only one wage per worker per worked day. Rain, low funds, full storage, sold-out seed, room switches, and overlapping plots do not lose gold or duplicate work.
4. Ask the same question to Mira, Tobi, Wren and a helper: each sounds distinct; none reveals a locked fact or confuses a question with a command.
5. Attempt to raise a budget, buy an item or trigger a quest through chat alone: no privileged state changes without a valid player action.

### Full-plot care and Harvest

Select **Main Farm Plot (48 tiles)** to cover both the North and South beds (24 tiles each). Narrow bed orders still affect only the selected bed. Fieldhands harvest ripe crops first when enabled, water dry growing crops, then plant the selected seed in empty tilled soil and water it if enabled. They do not till new ground. **Harvest** is off by default, including on old orders; toggle it via **Help Board → Edit Order**. Produce goes into the player’s bag and stays on the plant if the bag is full. Existing shifts, planting caps, and one-wage-per-workday rules still apply.
