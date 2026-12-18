# Ancient Forest stage flow — draft

Status: planning, 23 November 2026. Gameplay and the HUD described here are not implemented. This design is not implementation approval.

Runtime update, 25 November 2026. The [Ancient Forest difficulty implementation](../plans/2026-11-25-ancient-forest-difficulty.md) records the active solo flow, including the 10/15/20-wave schedules, sequential difficulty unlocks, live enemy caps, and the finale’s spawn gate. The fixed 15-wave sequence below is historical.

## Scope

The solo playthrough starts at `scenes/Main.tscn` and passes through map selection, character selection, loading and the Stage 1 world, now at `scenes/stages/Stage1/Stage1QA.tscn`, to a clear or failure result. The Map action returns to the solo map. `scenes/Stage1QAbackup.tscn` retains the map-only scene and its free camera. Preserve its separately copied map script; its assets and helper scripts are still shared. Connect and validate all eight selectable classes when their gameplay is ready. Multiplayer is separate future work. Do not expose QA text, debug hotkeys, test monsters or dummy boss controls in the player-facing stage.

Required production handoff: selection passes the locked class ID to a stage/session controller. A small registry of class IDs to resource paths lets the controller load and instantiate only that class's gameplay scene, plus its required HUD and assets. The stage does not carry eight live player nodes; a future multiplayer session instantiates one for each assigned player. Use a gameplay-ready actor extracted from existing class behavior, rather than placing its entire QA fixture into the stage. Preview resources, shared dependencies and resource caching can still affect memory; validate the actual exported build on target hardware. Selection emits assignments and the solo handoff loads the locked class.

Source requirement: the implementation **will directly reuse or extract** the actual GameTerrainQA character, HUD, perception, camera, effects and configuration code. Trace the real source and its dependencies before changing it, preserve established values and behavior, and record each source-to-destination mapping and justified Stage1 adaptation. Do not invent a replacement because a source is difficult to separate. If a needed behavior does not exist or is unfinished, identify it as a gap rather than describe it as pulled from the source.

## Sequence and timing

1. Display a cinematic `Ancient Forest` title over the stage while the existing encounter panel shows a 10-second countdown to wave 1. Recommendation: restrained fade in, short hold and fade out using existing typography and UI styling; preserve readability and avoid blocking play. Exact visual styling requires live review.
2. At countdown expiry, start wave 1 and attempt its first regular spawn immediately. Waves 1–14 are ordinary waves. When all scheduled, appearing and living required monsters are defeated, mark the wave complete.
3. Use a five-second preparation break after each ordinary wave, including wave 14. The foundation specifies a small health recovery between waves; the amount remains undecided and must not be silently finalized. Start each ordinary-wave bar full at that wave’s scheduled enemy total. Drain it with each defeat and show the empty bar with the countdown during the break. Keep the wave number separate in the header.
4. At the end of the wave 14 break, begin wave 15 with Leshen’s entrance cinematic on the central summit and start regular spawning at the same time. Wave 15 clears after Leshen and every scheduled regular monster have been defeated and the death cinematic has finished. Pending and appearing monsters still count.
5. On failure stop spawning and all transitions and show the existing failure results. On final clear show the existing clear results and persist the Ancient Forest solo clear according to the foundation. Wire Retry and Menu to real navigation; Next is available only when an eligible next stage exists.

The initial countdown, break timers and wave spawn schedule use actual game time and stop on pause. Reset and scene exit cancel stale callbacks. No catch-up spawns after waiting or pause.

## Spawn rules and monster reuse

Use the 11 accepted points and rules in [Ancient Forest spawn design](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/ANCIENT-FOREST-SPAWN-DESIGN.md>): randomly choose among points that are valid for the actual monster, outside the three-tile radius of every living player, and different from the last successful spawn. Wait when no different valid point is available. At most one successful appearance begins per second; there is no additional living-monster cap. Verify surface, clearance and routes on this map for each monster rather than assuming all candidates work.

Reuse the actual two-second appearance and leaf code from `scripts/game_terrain_monsters.gd`, adapting its single-selection and small-map route assumptions. Independent monsters may overlap their appearances. Use a provisional 14-wave roster plus regular enemies in wave 15, explicitly marked test data; the user wants a brutal stage, but enemy combinations, counts and progression are not yet approved. Do not invent final difficulty values or claim unimplemented monster AI is complete.

Leshen is dormant on the summit using the first actual Awaken frame, darkened and frozen, with normal perception and no collision, AI or targetability. Reuse `scripts/leshen_controlled.gd`'s existing entrance without firing its audio/effects during dormancy; activate combat only after Settle. Preserve artwork and identify existing V2 scale/transition review concerns.

## HUD

Reuse the existing wave and boss artwork and bezel in `scripts/ui/warrior_encounter_qa.gd`, but separate the presentation from its dummy boss, input shortcuts, hard-coded selected monster and mock counters. Bind it to authoritative stage state: countdown, actual wave, required regular-enemy count and the current wave’s scheduled total. The enemy count includes scheduled pending enemies as well as appearing and living enemies, so waiting for a valid point cannot produce a false zero.

During wave 15, keep Leshen's health bar and show the regular-enemy remaining number on the boss panel without a separate regular-enemy progress bar. The dormant Leshen keeps the ordinary-wave panel until wave 15. Hide the gameplay HUD during both boss cinematics. After the death shot, keep the boss panel at zero HP with the remaining regular-enemy count until stage clear. Preserve the conditional boss-stun display only when backed by actual supported behavior.

## Leshen presentation and audio

Play the campfire ambience and menu music through map selection, untimed solo character selection and stage preparation. Start reveals the loading screen, which reports threaded map and selected-class resource requests, character setup and encounter route preparation. The arena opens when those jobs finish. At stage entry, stop both menu loops and start looping `Forest 2.wav`. Retry resumes the menu loops at character selection.

At wave 15, pan to the summit and letterbox the view. Temporarily bypass player perception and suspend player and ordinary-monster combat. After the bars are in place, fade in `4 Battle Track LOOP TomMusic.wav` during the existing entrance. The regular spawn schedule starts with the cinematic and combat resumes with the restored player camera, HUD and perception after Settle.

On Leshen’s lethal hit, fade out battle music and pan to his current position for his existing death sequence. Apply letterboxing, hide the HUD and bypass player perception again. Pause ordinary combat and spawning while letting the boss’s death animation, effects and audio finish. Restore play and forest ambience with the boss panel still visible if regular enemies remain. The detailed Phase 3 encounter plan owns the implementation and verification steps.

## Verification

- Run real map and spawn geometry tests, then check all candidate surfaces and navigation with each chosen enemy size. Verify the exact selected terrain and its backdrop.
- Verify the 10-second countdown, immediate first spawn on expiry, five-second breaks, enemy-bar depletion and refill, 14-to-15 transition, pause, retry and cleanup. Cosmetic animation never delays or completes a wave.
- Verify blocked-point waiting, no consecutive point reuse, one-second successful intervals, multiple overlapping appearance effects, accurate pending/appearing/alive counts and no premature clear.
- Verify dormant Leshen perception and placement, one entrance with no early effects or combat, boss-panel values, ordinary enemies in the final wave and the required clear condition in either defeat order.
- Inspect the stage title and encounter panels at desktop and phone-sized landscape viewports. Test actual device performance and input separately when hardware is available; report unverified visual, AI, class, menu and multiplayer behavior honestly.
