# 12 — Cats and ambient creatures

**Status:** One pettable porch cat is implemented, but playtesting found broken-looking art and too few cats. Target: three distinct pettable cats with complete idle, walk, and rest frames. Other critters remain optional.

## First cat: Gran’s porch

- Spawn one cat on the farm near the porch, once the farm is playable. Give it a stable ID and a small routine: nap on the porch, wander between safe nearby spots, and shelter by the house when it rains. Do not spawn it on crops, doors, portals, or interaction spots.
- When the player approaches, use the existing Interact control and label it **Pet**. Support keyboard and touch. During the short response, the cat stops moving and gives a purr, heart or blink, then returns to its routine. Make the response visible even with sound off. If a dedicated pet animation is missing, hold the idle frame and use the heart effect.
- Give repeat petting a short animation cooldown, without leaving the player stuck. The cat is nonblocking and never interrupts a story scene. No feeding meter, neglect penalty, mandatory adoption, combat, or quest reward.
- Do not use the current cropped strip (`assets/farm/cat_porch.png`) as a walking/idle loop. The source `PNG/cat_animation.png` is a cat emerging from grass, with partial appearances in many frames. Re-slicing it does not create a full-body walking cat. Keep it only for an optional grass ambush effect, or leave it unused. Use a complete cat sprite sheet instead (a small original pixel sprite set is fine). Inspect actual frame boundaries and draw every frame at game scale before calling the art fixed.

## Town population and movement

- Target **three cats total**, with just one identity and actor per spot: Gran’s existing porch cat, one by the quieter edge of Pebblebrook Square, and one near a dry Meadow bench or hedgerow. If a planned spot is obstructed, pick a nearby safe alternative in the same zone.
- Give each a distinct silhouette or coat and its own marked nap spot, short roaming route and time/weather habit. A static nap is fine; a cat walking should use a real walk loop and face its direction. Return to idle at stops. No random teleporting to simulate movement and no duplicate actors when revisiting zones.
- Reuse the current Pet action and nonblocking interaction priority. Test petting each cat, a zone round trip, rainy conditions, and a save reload without spawning copies. Cats do not roam into crops, water, door/portal markers, or active story routes.

## Other creatures

- Sparrows can hop and peck near the Village Square. Butterflies drift past farm flowers; ducks follow short pond-side loops.
- These creatures do not need AI, chat, jobs, or persistent simulation off-zone. Keep small populations and simple movement; they should make the setting feel lived in, not get in the player's way.

## Acceptance

- Pet can be triggered by touch and keyboard without stealing a nearby door, crop, or villager interaction.
- The cat responds clearly and resumes its routine. Reentering the farm or loading a save never duplicates it.
- The cat and ambient creatures work offline, don't change quest progress, and never block the player or farm work.
