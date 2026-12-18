# Native NPC dialogue: optional Android build

For local play, install `builds/TinyValley-release-local.apk` over the existing test install without uninstalling. Use `builds/TinyValley-debug.apk` for debugging. Both use the same app ID and test certificate as RC1. Keep existing storage. Open **Menu → Settings → AI Brain → Download model (397 MB)** while online. Once the model verifies and loads, turn on AI villagers and use **Talk → Chat**. Completed downloads load on opening a chat when AI is enabled; while the model is cold the first line may use the fallback. Settings shows the active backend. Inference runs on your device, with no Ollama, external inference service, or API key.

The separate deterministic action system still handles NPC task chips and recognized typed commands. Generated chat cannot schedule tasks or mutate game state. Replies pass safety and spoiler filters. No-model, disabled or failed inference does not block the game.

## Build and checks

- Native integration: `92b81d6`. Archived RC1 AI APK SHA-256: `250e8c57a8b78fd8ff99019c6208b93a910cf619c633ecf8679c926f86b90159`.
- CPU runtime: mgrigajtis/godot_llama `34ddfe0eb5f23a2ecb7a3619890e9ee439e0b72e`, with pinned llama.cpp and godot-cpp dependencies and atomic cancellation. Rebuild with `bash tools/build_native_ai.sh android` (or `linux`), using SCons 4.10.1 and the tool versions in the script. In the local Android export preset, exclude `tests/native_ai_smoke*` alongside the other tests. The local preset is not tracked.
- Godot 4.8 no-model headless regression: **700 passed, 0 failed** with the addon present.
- Checksum verified Qwen3 0.6B Q4_K_M generated actual replies for Mira, Tobi and Wren on desktop Godot. Synthetic responses took around 1.5–1.7 seconds on the dev laptop, not phone timings. Fallback worked after unload.
- Verified signed and aligned Android package includes the ARM64 runtime and no GGUF weights; the native ELF load segments align to 16 KB.
- Not verified on physical Android: update over a prior save, in-app model download, first reply after reopening, reply in airplane mode, fallback with AI off. Note the Settings backend and any exact error during phone testing. The old non-AI RC1 is preserved in the archive; the current builds also run with AI disabled.

## Current local Android packages (2026-12-18)

Both ARM64 APKs include the native AI runtime but download the model separately. Android package ID `org.tinyvalley.game`, version `1.0.0` (code 1).

| APK in `builds/` | Variant | SHA-256 |
| --- | --- | --- |
| `TinyValley-debug.apk` | Debug engine, debuggable | `bee23ead8b59c65cdf77a1124bcb3b8b1f56f81ea7a6893fc1879bb6923a0885` |
| `TinyValley-release-local.apk` | Release engine, non-debuggable | `5d6219884a687ef1ce6fba46285cf8293280ee42790393b42b1dd13017d3f65e` |

Local release is signed with the existing test certificate so it can be tried over RC1; no production signing was configured. Both passed APK signature and 16 KB alignment checks, native library and manifest checks, and the packaging snapshot passed all 700 headless Godot checks. No phone installation was performed. Seven superseded APKs and their available signature sidecars are in `builds/archive/`; existing screenshots were left in place.
