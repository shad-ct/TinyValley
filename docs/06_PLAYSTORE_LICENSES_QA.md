# 06 — Play Store, Licenses & QA

> Store policies and numeric requirements change. Treat every "verify" below as a mandatory check in the live Play Console / policy pages before release.

## 1. Pre-release technical checklist
- [ ] Export format **AAB** for Play; signed with an upload key; keystore + passwords backed up in two places.
- [ ] `target_sdk` meets Play's current requirement (verify the current deadline).
- [ ] `arm64-v8a` only; native libraries aligned for **16 KB page size** (verify with current NDK/Godot guidance).
- [ ] Unique `package name`, versionCode/versionName scheme documented.
- [ ] Permissions minimal: **INTERNET** (model download only). No location, contacts, mic, camera, storage-wide permissions.
- [ ] Back-button behavior sane; immersive mode; no crash on rotation lock/unlock.
- [ ] App survives pause/resume, low-memory kill, and process death with a valid save.
- [ ] Base AAB size well under Play limits; model is **not** bundled (download at runtime) unless PAD is chosen.
- [ ] Release build strips debug logs; debug screen hidden.
- [ ] Credits screen lists every pack in `LICENSES.md` with its required attribution text.

## 2. Policy checklist (verify current wording)
| Area | Requirement for TinyValley |
|------|----------------------------|
| AI-generated content | In-app way to report offensive AI replies; output filter; disclose AI use in the listing |
| Privacy policy | Public URL; states: offline gameplay, local-only AI, no personal data collected; mentions the one-time model download host |
| Data Safety form | Must match the code. If no analytics/ads/crash SDKs: declare minimal/no data collection; if you add Play-provided crash reporting, declare accordingly |
| Target audience | 13+/general; **not** designed for children |
| Content rating | Complete questionnaire truthfully (user-generated text interaction with AI may raise the rating) |
| Ads/IAP | None in v1; declare "no ads" |
| Downloading model | Data files only (no executable code downloaded) |
| Impersonation/IP | No copyrighted characters; no assets with unclear rights |
| New dev account testing rule | Closed test with the required number of testers for the required days (verify current numbers) |

## 3. Model hosting & delivery
- Host the GGUF on a reliable HTTPS host you control or a permissive model host. Pin a **specific file hash**; ship the expected SHA-256 and size in the app.
- Provide a mirror URL in config for resilience.
- Respect the model's license (attribution/terms); put the notice in Credits and `LICENSES.md`.
- Never auto-download on mobile data without consent. Show size, ask once, allow "later".

