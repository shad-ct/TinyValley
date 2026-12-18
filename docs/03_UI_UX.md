# 03 — UI / UX Design

## 1. Principles
1. **Thumb-first.** All frequent actions reachable by two thumbs in landscape.
2. **Never block the game with AI.** Chips act instantly; the LLM is flavor.
3. **Cozy feedback.** Every action has a small animation + sound + toast/number pop.
4. **Readable pixel UI.** Large touch targets, crisp scaling, high contrast text.
5. **Forgiving.** Misclicks are harmless; no destructive actions without confirm.

## 2. Screen inventory
| Screen | Purpose |
|--------|---------|
| Splash | Logo, init autoloads, start background model check |
| Main Menu | Continue / New Game / Settings / Credits |
| Gameplay (HUD) | The main experience |
| Chat Overlay | Talk to a villager |
| Inventory/Backpack panel | Items, seeds, selected seed |
| Goals panel | 4 goal tiers + progress |
| Shop panel | Buy seeds (seed stall) |
| Day Summary | End-of-day sales, gold, and harvest-ready counts by crop after overnight growth (hide the harvest line if none are ripe) |
| Pause/Settings | Audio, AI toggle, model download, language-free |
| AI Brain screen | Model status, download, delete, battery/thermal note |
| Credits | Attributions from `LICENSES.md` |
| Tutorial overlays | First-time hints |
| Zone transition | 300 ms fade, zone name card (1.5 s), music crossfade |

## 3. Gameplay HUD (landscape, ~20:9 safe)
```
┌───────────────────────────────────────────────────────────────┐
│ [☰]  Day 3  ☀  14:20           🪙 120        [🎒] [🎯]        │  top bar
│                                                               │
│                                                               │
│                      (game world)                             │
│                                                               │
│                                         [ INTERACT/TALK ]     │
│    (  JOYSTICK  )                       [   ACTION/USE   ]    │
│                       [🪓][💧][🌱][🌾]                         │  hotbar
└───────────────────────────────────────────────────────────────┘
```
### Dimensions (use `dp`-like scaled units; test on 1080x2400 and 720x1600)
| Element | Size | Position |
|---------|------|----------|
| Joystick base | 160 px | bottom-left, 48 px margin; dynamic: appears where thumb lands in the left third (optional setting: fixed) |
| Action button | 120 px circle | bottom-right |
| Interact button | 96 px circle | above/left of Action; pulses when something interactable is in range |
| Hotbar slot | 72 px square x4 | bottom-center, 8 px gap; selected slot has bright frame |
| Top bar icons | 64 px touch area | corners |
Minimum touch target **48 dp equivalent**; keep 12 px dead zone between buttons. Respect display cutouts and gesture bars via safe-area insets.

### Behaviors
- **Joystick:** 8-direction snapping with deadzone 15%; analog speed optional (walk only in v1).
- **Action button:** performs the selected tool on the faced tile (a faint tile highlight shows the target). Long-press = repeat while held for watering.
- **Interact button:** context label changes: `Talk`, `Sleep`, `Ship`, `Shop`, `Enter`. Hidden when nothing is near.
- **Hotbar tap:** select tool; tap selected Seed slot again to open seed picker.
- **Target tile highlight:** green = valid action, red = invalid (with brief shake).
- **Toasts:** small pill at top center, 1.5 s, e.g. "+3 Wheat", "Not enough gold".

## 4. Chat Overlay
```
┌───────────────────────────────────────────────────────────────┐
│ (game dimmed)                                    [ X close ]  │
│  ┌──────┐  Mira  ❤ 3   Mood 😊                               │
│  │ face │  "On it! Heading to the wheat now."                 │
│  └──────┘                                                     │
│  [Water crops] [Harvest] [Plant seeds] [Follow me] [Rest]     │  chips
│  ┌───────────────────────────────────────────┐ [Send]         │
│  │ Type to Mira...                           │                │
│  └───────────────────────────────────────────┘                │
└───────────────────────────────────────────────────────────────┘
        (stays above the Android soft keyboard)
```
### Flow
1. Player taps Interact near an NPC -> overlay slides up (200 ms), world time pauses, NPC faces player, greeting template appears instantly.
2. **Chip tap:** overlay shows the NPC's template reply immediately, closes after 0.8 s, NPC starts the task. Zero waiting.
3. **Free text:** Send -> NPC bubble shows animated "..." -> reply appears (LLM or fallback) -> action executes -> overlay auto-closes after 1.5 s unless the player keeps typing.
4. If the model is absent/loading: a subtle line "Mira is keeping it simple today" (no scary error) and keyword fallback is used. Chips always work.
5. Every NPC reply bubble has a small **flag icon -> "Report this reply"** (required by Play AI-content policy). Reported text is stored locally and can be shown in a log; a thank-you toast appears.

