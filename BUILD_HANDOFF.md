# TinyValley build handoff

Updated 2026-12-18. Project: `~/Downloads/TinyValley`. Godot 4.8, GDScript, GL Compatibility, Android arm64. Track every implementation checkpoint here and in local Git. No remote or push. One coding tool should edit the repo at a time.

## Done and verified

- `08bda54`: local Git baseline on `main`. Existing game has Home Farm and a simple Village Plaza, the farming and shipping loop, three villagers, offline template chat and delegated jobs, saves, and Android export settings. This is not the five-zone game yet.
- `d78f0ef`: fixed the villager chat overflowing the viewport. The conversation scrolls and the input stays visible; regression checks were added. The staged implementation passed 246 headless checks; the unchanged baseline had 242 passed and one chat-layout failure. These are not Android keyboard or real-phone results.
- The three story files in `docs/story/` were reviewed and are untracked as of this handoff. They are intentional user files, not disposable changes. Preserve them verbatim unless Adel requests an edit. No story runtime, full story data, or new zone implementation was verified.
- The existing `builds/TinyValley.apk` predates the latest changes and lacks the llama extension. No fresh APK or manual playtest was completed.
- Godot 4.8, Java 17, and Android NDK r28c were found during earlier checks. The Work/Codex usage limit stopped the GPT-6 build. The temporary local Ollama attempt was stopped at Adel's request; nothing from that attempt was applied.

## Read before changing code

- Read `docs/00_README_INDEX.md` through `docs/07_ASSET_PLAN.md` as relevant and all three files below before authoring story. The latest explicit request is to build the whole game without waiting for manual playtests. Scripted checks are allowed; an untested device is not a passed release gate.
- `docs/story/08_STORY_BIBLE(1).md`: character voice, lore, and cozy rules.
- `docs/story/09_MAIN_STORY_SCRIPT(1).md`: authoritative main scenes and story progression; its later continuity corrections take priority over older examples.
- `docs/story/10_QUESTS_SECRETS_EVENTS(1).md`: quests, secrets, events, markers, and rewards.

## What remains, in build order

1. **Foundation.** Preserve the player sprite at `assets/chars/player.png` and the existing farm loop. Plan zone IDs, portal and marker contracts, persistent story state and save migration. Add a deterministic scene/quest runner with save-safe, idempotent rewards and equivalent Skip behavior. AI and flavor chat must never set story flags.
2. **Early playable slice.** Expand Home Farm, Pebblebrook Square/Meadow, and the interiors. Add the prologue, early scenes, Journal, letters, heart-event framework, and a real end-to-end early quest. The first three zones are the closed-test slice, not an alternate ending.
3. **Full story and world.** Add the Hushwood and Highgate Market; finish all authored main scenes, Heart events, 8 letters, 20 side quests, 12 nooks, daily events, Lantern Night, and epilogue. MQ01 cart repair plus one sleep opens Highgate **before** Letter 5 can unlock Tobi's Ledger Shard. No date window permanently expires; postpone events when needed. Keep the authored ending, with the Shards and Crop Show required.
4. **Art and licensing, before each import.** Raw ZIPs currently sit in `assets/`. Inspect and extract safely outside the Godot project, without overwriting originals. Add verified license and usage rows before copying only needed sheets; keep 16x16 and 32x32 zones separate. A bundled Cozy Town Free license was found to be noncommercial; trace the existing sprites and treat affected art as a shipping blocker, not permission to replace the protected player sprite. Unknown-origin and duplicate packs stay out. Do not stage ZIPs, builds, caches, credentials, or signing material.
5. **Optional AI and Android handback.** Keep deterministic Backend C fully playable on a fresh offline save. Upstream godot_llama compiled for Android, but TinyValley's APK has not loaded it. The adapter still needs the upstream thread keys and signal-based streaming reconciled. The pinned project model is an approximately 397 MB Q4 artifact; the linked official Qwen Q8 file is approximately 639 MB and not interchangeable. Record unverified device and 16 KB checks instead of filling in guessed results. Run headless Godot checks in a scratch copy with isolated XDG directories if useful, then try a local debug APK export if configured. No phone install, manual playtest, paid dependencies, or publication.

## Switching tools

Open the existing folder in OpenCode or Antigravity and choose a model available in that tool. Do not use Ollama for this project. If you choose a hosted provider, it processes the project context you send it; keep credentials and unrelated files out. Paste:

> Read BUILD_HANDOFF.md and the relevant canon documents on disk. Run git status and git log before editing. Continue at the first unfinished item, preserve my untracked files, and build in small local commits. Update BUILD_HANDOFF.md after each checkpoint with changes, commit ID, scripted checks and results, blockers, and the next task. Do not push, manually playtest, or present unverified work as done.

### Checkpoint format

- Date, tool/model, commit:
- Completed:
- Checks actually run:
- Unverified or blocked:
- Next:
