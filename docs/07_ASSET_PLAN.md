# 07 — Asset Plan (every file in `~/Downloads/game` has a job)

**Goal:** every asset pack you downloaded appears in the shipped game, with no style clashes and no license surprises.
**Status of this doc:** built from your folder *listing* only. Nobody has opened the archives yet. Tile sizes marked `?` or "verify" are guesses until you run `tools/asset_audit.sh` and paste `assets_manifest.md` back (see section 8).

## 1. Rules
1. **Raw archives never go inside the Godot project.** Extract to `~/tinyvalley_raw/` (the audit script does this). Copy only the sheets we actually use into `res://assets/`. Godot imports every PNG it sees, which bloats the build and slows the editor.
2. **One base pack per zone (or district).** Other packs in that zone are *prop or character sheets only*. Mixing four full tilesets on one screen looks like a collage.
3. **Never mix 16x16 and 32x32 on one screen.** A 32 px pack goes to Zone 5 only. Do not scale art (down-scaling destroys pixel art; 2x up-scaling gives mismatched pixel density).
4. **"Used" means:** at least one sprite or tile from the pack is in a shipped zone or the UI, *and* it is listed in `res://assets/ASSET_USAGE.md` (section 7).
5. **No import without a license row** in `LICENSES.md` (doc 06). Demo and "free" packs are the likeliest to forbid commercial use. See section 6.
6. **Unknown source = cannot ship.** If we can't say who made a file and under what license, it stays out of the build.

## 2. What is actually in your folder

### Found and mapped to a zone (23 items)
Rows 1-23 of the inventory table in section 4: 21 pack archives (counting the older 32rogues version) and 2 Tiled water files.

### Missing from the folder (3 packs from the earlier plan)
| Pack | Was meant for | What to do |
|---|---|---|
| Pixivan **Traders NPC** | the 3 villagers (it was my MVP villager pack) | **Replaced** by World Build Character Pack (check style fit in audit). If you download Traders later: Zone 2 townsfolk. |
| **TinyWorld** | village | Not needed (Zone 2 already has 4 packs). If downloaded: Zone 2-B. |
| Pixivan **Forest tileset** | woods | Not needed (Zone 4 already has 6 packs). If downloaded: Zone 4. |

### Not game assets (excluded on purpose)
| File | Why |
|---|---|
| `Winter Break Habit Tracker.pdf` | Looks like a personal document. Keep it out of the repo. |
| `nitro_town_phase1.zip` | The name looks like a different project (a racing game). If it really contains farm art, tell me and I'll assign it. |
| `docs/` | These docs. Move them into the repo as `docs/`. |

### Unknown files (4 items, identify in the audit)
`BaseSet.png`, `Idle Working.png`, `Idle Working(1).png`, `graphics.zip`. Resolution rule in section 5.

## 3. Zones and their art (5 zones, 6 scenes)

| Zone | Scene(s) | Tile | Base pack | Prop / character sheets | Purpose |
|---|---|---|---|---|---|
| **Z1 Home Farm** | `world_farm` | 16 | Sprout Lands | Honeyfield (props, crops, UI), Main Character's Home (house, yard) | farming loop, shipping bin, bed door |
| **Z2-A Village Square** | `world_village_a` | 16 | Cozy Valley | Cozy Town (shop fronts, seed stall) | villagers hang out, seed stall, gossip |
| **Z2-B Meadow Outskirts** | `world_village_b` | 16 | Summer Village | Shining Fields (meadow, flowers, field edges) | quieter area, portal to woods and market road |
| **Z3 Interiors** | `world_interior` (rooms) | 16 | Top-Down Retro Interior | Honeyfield props to fill gaps | player home (sleep/save), Mira's home, Tobi's shop, Wren's cottage |
| **Z4 Deep Woods** | `world_woods` | 16 | Mystic Woods | World Build Environment (terrain), Cainos Basic (props), MPWSP01 (props), Animated Forest Trees (tree canopies), Pixel Crawler Exterior (ruined shrine glade) | foraging, atmosphere, Wren's hints |
| **Z5 Citadel Market** | `world_market` | **32** | Summer Plains | Summer Plains water demo (animated canal), Summer Plains character demo (a merchant), Medieval Village Exterior (gate, stalls, houses), 32rogues (travelers, shopkeepers, item icons) | rare/rotating seeds, better sell prices, travelers |

**Characters (all zones, 16 px):** World Build Character Pack for Mira, Tobi, Wren and any extra townsfolk. Z5 uses 32rogues for travelers (template dialogue only, no LLM).

**Style-risk warning:** Sprout Lands (pastel), Cozy Valley, Summer Village, Mystic Woods (darker), Cainos and Pixel Crawler are all "16 px" but are different art styles. Expect some mismatch. Mitigations: base pack per zone, other packs only as props, keep zones as separate scenes with their own mood (woods is allowed to look darker), and a palette check in the Phase 2 gate. If a prop clashes badly, redraw it or drop that file (section 5 explains how that affects "all used").

## 4. Inventory: every item, one row