### Keyboard handling
Use Godot's virtual keyboard height (`DisplayServer.virtual_keyboard_get_height()`) to lift the input row; fall back to a fixed offset. Never cover the chips or the last reply line. Hide HUD buttons while chatting.

### Text rules
Replies max 90 chars, wrapped in a speech bubble. Player text max 60 chars. Profanity in the player's own text is not blocked, but NPC output is filtered.

## 5. NPC feedback
- **Emote bubbles** over head (happy, sweat, anger, heart, sleep, question) for 2 s.
- **Task indicator:** tiny icon above NPC while working (watering can, scythe, seed).
- **Thinking indicator:** animated "..." while LLM generating.
- **Idle gossip:** two nearby NPCs show alternating small text bubbles from templates (never more than one pair at a time, never near an open chat).

## 6. First-time user experience (FTUE, ~3 min)
1. Soft intro text (3 lines max) -> wake in house yard.
2. Guided steps with a pulsing highlight: *Select Hoe -> Till -> Select Seeds -> Plant -> Water.* Each step shows one short instruction at the top.
3. "Sleep to grow your crops" -> Interact with bed -> day summary.
4. Next morning: Mira appears -> "Tap Talk to ask me for help!" -> player taps chip "Water crops" -> watches her work. This is the **wow moment**; make it land in under 5 minutes of play.
5. Optional prompt (after wow moment): "Want villagers to chat naturally? Download AI brain." Never during the first 2 minutes.
Tutorial hints can be skipped and replayed from Settings.

## 7. Visual style
- **Pixel-perfect:** `nearest` filtering, integer zoom per zone (16x16 zones: zoom 4; the 32x32 zone: zoom 2, so tiles are 64 px on screen in every zone; tune per device in whole steps, never fractional). Values come from `data/zones.json`.
- **Palette:** derive from Sprout Lands pastels (soft greens, warm browns, cream UI panels). Define a `Theme` resource: panel (cream 9-slice), button (normal/pressed/disabled), text (dark brown on cream, 90%+ contrast).
- **Font:** a legible pixel font with a commercial-friendly license (verify, log in `LICENSES.md`); minimum 16 px at 1x for body, 24 px for headings.
- **Icons:** Honeyfield UI/icons; fill gaps with simple self-drawn icons.
- **Zone moods:** farm = bright pastel; village = warm; interiors = cozy dim; woods = darker, cooler `CanvasModulate`, soft vignette; market = busy and saturated. Use mood (tint, music) to hide small style differences between packs instead of fighting them.
- **Juice list:** tile till dust puff, water droplets, crop pop-in on plant, harvest bounce + floating "+N", coin sparkle on sell, soft day/night lerp, camera smoothing, tiny screen-edge vignette at night.

## 8. Audio
- Music: 1 calm farm loop + 1 evening loop (CC0/licensed; log it).
- SFX: till, plant, water, harvest, coin, UI tap, emote pop, door/portal.
- Mute toggles for Music/SFX; respect system silent mode; duck music briefly when chat opens.

## 9. Settings
Music/SFX sliders, "Joystick: Dynamic/Fixed", "Left-handed layout" (mirrors controls), "AI villagers: On/Off", "AI brain" (status/download/delete), "Battery saver for AI", "Reset tutorial", "Delete save" (double confirm), About (version, credits, privacy policy link).

## 10. Accessibility & inclusivity
- Left-handed mirror layout.
- Don't rely on color alone for valid/invalid tile (add icon/shape).
- Adjustable text size (Normal/Large) for chat and toasts.
- Haptic taps on buttons (toggleable); no flashing effects.
- Short sentences, plain English; localization-ready string table (all UI text in one file) even if shipping English only.

## 11. Error and edge-case UX
| Situation | UX |
|-----------|----|
| No model / still downloading | Chips + keywords work; progress shown in AI Brain screen; no blocking popups |
| Download fails / no storage | Friendly toast + retry button; AI stays off |
| LLM timeout | Keyword/template result used silently |
| Low RAM device | AI Brain screen says "This device runs in simple-villager mode" |
| App killed mid-day | Reopen restores last autosave (autosave on pause and on sleep) |
| Corrupt save | Try backup, else warn and offer New Game |
| Interrupted chat (phone call) | Overlay persists; reply discarded safely |

## 12. Wireframe checklist for the agent
Build each screen as a standalone scene with its own `.gd`, driven by `EventBus` and `WorldState` signals (no direct world references). Use Control anchors + `Container` nodes so layouts adapt to aspect ratios from 16:9 to 20:9.