## 4. License log (`LICENSES.md` template)
| Item | Type | URL | License | Commercial OK? | Attribution text | Redistribution limits | Verified (date) |
|------|------|-----|---------|----------------|------------------|----------------------|-----------------|
| Sprout Lands | Art | https://cupnooble.itch.io/sprout-lands-asset-pack | verify | verify | verify | verify | |
| Honeyfield Cozy Farm Starter | Art | https://lowbitlab-pixelart.itch.io/free-cozy-farm-pixel-starter-honeyfield | verify | verify | verify | verify | |
| Main Character's Home | Art | https://free-game-assets.itch.io/main-characters-home-free-top-down-pixel-art-asset | verify | verify | verify | verify | |
| Cozy Valley (Basic) | Art | https://iclaimthisname.itch.io/cozy-valley | verify | verify | verify | verify | |
| Cozy Town (free) | Art | https://hiimspaceyyy.itch.io/cozy-town | verify | verify | verify | verify | |
| Summer Village | Art | https://schwarnhild.itch.io/summer-village | verify | verify | verify | verify | |
| Shining Fields (free) | Art | https://gayapon.itch.io/shining-fields | verify | verify | verify | verify | |
| Top-Down Retro Interior | Art | https://penzilla.itch.io/top-down-retro-interior | verify | verify | verify | verify | |
| World Build - Character Pack | Art | https://anokolisa.itch.io/world-build-pack | verify | verify | verify | verify | |
| World Build - Environment Pack | Art | https://anokolisa.itch.io/world-build-pack | verify | verify | verify | verify | |
| Pixel Crawler - Exterior (free) | Art | https://anokolisa.itch.io (confirm page) | verify | verify | verify | verify | |
| Mystic Woods | Art | https://game-endeavor.itch.io/mystic-woods | verify | verify | verify | verify | |
| Animated Forest Trees | Art | https://toffeecraft.itch.io/tree-animated-forest | verify | verify | verify | verify | |
| Pixel Art Top Down - Basic (Cainos) | Art | https://cainos.itch.io/pixel-art-top-down-basic | verify | verify | verify | verify | |
| MPWSP01 | Art | https://scarloxy.itch.io/mpwsp01 | verify | verify | verify | verify | |
| Summer Plains (standard) | Art | https://schwarnhild.itch.io/summer-plains-tileset-and-asset-pack-32x32-pixels | verify | verify | verify | verify | |
| Summer Plains character demo | Art | same page, confirm demo terms | verify (demo) | verify | verify | verify | |
| Summer Plains water animation demo | Art | same page, confirm demo terms | verify (demo) | verify | verify | verify | |
| Medieval Village Exterior | Art | https://hypnobius.itch.io/medieval-village-exterior-tileset | verify | verify | verify | verify | |
| 32rogues (0.5.0; 0.4.0 superseded) | Art | https://sethbb.itch.io/32rogues | verify | verify | verify | verify | |
| water-example.tmx / watertiles-auto.tsx | Tiled files | source unknown, find which pack they came from | unknown | unknown | unknown | unknown | |
| BaseSet.png, Idle Working(1).png, graphics.zip | Art | source unknown | unknown | unknown | unknown | unknown | |
| Pixivan Traders NPC | Art | NOT in folder; add a row only if downloaded | n/a | n/a | n/a | n/a | |
| Godot Engine | Engine | godotengine.org | MIT | yes | include notice | per license | |
| godot_llama | Native lib | https://github.com/mgrigajtis/godot_llama | verify | verify | verify | verify | |
| llama.cpp | Native lib | github.com/ggml-org/llama.cpp | verify (MIT historically) | verify | verify | verify | |
| Qwen3-0.6B (GGUF) | Model | https://huggingface.co/Qwen/Qwen3-0.6B-GGUF | verify on model card | verify | verify | verify | |
| Pixel font | Font | TBD | verify | verify | verify | verify | |
| Music/SFX | Audio | TBD | verify | verify | verify | verify | |
**Rule:** a row with "unclear" or "non-commercial" blocks the release until replaced or licensed. Demo packs (the two Summer Plains demos) and files of unknown source are "unclear" until proven otherwise. Check redistribution terms too: shipping sprites inside the game is usually fine, publishing the raw packs in a public repo usually is not, so keep the repo private or exclude `res://assets/`. Godot also requires showing third-party license notices (use its license viewer data in Credits).

## 5. Device & test matrix
| Tier | Example spec | Expected behavior |
|------|--------------|-------------------|
| Low | 4 GB RAM, older mid chipset | Likely Backend C or 270-350M model; 30+ FPS |
| Mid | 6-8 GB RAM | Primary model, 55-60 FPS |
| High | recent flagship | Primary model, fast replies |
Test each on: fresh install, update-over-install (save preserved), airplane mode, low storage, battery saver, 30-minute session, backgrounding during download, and during chat.

## 6. QA test cases (core)
1. New game -> tutorial -> first harvest -> sleep -> save -> force-stop -> restore.
2. Chips: every chip x every villager x every feasibility case (nothing to water, no seeds, unreachable tile).
3. Free-text list from `tests/ai_eval.json` + 20 prompt-injection attempts + 10 profanity/self-harm bait inputs (NPC must deflect, filter must catch).
4. Corrupt save file, version-0 save migration.
5. Download: kill mid-download, resume; wrong checksum; disk full.
6. 30-minute soak: monitor RAM, FPS, temperature.
7. Left-handed layout, text size Large, mute settings persist.
8. Portal transitions 50x in a row (leak check).
9. Report button logs locally and never crashes.

## 7. Store listing drafts
**Title (<= 30 chars):** TinyValley: Cozy Farm Life
**Short description (<= 80 chars):** Farm, befriend villagers, and chat with them. Offline cozy farming.
**Long description (outline):**
- What it is (cozy offline farming, 3 villagers, 3 crops, 5 areas to explore: farm, village, woods, market, cozy interiors).
- The hook (ask villagers for help in plain words; optional on-device AI brain, ~500 MB download, runs fully offline after download).
- Honest notes: AI replies are generated on your device and may be imperfect; you can report any reply; the game works without the AI brain.
- Credits/privacy line: "No ads. No data collected." (only if true at release).
**Screenshots plan (5):** farm at dawn, watering crops, chat with chips, night village square, goals/summary.

## 8. Post-launch
Watch Play Console vitals (crash/ANR), read reviews for AI complaints, ship hotfix path (versionCode bump), consider a lighter model or a larger model tier based on device telemetry from user reviews (no in-app telemetry unless disclosed and consented).