Tile column: `16`/`32` is from your original list or the pack name; `?` means unknown until audited.

| # | File in your folder | Pack (inferred from file name) | Tile | Zone | Role | Phase | Notes |
|---|---|---|---|---|---|---|---|
| 1 | `Sprout Lands - Sprites - Basic pack.zip` | Sprout Lands | 16 | Z1 | terrain, crops, fences, tools, player | 1 | Core look of the game |
| 2 | `Honeyfield_Free_Cozy_Farm_Starter.zip` | Honeyfield | 16 | Z1 + UI | HUD icons, panels, extra crops/props | 1 | Also used as filler in Z3 |
| 3 | `main-characters-home-free-top-down-pixel-art-asset.zip` | Main Character's Home | 16 | Z1 | player house exterior, yard, door to Z3 | 1 | Verify it matches Sprout Lands |
| 4 | `CozyValley_Basic_1.0.zip` | Cozy Valley | 16 | Z2-A | square ground, paths, decor | 2 | |
| 5 | `cozy-town-free.zip` | Cozy Town | 16 | Z2-A | buildings, shop fronts, seed stall | 2 | |
| 6 | `summer_village_v1.0.zip` | Summer Village | 16 | Z2-B | houses, props | 2 | |
| 7 | `Shining Fields_free_v1.1.rar` | Shining Fields | 16 | Z2-B | meadow, flowers, field edges | 2 | `.rar`: needs `p7zip-full` |
| 8 | `Top-Down_Retro_Interior.zip` | Penzilla Retro Interior | 16 | Z3 | all interior rooms | 2 | |
| 9 | `World Build - Character Pack - 0.2.zip` | Anokolisa World Build (characters) | 16 (likely) | all | Mira, Tobi, Wren, townsfolk | 2 | Replaces missing Traders pack |
| 10 | `World Build - Environment Pack - 0.4.zip` | Anokolisa World Build (environment) | 16 (likely) | Z4 | woods terrain, cliffs, water | 3 | |
| 11 | `Pixel Crawler - Free Pack (Exterior 0.1).zip` | Pixel Crawler | 16 (likely) | Z4 | ruined shrine / camp glade | 3 | Wasn't in the original list; confirm source and license |
| 12 | `mystic_woods_free_2.2.zip` | Mystic Woods | 16 | Z4 | woods base, ambient critters (no combat) | 3 | |
| 13 | `AnimatedTreeFree.zip` | Animated Forest Trees | ? | Z4 (+ Z1 border if size fits) | animated tree canopies | 3 | |
| 14 | `Pixel Art Top Down - Basic v1.2.3.zip` | Cainos Basic | 16 per your list, may be 32 | Z4 | rocks, bushes, ruins, props | 3 | **Verify size.** If 32, it moves to Z5 |
| 15 | `MPWSP01.zip` | MPWSP01 | ? | Z4 | woodland props | 3 | Audit decides |
| 16 | `summer_plains_v1.0_standard.zip` | Summer Plains | 32 | Z5 | ground, paths, nature | 3 | |
| 17 | `summer_plains_water_animation_demo.zip` | Summer Plains water demo | 32 | Z5 | animated canal / moat | 3 | **Demo: license risk** |
| 18 | `summer_plains_character_demo.zip` | Summer Plains character demo | 32 | Z5 | one merchant character | 3 | **Demo: license risk** |
| 19 | `MedievalVillageExteriorv1.0.zip` | Medieval Village Exterior | ? (likely 32) | Z5 | gate, stalls, houses | 3 | |
| 20 | `32rogues-0.5.0.zip` | 32rogues | 32 | Z5 | travelers, shopkeepers, item icons | 3 | Humanoids and items only, no monsters |
| 21 | `32rogues-0.4.0.zip` | 32rogues (older version) | 32 | Z5 | superseded by 0.5.0 | 3 | Diff against 0.5.0, use any sprite that only exists in 0.4.0 |
| 22 | `water-example.tmx` | Tiled map (water example) | ? | Z5 (or matching zone) | reference for water edge layout | 3 | Godot does not read Tiled files natively |
| 23 | `watertiles-auto.tsx` | Tiled tileset (water autotile) | ? | same as 22 | rebuild as a Godot TileSet terrain | 3 | Pair with 22; confirm which pack it belongs to |
| 24 | `docs` | our docs | n/a | n/a | move into repo | 1 | not an asset |
| 25 | `Idle Working.png` | unknown | ? | decide in audit | probable character animation | 1 (audit) | See section 5 |
| 26 | `Idle Working(1).png` | probably a duplicate of 25 | ? | same as 25 | | 1 (audit) | Audit compares bytes |
| 27 | `BaseSet.png` | unknown (likely a tileset sheet) | ? | decide in audit | | 1 (audit) | See section 5 |
| 28 | `graphics.zip` | unknown | ? | decide in audit | | 1 (audit) | See section 5 |
| 29 | `nitro_town_phase1.zip` | probably another project | n/a | none | excluded | n/a | Tell me if wrong |
| 30 | `Winter Break Habit Tracker.pdf` | personal document | n/a | none | excluded | n/a | Keep out of repo |

