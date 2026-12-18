# TinyValley — Third-Party Licenses & Asset Audit

> Verified on 2026-12-18 from the archives in `assets/` (extracted outside `res://` to `~/tinyvalley_raw`).
> Per project rules, packs with **non-commercial** or **unverified** licenses block commercial release until replaced or licensed commercially.

## 1. Existing Assets Already in `res://assets/` (Pre-Audit Baseline)

| Local path(s) | Source pack | Verified license | Commercial OK? | Notes / Action |
|---|---|---|---|---|
| `assets/chars/player.png` *(protected)* | Cozy Town Free (`cozy-town-free/characters/1x/player-1.png`) | Cozy Town Free License | **NO (non-commercial only)** | **FLAGGED:** Protected player sprite; left unaltered per owner instruction. Commercial release requires Cozy Town Complete license or replacement. |
| `assets/chars/mira.png`, `assets/chars/tobi.png`, `assets/chars/wren.png` | Cozy Town Free (`neighbor-1.png`, `neighbor-2.png`, and derived/edited `wren.png` sharing 96x768 layout) | Cozy Town Free License | **NO (non-commercial only)** | Same as above; commercial release requires Cozy Town Complete or commercial-OK replacement. |
| `assets/village/*` (29 files, except `stall.png`) | Cozy Town Free (`town-ground.png`, `bakery*`, `cafe*`, `flower_shop*`, `lamppost*`, `bench*`, `terrace*`, `planter*`, `tree_*`, `hedge.png`, `bush.png`, `wildflowers.png`, etc.) | Cozy Town Free License | **NO (non-commercial only)** | Same as above; commercial release requires Cozy Town Complete or replacement with CC0/commercial-OK art. |
| `assets/farm/sl_plants.png`, `assets/farm/chest.png` | Sprout Lands Basic (`Basic Plants.png`, `Chest.png`) | Sprout Lands Basic License (Cup Nooble) | **NO (non-commercial only)** | Credit required (`Cup Nooble`); commercial release requires commercial license or replacement. |
| `assets/farm/cv_crops.png` | Cozy Valley Basic 1.0 (`BASIC_crops.png`) | Unverified (`README.txt` only, no commercial grant in archive) | **UNVERIFIED** | Verify creator itch.io terms or replace before commercial release. |
| `assets/farm/soil_watered.png`, `assets/fx/rain.png`, `assets/farm/house.png` | Unmatched hash in raw ZIPs (`soil_watered.png` appears tinted from Honeyfield `fill_dirt.png`; `house.png` likely edited/cropped) | Unverified | **UNVERIFIED** | Provenance not confirmed against raw archive hashes. |
| `assets/farm/cat_porch.png`, `assets/farm/cat_square.png`, `assets/farm/cat_meadow.png` | Original TinyValley CC0 pixel art (24x24, 6 frames each) | **CC0 1.0** | **YES** | Complete original pixel sprites (idle, blink, nap, walk); replaced earlier grass-emergence CraftPix extract. |
| `assets/farm/*` (22 files), `assets/fx/butterfly_strip.png`, `assets/fx/duck_right_strip.png`, `assets/fx/water_shimmer_strip.png`, `assets/icons/*` (10 files), `assets/village/stall.png` | Honeyfield Free Cozy Farm Starter (Lowbit Lab) | **CC0 1.0 Universal** | **YES** | Verified commercial-OK public domain. |

---

## 2. Full Archive Audit (`assets/*.zip` and loose files)

