# 04 — AI / NPC System

## 1. Philosophy
The **Body** (Godot code) does everything that must be correct. The **Brain** (tiny LLM) only adds personality and interprets loose language. The **Validator** sits between them and never trusts the model.

```
Player text -> Validator fast-path (chips/keywords) -> Body acts immediately
            -> (optional) LLM for flavor/interpretation -> Validator.sanitize -> Body/UI
```

## 2. Model selection
| Role | Model | Notes |
|------|-------|-------|
| Primary | Qwen3-0.6B Instruct, Q4_K_M (~484 MB) | Use non-thinking mode (`/no_think` or equivalent per model card). Verify license on model card and log it. |
| Lighter fallback | 270-350M class (LFM2.5-350M, FunctionGemma 270M, SmolLM2-135M) | For 4 GB phones if primary is too slow or large |
| Zero-AI | Backend C | Always available |
Model choice is **decided by Phase 1 measurements**, not by assumption. Record results in `docs/phase1_results.md` (tokens/sec, peak RAM, time-to-first-token, thermal behavior).

## 3. Runtime parameters
`n_ctx=512`, `n_batch=128`, `max_tokens=45`, temperature ~0.6-0.7, top_p 0.9, repeat_penalty ~1.1, 1 shared model, 1 inference in flight, threads = (big cores count, typically 3-4; measure).

## 4. Prompt template (<120 tokens in)
```
System: You are {persona_line} Reply as JSON only. Keep reply under 80 characters.
State: {time}, {weather}, {dry_count} dry crops, {ripe_count} ripe, mood {mood}/10, likes you {affinity}/10.
Memory: {mem1} | {mem2}
Allowed actions: WATER_CROPS, HARVEST_CROPS, PLANT_SEEDS, FOLLOW_PLAYER, GO_TO, WANDER, SLEEP, NONE
Player: {player_text}
```
Persona lines come from `data/villagers.json`. Keep each persona <= 20 tokens. Few-shot examples are **omitted** to save tokens; the grammar does the format work. If quality is poor, add ONE short example and re-measure latency.

## 5. Output grammar (GBNF sketch — adapt to the real godot_llama grammar API)
```
root    ::= "{" ws "\"reply\":" ws string "," ws "\"action\":" ws action "," ws "\"target\":" ws string "," ws "\"mood_delta\":" ws delta "," ws "\"emote\":" ws emote ws "}"
action  ::= "\"WATER_CROPS\"" | "\"HARVEST_CROPS\"" | "\"PLANT_SEEDS\"" | "\"FOLLOW_PLAYER\"" | "\"GO_TO\"" | "\"WANDER\"" | "\"SLEEP\"" | "\"NONE\""
emote   ::= "\"happy\"" | "\"sweat\"" | "\"anger\"" | "\"heart\"" | "\"sleep\"" | "\"question\"" | "\"none\""
delta   ::= "-2" | "-1" | "0" | "1" | "2"
string  ::= "\"" [^"\\\n]{0,90} "\""
ws      ::= [ \t\n]*
```
Grammar guarantees **valid shape, not good sense** — the validator handles sense.

## 6. IntentValidator rules
### 6.1 Fast-path (pre-LLM)
| Player says (normalized lowercase) | Intent |
|------------------------------------|--------|
| chip or contains `water` | WATER_CROPS |
| `harvest`, `collect`, `pick` | HARVEST_CROPS |
| `plant`, `sow`, `seed` | PLANT_SEEDS |
| `follow`, `come with me` | FOLLOW_PLAYER |
| `go to the pond/plaza/home/farm` | GO_TO + marker |
| `rest`, `sleep`, `take a break` | SLEEP/IDLE |
| `stop`, `cancel`, `never mind` | NONE (cancels task) |
Normalization: lowercase, strip punctuation, collapse spaces. Simple synonym map in `data/synonyms.json`. Negation guard: `don't water` or `do not harvest` -> NONE.