Count check: 27 art items to place (23 mapped + 4 unknown), 2 exclusions (rows 29-30), and `docs` (row 24, not art). Total 30 rows = the 30 entries in your `ls`.

## 5. Unknown and duplicate files: how each gets resolved
| Situation | Rule |
|---|---|
| PNG is a **character sheet** (grid of poses) | Use as an NPC/farmhand work animation in the zone matching its tile size (candidate: "Idle Working" as the farmhand watering/harvesting pose) |
| PNG/ZIP is a **tileset** | Assign by tile size: 16 -> a zone that lacks coverage (Z2 or Z4), 32 -> Z5 |
| Two files are **byte-identical** | Keep one, record the duplicate in `ASSET_USAGE.md` as "same file as X". It counts as used. |
| Older version of a pack (32rogues 0.4.0) | Use 0.5.0 as the source. Diff sprite lists, import anything only in 0.4.0, otherwise mark "superseded" |
| A pack whose art clashes with its zone | Try it as props only. If it is still ugly, tell me. Then you decide: redraw, move it to another zone, or drop it (and accept that "all used" has an exception). |
| Source and license cannot be established | Does not ship. Delete or replace |
Honest note: "every pack used" and "every zone looks coherent" can conflict. The plan puts each pack in a role where it has the best chance to fit, but art quality wins if they conflict.

## 6. License risks to check first (Phase 1, before building anything)
- **Demo packs** (Summer Plains water demo and character demo) are often teasers of a paid pack, sometimes with non-commercial terms. Treat as "unclear" until you read the license text.
- **"Free" packs** often allow commercial use *with credit* or forbid redistribution of the raw files. Redistribution matters: shipping sprites inside your game is allowed under most licenses but publishing the raw pack in your repo is not. **Keep the repo private or exclude `res://assets/` from public pushes.**
- **Credit lines** for all packs go in the in-game Credits screen. With 20+ packs, the credits screen needs a scrolling list: build it from `LICENSES.md`.
- Pixel Crawler and the two World Build packs come from the same author. Read each license separately; terms can differ per pack.
- If a pack is non-commercial, it cannot ship on Play. Options: buy a license, or replace it and move its zone role to another pack.
- This is why the license audit happens for **all** packs in Phase 1 (cheap), not when each zone is built (expensive surprise).

## 7. `res://assets/ASSET_USAGE.md` (coverage log, agent keeps it current)
```
| Pack | File imported (path) | Used in (scene) | Role | License row ok? |
|------|----------------------|-----------------|------|-----------------|
```
**Coverage gate (Phase 3):** every pack in section 4 (rows 1-23, 25-28) has at least one line here, or an explicit "excluded: reason" line approved by you.

## 8. Audit workflow (do this before Phase 1B)
1. Install a rar tool if you don't have one: `sudo apt install p7zip-full`
2. Run (my assumption: your project folder is `~/Projects/tinyvalley`; change it if not):
```bash
mkdir -p ~/Projects/tinyvalley/tools && cp ~/Downloads/asset_audit.sh ~/Projects/tinyvalley/tools/ && cd ~/Projects/tinyvalley && bash tools/asset_audit.sh ~/Downloads/game
```
3. It writes `~/tinyvalley_raw/assets_manifest.md`. Paste that file back to Claude (or to the agent in Phase 1B). It contains tile-size guesses, license text found, and duplicates.
4. We then fix this doc's `?` cells and fill `LICENSES.md`.

## 9. Scaling and camera rule (fixes an earlier mistake)
Use **integer zoom only**. Pick zoom so on-screen tile size is the same in all zones:
- 16 px zones: `Camera2D.zoom = Vector2(4, 4)` (64 px on screen)
- 32 px zone (Z5): `Camera2D.zoom = Vector2(2, 2)` (64 px on screen)
Tune by whole steps per device (3 and 1.5 is *not* equivalent: a 1.5 zoom makes pixels shimmer). Values live in `data/zones.json` (doc 02).

## 10. Import and size budget
- Import settings for pixel art: filter `Nearest`, mipmaps off, compression `Lossless` (lossy/VRAM compression smears pixels).
- Pack tiles into one atlas per zone; one `TileSet` per zone.
- Do not preload other zones. `ZoneManager` frees the old zone on transition.
- Budget: assets under about 60 MB in the AAB, base AAB under the 150 MB target in doc 02. Check after Z4 and Z5 are added.

## 11. Folder layout inside the project
```text
res://assets/
├── ASSET_USAGE.md
├── farm_16/        sprout_lands/  honeyfield/  main_home/
├── village_16/     cozy_valley/  cozy_town/  summer_village/  shining_fields/
├── interior_16/    retro_interior/
├── woods_16/       mystic_woods/  world_build_env/  cainos_basic/  mpwsp01/  animated_trees/  pixel_crawler/
├── market_32/      summer_plains/  medieval_exterior/  rogues32/  water_tiled/
├── characters_16/  world_build_chars/  (plus any audit-assigned sheets)
└── ui/             (Honeyfield UI + our own icons)
```
