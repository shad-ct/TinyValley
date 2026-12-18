# TinyValley Android release candidate

- APK: `builds/TinyValley-rc1-debug.apk`; source changes through `336e3c9`.
- SHA-256: `4ab0ff5e031ffc88fe625110399e87aad7f673e89cc6c3b219364dca56dfbef4`.
- Signed with the same debug signing certificate as the Day 1 APK. Signed sideload build, not a Play Store release. Existing build files were not overwritten.

## What is ready for playtesting
- The main story through Quiet Days, followed by optional free play. Adel reached the epilogue with all 3 shards in a prior build.
- The true epilogue now fires a one-time confetti celebration, also on loading an already-finished save that has not seen it. Optional Goals only show a small completion toast.
- Wren’s introduction, the Hushwood gate, the Well and the epilogue now connect Gran’s lantern to the player’s journey. The Journal directs the player north after Whistling Bridge. Relationship objectives point to the next scene, rather than treating max hearts as story completion. Existing story canon files, quest gates, and rewards were not rewritten.
- Highgate has real market awnings, simpler paving, and continuous animated canal tiles with three bridge decks. Portals, shop markers, water blockers, and quest anchors are unchanged.
- Full-plot hired fieldhand coverage and optional harvesting, cats, bridge and interaction fixes, cart HUD fixes, and the offline fallback are present.

## What was verified
- Godot 4.8 isolated import and headless suite: **698 passed, 0 failed**.
- Rendered desktop previews: `builds/TinyValley-rc1-highgate.png` and `builds/TinyValley-rc1-finale.png`.
- Android debug APK signature verified. No physical Android install, extended soak, or device performance test was run on this candidate.
- The native on-device AI inference engine is not bundled or verified; this build uses deterministic offline NPC replies. No store submission or public distribution was attempted.

## Phone acceptance checklist
1. Update over the previous APK without clearing storage; continue an epilogue save. Confirm the celebration appears once, dismisses, and does not replay after reopening.
2. Start a fresh save with no model. Check first-day hints, sleep, and meeting Mira.
3. Return to an existing farm. Set a worker to Main Farm Plot and Harvest on; verify planting, watering, and ripe produce in Bag. Open the Journal to check the next actionable story objective.
4. Walk to Highgate and back. Check canal, bridge crossings, market shops, and Gatekeeper’s Niche. Background and resume the game, then confirm the save survives a restart.
