# TinyValley

An offline cozy farming and story game for Android, built with Godot 4.8. Restore Gran's farm, meet the people of Pebblebrook, and follow her letters through the Hushwood to Highgate. The main story ends with a celebration and leads into optional free play. Farm helpers, pettable cats, side quests and secrets are optional.

## Play on Android

- Use **TinyValley-release-local.apk** for play and **TinyValley-debug.apk** for debugging. These are ARM64 test-signed APKs, not store builds. See [the Android build notes](docs/17_NATIVE_AI.md) for the checksums and test status.
- The locally built APKs are not included in this public repository. If updating a previous TinyValley test build, install over it without uninstalling. Stop on a signature mismatch so you don't lose the existing save.
- For optional offline NPC dialogue, open **Menu → Settings → AI Brain → Download model** (397 MB). Once verified, enable AI villagers and use **Talk → Chat**. No Ollama, API key or internet connection is needed for replies after setup. Story and farm jobs work without the model.

## Work from this source checkout

1. Restore local game art into the paths listed in [the asset inventory](docs/18_SOURCE_CHECKOUT.md). This checkout contains original/CC0 art, but does not include all third-party textures or asset archives. A bare clone does not reproduce the full game visuals or build.
2. Open the project in **Godot 4.8** and let it import. Press F5. Desktop controls: WASD/arrows to move, Space to use the tool, E to interact, 1–4 to select tools.
3. Run *bash tools/run_checks.sh* for headless tests. To verify the exact APK you plan to share on an authorized USB-debugging device, run *bash tools/run_checks.sh --apk builds/TinyValley-release-local.apk*. This mode installs the specified file without re-exporting. *--device* without *--apk* exports a separate temporary debug APK.
4. To export locally, copy *export_presets.android.example.cfg* to *export_presets.cfg*, install the matching Android export templates, and set up the Java and Android SDKs and test signing in Godot. Keep private signing settings out of Git.

## Non-commercial project and art credits

TinyValley is a non-commercial project and is not for sale. We do not own the third-party artwork. It remains the property of its creators and is subject to each pack's own terms. This repository does not grant permission to redistribute that art.

- [Cozy Town](https://hiimspaceyyy.itch.io/cozy-town) by Spaceyyy
- [Sprout Lands](https://cupnooble.itch.io/sprout-lands-asset-pack) by Cup Nooble
- [Cozy Valley](https://iclaimthisname.itch.io/cozy-valley) by iClaimThisName
- [Honeyfield](https://lowbitlab-pixelart.itch.io/free-cozy-farm-pixel-starter-honeyfield) by Lowbit Lab
- [Summer Plains](https://schwarnhild.itch.io/summer-plains-tileset-and-asset-pack-32x32-pixels) by Schwarnhild
- [32rogues](https://sethbb.itch.io/32rogues) by Seth

Get third-party packs from their creators. See [the full art credits and pack notes](LICENSES.md) and [the local art paths](docs/18_SOURCE_CHECKOUT.md). The current local APKs are not a public release.

## Project docs

- [Build handoff](BUILD_HANDOFF.md) and [playtest fixes](docs/13_PLAYTEST_FIXES.md)
- [Story Bible, main script, and quest specs](docs/story/) (**spoilers**)
- [Art credits and source notes](LICENSES.md)
- [AI runtime and Android build checks](docs/17_NATIVE_AI.md)

The main story, helpers, cats, and native NPC chat are implemented. The local packaging snapshot passed 700 automated checks; actual AI replies were verified on desktop. A physical Android smoke test and production signing are still outstanding.
