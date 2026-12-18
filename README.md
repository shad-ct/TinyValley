# TinyValley (Godot 4.3+, tested target 4.8)

Cozy offline farming sim for Android. Three villagers you can talk to and give real farm jobs.
Fully playable with no AI model (Backend C: chips + keywords + templates). The on-device LLM (Backend A)
switches on automatically when the godot_llama extension is in `addons/` and the model is downloaded.

## Run it
1. Open Godot 4.3+ -> Import -> pick `project.godot`. Wait for the first import to finish.
   If the Output panel shows "class not found" errors on the very first open, use Project -> Reload Current Project once.
2. Press F5. Desktop controls: WASD/arrows move, Space = use tool, E = interact/talk, 1-4 = tools.
   Mouse clicks act as touches, so you can test the touch HUD with the mouse.

## Checks (send me the report)
From the project folder (Windows: Git Bash):

    bash tools/run_checks.sh                      # import + headless self-test
    bash tools/run_checks.sh "/path/to/Godot"     # if it can't find Godot (Windows: the *_console.exe)
    bash tools/run_checks.sh --device             # also install on the phone over adb and grab its log

It writes `tinyvalley_report.log` in the project folder. The self-test checks every script compiles,
class names don't clash with Godot's own, every referenced file exists, HUD/menu/panel layout at 5 screen
sizes (both hands), farming, shipping, shop, save/load/corrupt-save, the validator, villager tasks, chat and portals.
Your desktop save and settings are put back afterwards.

## Put it on your phone
1. Editor -> Editor Settings -> Export -> Android: set Java SDK + Android SDK paths, debug keystore.
2. Project -> Install Android Build Template only if you switch `gradle_build/use_gradle_build` on (needed for AAB / native libs).
3. Project -> Export -> Android (preset already set: arm64-v8a only, app id `org.tinyvalley.game`, INTERNET + VIBRATE).
   Make sure "Filters to export non-resource files" contains `*.json` (it does in the preset).
4. Plug the phone in with USB debugging on and press the Android "Remote Deploy" button, or export the APK and `adb install -r builds/TinyValley.apk`.

## What is in the box
- Home Farm + Village Plaza (one world, two zones, portals on the path).
- Till -> plant -> water -> grow (only if watered, never dies) -> harvest -> ship at the bin -> paid at sleep.
- Day/night tint, 8-minute days, 30% rain that waters everything, sleep in the farmhouse, day summary.
- Seed stall in the plaza (wheat 10g, carrot 15g, pumpkin 40g), backpack, goals, Thanks-for-playing screen.
- Mira (farmhand, fast), Tobi (trader, +10% bin bonus at friendship 5), Old Wren (elder, refuses farm work in riddles).
  Schedules: farm/stall/bench by day, plaza gossip 18:00-21:00, home to sleep.
- Chat overlay: chips act instantly; free text goes keyword fast-path -> (optional) LLM -> validator -> Body.
  Report button saves the reply to `user://reported_replies.json`.
- Atomic save (tmp -> rename, .bak backup, version + migration), autosave on sleep, pause, background, quit.
- Settings: music/SFX, fixed/dynamic joystick, left-handed mirror, haptics, large text, AI toggles, AI Brain download/delete.
- Hidden debug screen: Settings -> triple-tap the version line. Log ring buffer, "All villagers: X" buttons,
  validator test on `tests/ai_eval.json`, AI eval harness, +gold, grow crops, skip to evening.

## Turning on the real AI (Backend A)
1. Build godot_llama for arm64-v8a as described in `docs/phase1_results.md` and copy its addon folder (with the
   `.gdextension` file and `.so`) into `addons/`. Switch the export preset to Gradle build.
2. In game: Settings -> AI brain -> Download (397 MB, SHA-256 checked, resumable, stored in `user://models/`).
3. The adapter in `scripts/brain/llama_adapter.gd` uses the class/method names from phase1_results.
   The params dictionaries are UNVERIFIED; if loading fails, the log says why and the game stays on Backend C.
4. Desktop dev: run Ollama with `qwen3:0.6b`, tick "Dev: use local Ollama" in Settings (editor runs only).

## Where to tune
All numbers, prices, personas, schedules and dialogue are in `data/*.json`. Art paths are in `scripts/core/art.gd`
and the world scripts.