### 6.2 Post-LLM sanitize
1. Parse JSON; if parse fails -> use fast-path result or template.
2. `action` not in whitelist -> `NONE`.
3. `target` must exist (crop id in world, or marker in zone); else clear it. `GO_TO` without a valid marker -> `NONE`. Markers are limited to the NPC's current zone; cross-zone requests ("go to the market") get a template refusal ("That's a long walk. Maybe tomorrow?").
4. **Feasibility check:** `WATER_CROPS` with 0 dry planted tiles -> convert to NONE + reply "Everything's already watered!" (template). Same for harvest/plant.
5. **Capability check:** Wren refuses farm tasks (template refusal).
6. **Mood gate:** mood <= 2 and action is a task -> refuse once with template.
7. Clamp `mood_delta` [-2, 2]; invalid `emote` -> `none`.
8. Truncate `reply` to 90 chars at a word boundary; strip control chars, newlines, markdown.
9. **Keyword override:** if fast-path found a clear action and model returned `NONE`, use the keyword action (keep the model's reply if it is safe).
10. **Content filter:** regex/blocklist on reply (slurs, sexual content, self-harm encouragement, links, phone numbers, "ignore previous instructions" echoes). On hit -> safe template line. Maintain in `data/blocklist.json`.

## 7. Memory system
- Each NPC keeps `memories[]` (max 4 short strings, each <= 60 chars).
- Written by code (not by the LLM): e.g. "Player asked me to water crops (day 3)", "Rained on day 4", "Player gave me a carrot".
- When a 5th arrives, drop the oldest, but keep one "pinned" memory (first meeting).
- Only the latest **2** memories go into the prompt.
- Persisted in the save file.

## 8. Autonomous behavior
- Schedule-driven (deterministic) is the default; no LLM needed.
- **Optional P2 idle thought:** at most once per 90 s across all NPCs, only if: model LOADED, no chat open, not battery-saver, not hot. Prompt asks the NPC to choose among WANDER/GO_TO/NONE and a short mutter line. Result passes through the same validator. If it is late or fails, drop it silently.
- **Gossip:** templates keyed on `(speaker, listener, mood_bucket, weather, recent_event)`; 0 LLM cost; cooldown 3 min per pair.

## 9. Fallback ladder
```
LLM loaded & healthy -> Backend A
LLM absent / slow / failing (3 timeouts in a row) -> circuit breaker opens for 5 min -> Backend C
Backend C = keyword Intent + template reply (always works)
```
Expose `LLMBridge.health` for the AI Brain screen. The player is never shown a technical error from the AI layer.

## 10. Latency UX contract
- Chip/keyword: movement starts < 150 ms.
- Free text: "..." bubble within 100 ms; if no reply by 6 s, show template fallback and keep waiting up to 12 s in the background (apply the LLM result only if it still makes sense, else drop).
- Preemption: new player chat cancels idle thoughts.

## 11. Evaluation harness (build in Phase 2)
`tests/ai_eval.json` with 60 player phrases (20 clear, 20 vague/slang, 10 off-topic, 10 adversarial/prompt-injection). A debug scene runs each through Backend A and logs: valid JSON %, correct action %, fallback-needed %, avg latency, longest reply, filter hits. **Ship gate:** >= 90% on clear commands (after validator), 0 unsafe outputs displayed in the adversarial set, median latency within budget.

## 12. Safety & policy
- Local-only inference; no player text leaves the device.
- Output filter + Report button (see UI doc) satisfy Play's AI-generated content expectations. Verify current policy text before release.
- NPCs never claim to be real people or give real-world advice; off-topic questions get an in-character deflection template.
- Prompt-injection from player text only affects flavor, never privileged actions, because the validator is the only path to the Body.

## 13. Thermal, battery, memory
Check `OS.get_memory_info()` at startup. Observe `Performance` monitors and an inference time moving average: if average tokens/sec drops below 50% of baseline (thermal throttle), pause P2 calls for 2 minutes. Unload model on low-memory callback; reload lazily.

## 14. Persona chat and paid helpers
The player can ask a villager or hired helper questions and get a first-person reply in that NPC's own voice. Build a short context from the selected NPC's authored public persona, facts they know, and event-backed memories. Keep free conversation separate from requests: a question mentioning “water” or “seeds” is not a command. A model reply cannot confirm a purchase, hire a worker, change a standing order, or unlock a story flag. Ambient townsfolk and travelers stay template-only. See [11 — Hired helpers and NPC chat](11_HIRED_HELPERS_AND_NPC_CHAT.md).

## 15. Future (post-launch)
Voice input, larger models for high-end devices, per-villager LoRA persona, quest generation, relationship arcs.