| Archive / Item | Creator | Tile / Frame Grid | Bundled License Text | Commercial OK? | Attribution | Redistribution Limits |
|---|---|---|---|---|---|---|
| `Honeyfield_Free_Cozy_Farm_Starter.zip` | Lowbit Lab | 16x16 | CC0 1.0 Universal (`LICENSE.txt`, `README.txt`) | **YES** | Appreciated, not required ("Honeyfield by Lowbit Lab, CC0 1.0") | None (CC0 1.0); raw archive kept out of repo |
| `World Build - Character Pack - 0.2.zip` | Anokolisa | 64x64 layered sheets (not 16x16) | Custom Commercial Terms (`Character/Terms.txt`) | **YES** | Appreciated (`Anokolisa`) | Cannot resell/redistribute raw assets |
| `World Build - Environment Pack - 0.4.zip` | Anokolisa | 32x32 tiles/props | Custom Commercial Terms (`Terms.txt`) | **YES** | Appreciated (`Anokolisa`) | Cannot resell/redistribute raw assets |
| `summer_plains_v1.0_standard.zip` | Schwarnhild | 32x32 | Custom Commercial License (`license.txt`) | **YES** | Required ("Schwarnhild - Summer Plains") | Cannot redistribute/resell assets |
| `summer_plains_water_animation_demo.zip` (`water_animation_demo.zip` identical) | Schwarnhild | 32x32 | Custom Commercial License (`info_and_license.txt`) | **YES** | Required ("Schwarnhild - Summer Plains") | Cannot redistribute/resell assets |
| `summer_plains_character_demo.zip` (`character_demo.zip` identical) | Schwarnhild | 44x50 character frames | Custom Commercial License (`info_and_license.txt`) | **YES** | Required ("Schwarnhild - Summer Plains") | Cannot redistribute/resell assets |
| `summer_village_v1.0.zip` | Schwarnhild | 32x32 tiles, 30x48 NPCs | Custom Commercial License (`license.txt`) | **YES** | Required ("Schwarnhild - Summer Village") | Cannot redistribute/resell assets; 32x32 so NOT mixed into 16x16 Z2-B |
| `MedievalVillageExteriorv1.0.zip` | Hypnobius | 48x48 RPG Maker / raw tiles | Custom Commercial License (`LICENSE.txt`) | **YES** | Optional ("Hypnobius") | No NFT/blockchain/AI training; no redistribution |
| `32rogues-0.5.0.zip` (`0.4.0` superseded) | Seth Boyles | 32x32 | Custom Commercial License (`32rogues/LICENSE.txt`) | **YES** | Appreciated ("32rogues by Seth Boyles") | No NFT/blockchain/GenAI; no redistribution |
| `cozy-town-free.zip` | Spaceyyy | 16x16 tiles, 16x24 chars | Cozy Town Free (`LICENSE.txt`) | **NO** | "Cozy Town by Spaceyyy" | Non-commercial only; upgrade via Cozy Town Complete |
| `Sprout Lands - Sprites - Basic pack.zip` | Cup Nooble | 16x16 | Sprout Lands Basic (`read_me.txt`) | **NO** | Required ("Sprout Lands by Cup Nooble") | Non-commercial only; no NFT/AI training |
| `mystic_woods_free_2.2.zip` (`2.1` superseded) | Game Endeavor | 16x16 / 32x32 / 48x48 | Free Version (`read_me.txt`) | **NO** | Appreciated ("Game Endeavor") | Non-commercial only |
| `CozyValley_Basic_1.0.zip` | iclaimthisname | 16x16 | `README.txt` only (no license terms) | **UNVERIFIED** | Verify on itch.io | Kept out of new imports |
| `main-characters-home-free-top-down-pixel-art-asset.zip` | CraftPix | 16x16 | No license file in archive | **UNVERIFIED** | Verify CraftPix free license | Kept out of new imports |
| `Top-Down_Retro_Interior.zip` | Penzilla | 16x16 | No license file in archive | **UNVERIFIED** | Verify itch.io license | Kept out of new imports |
| `Pixel Art Top Down - Basic v1.2.3.zip` | Cainos | 32x32 (`TX Tileset` 256x256 / 512x512) | No license file in archive | **UNVERIFIED** | Verify itch.io license | Kept out of new imports |
| `MPWSP01.zip` | Unknown in zip | 16x16 / 32x32 | `Commissions are welcome!.txt` only | **UNVERIFIED** | Unknown | Kept out of new imports |
| `graphics.zip` | Unknown in zip | Mixed | `Commissions are welcome!.txt` only | **UNVERIFIED** | Unknown | Kept out of new imports |
| `TinyWorld.png`, `Idle Working.png`, `Idle Working(1).png`, `water-example.tmx`, `watertiles-auto.tsx` | Unknown loose files | Mixed (640x640 / 256x32) | None | **UNVERIFIED** | Unknown | Kept out of game |

---

## 3. Original & Engine / Model Licenses

| Item | Type | Source | License | Commercial OK? | Attribution |
|---|---|---|---|---|---|
| `res://assets/original/*` | 16x16 pixel art sprites & tiles | Generated in-project by `tools/prepare_assets.py` | CC0 1.0 / Project Original | **YES** | TinyValley project original art |
| `res://assets/verified/*` | 16x16 sprites, icons, fences, nature | Copied from `Honeyfield_Free_Cozy_Farm_Starter.zip` | CC0 1.0 Universal | **YES** | Honeyfield by Lowbit Lab (CC0 1.0) |
| `res://assets/market_32/*` | 32x32 market tiles, canal water, travelers, merchant | Copied from `summer_plains_*` and `32rogues-0.5.0` | Commercial-OK per bundled licenses | **YES** | Schwarnhild (Summer Plains) & Seth Boyles (32rogues) |
| Godot Engine | Engine | godotengine.org | MIT | **YES** | Godot Engine contributors |
| `godot_llama` / `llama.cpp` | Optional native AI | github.com/mgrigajtis/godot_llama, ggml-org/llama.cpp | MIT | **YES** | Optional runtime only; not bundled in base APK |
| Qwen3-0.6B (GGUF) | Optional AI model | huggingface.co/unsloth/Qwen3-0.6B-GGUF | Apache-2.0 | **YES** | Qwen team (downloaded optionally by user) |

