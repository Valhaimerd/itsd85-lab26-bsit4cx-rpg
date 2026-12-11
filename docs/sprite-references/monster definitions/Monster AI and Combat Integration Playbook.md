# Monster AI and Combat Integration Playbook

**Purpose:** Handoff for implementing an existing monster's AI and combat in Godot. This records shared concepts from the Wolf prototype and flags unfinished work; it does not declare all monsters' AI complete or approve new artwork.

## When a monster is requested

1. Read this playbook, `Monster Godot Integration Guide.md`, and the relevant stage integration guide, visual design, attack design, effects plan, animation/export records and registry. For forest monsters these are under `Stage 1-2 Monsters/`, including `Forest Monsters Godot Integration.md`, `Forest Monster Attack Design.md` and `Forest Monster Attack Effects Plan.md`. Use actual reviewed asset paths and records rather than assuming a filename or catalog entry is an export.
2. Inspect the running Godot project's instructions and current scene/scripts. The current project is `C:/Dev/ITSD85-Game/itsd-85-game`; `res://` paths refer to that project, not this resources workspace. Relevant QA code includes `scripts/forest_monster_catalog.gd`, `scripts/monster_ai_arena.gd`, `scripts/monster_wolf_ai.gd`, `scripts/monster_idle_audio.gd` and `docs/forest-monsters-qa-sounds.json`.
3. Summarize existing versus planned behavior. Preserve the named monster's own documented attack, animation, status, sounds, size, movement and origin. Prototype values in older design documents are not automatically final. Wolf's latest user-approved choices override its old attack matrix; do not copy its timings, hitbox, damage, sensing shape or lunge blindly to another monster. Identify missing decisions and propose defaults before inventing unique gameplay.
4. Work through the relevant checklist below, test the actual game and report what is implemented, verified, provisional and still missing. Avoid treating an attack preview, a graph result or a successful import as working autonomous combat.

## Core concepts from Wolf

### Arena and asset fidelity

- `MonsterAIArena.tscn` supports two collision-only layouts. Use `M` to switch layouts and `1–9` or `0` to select a regular monster. The arena creates all ten monsters through the same catalog as Ancient Forest. Use Game Terrain QA to check class attacks against regular monsters and Leshen. Earlier prototype notes below record their original test setup.
- Use the approved per-monster height, per-animation scale/grounding adjustments, correct sprite frame counts and timing from the actual lineup and export records. Preserve approved pixels and do not regenerate artwork without the required separate authorization. Confirm facing, jump/landing, attack movement, color, foot contact, death and transition playback at game scale.
- Fire Mage's arena-only body is a 40-by-84 scene-unit standing rectangle, anchored at her feet. It collides with solid terrain and passes through monster bodies. Movement collision, receiving hitbox and outgoing attack hitbox are separate concerns, even when a QA prototype reuses a body rectangle. The scene displays 64 native pixels at 128 scene units; do not confuse these units or assume other scenes use 2x.

### Detection, targeting and memory

- Wolf prototype: six-native-tile forward circular detection plus two-tile all-around awareness; solid terrain blocks sight, one-way platforms do not. This is Wolf's design, not an approved universal detection value or shape.
- Eligible living players can be pursued; downed and ghost players are ignored. Target selection and actual attacker attribution are only partially implemented/tested with local QA actors. Production multiplayer authority, sync, disconnect and full multi-source attribution are not complete.
- When sight is lost, investigate the last visible position rather than tracking the hidden player's live position. A successful valid hit may alert Wolf to the attacker's position at that hit; ongoing burn ticks should not reveal the attacker's later position. Reacquisition uses normal detection. Search should be bounded and return to roaming when no reachable target is found.
- Wolf's stalking/roam concept uses short travel and look/pause cycles. A weak coarse bias toward a player is allowed only beyond a six-tile radius; inside that distance it is neutral unless a valid detection or alert applies. This is a Wolf-specific rule, not permission to give every monster hidden knowledge of players.

### Movement and navigation

- Normal physical movement belongs to game physics, not sprite frames. Wolf has a 70-native-pixel jump height and a 115.5-scene-unit/s QA normal speed at 2x. Its attack lunge is a separately designed motion. Each other monster needs its own body dimensions, speed, jump/flight and abilities; do not use Wolf values as universal defaults.
- Wolf has limited physics-query support for nearby one-way platforms and pit drops/jumps, a manually authored Map 1 graph, and a hard-coded center-structure fire-wall detour. Map 2 has no generated graph. Wolf and Boar use a one-second jump retry. Route choice, clearance and unreachable terrain can still delay or prevent a jump. These are not a reusable, complete pathfinder and should not be copied as a final per-map solution.
- Intended direction: generate/calculate safe walk, slope, jump, drop and fall routes from supported map collision geometry and each movement profile, with collision-aware execution and bounded failure recovery. An AStar path alone does not prove physical reachability. See Godot project `docs/monster-reusable-navigation.md` and the current Wolf navigation plan. Dynamic obstacles, multiple walls, alternate paths, other shapes, other monsters and mobile performance still require implementation and real testing.
- Wolf's approved contact-first behavior means reaching an obstruction before jumping or rerouting. In the current arena, Fire Mage's wall is solid to Wolf and Boar and damages them on contact, while Fire Mage passes through it. A monster may jump over it only when its body physically clears the obstacle; normal movement and jump limits still apply. Do not tunnel through solid terrain, boost movement to force a path or presume all monsters share Wolf's response to hazards.

### Combat, warning and hit confirmation

- The user selected edge contact for attack triggers: an eligible player’s collision box touching or overlapping the trigger is sufficient. Use this pattern for future monsters unless a species has an explicitly different rule. Detection, line-of-sight, attack hitboxes and one-hit rules remain separate. Wolf, Boar and Treant use this in the current arena.

- Keep attack eligibility, telegraph, active attack hitbox and recovery as distinct states. Wolf enters its attack warning when the eligible player's collision rectangle touches or overlaps its directional attack-trigger rectangle; this initiates a 0.3-second stationary idle warning with a subtle white pulse. Wolf commits to its facing, then plays its existing bite; moving away can cause a miss. Earliest bite contact follows the animation's approximately 0.2-second wind-up. The 3-second cooldown starts after the attack animation ends.
- Wolf's outgoing active hitbox is a small rectangle at its mouth, mirrored with facing, and must overlap the player's collision rectangle during the active bite and have clear solid-terrain line of sight. The latest rectangle is the user-accepted Wolf placement; do not substitute center-distance checks or use the entire body sprite. Its attack-start rectangle and mouth hitbox are different. Damage at most once per attack instance, with the existing contact-attached bite effect and impact sound only on a valid hit. The precise mouth-box position remains approximate to sprite frames and should be checked visually in motion.
- For other monsters, derive hitbox position, shape, active frames, trajectory, attached effect and sound cues from their own design and approved frames: e.g. Wolf bite at mouth, ranged projectiles at release origin and on-impact, Moss vine at the extended fingertip with its established world-position lifecycle. Do not enforce Wolf's warning duration, cooldown, damage, rectangle or sensing on every monster without an applicable design/user decision. Check warning legibility and differentiation from other status effects; restore any overridden material when interrupted.
- Area visuals should match their actual gameplay area when applicable, without stretching approved artwork disproportionately. Terrain blocks attacks according to the specific skill design. Projectiles, damage-over-time, status and interruption rules need separate lifecycles and hit attribution; validate any exceptions against the current monster documents.

### Boar arena QA

- Boar uses Wolf's current perception and memory rules for this QA prototype, with its own 80-by-56-scene-unit body and a separate swept tusk hitbox. The generated navigation graph remains disconnected; movement is not a generalized reusable solution.
- Its charge warning is 0.3 seconds. The animation lasts 1.5 seconds at 0.8× speed, with 320 scene units of level-ground travel during the 0.5-second active phase. Boar continues off ledges under gravity and stops at solid terrain. Each eligible target is hit at most once for 16 temporary QA damage, with impact audio on contact and a three-second cooldown after the animation.
- A single world-space dust puff plays at attack start, not a trail. Its latest offset compensates for transparent space below the sprite; placement and playback still need visual review.
- Headless checks cover Boar's level charge distance, ledge continuation, solid-wall stop, hit, miss, pit pursuit and a block jump starting near one second. Wolf's block, pit and fire-wall contact checks also passed after the retry change. Do not infer that every path clears within two seconds or that live visual and audio validation is complete.

### Death and states

- Local Wolf and Boar QA stop movement and attacks at zero health, clear the warning, play their existing death animations and remain as corpses. Death during warning and direct lethal damage passed headless checks. Airborne/deferred death, damage-over-time death, reset, animation/audio quality and production multiplayer behavior still need further verification.
- Apply the user's approved per-monster death and target-state rules. A transition must not leave a warning tint, attack hitbox, looping sound, collision exception, stale target or active attached effect. Do not invent knockback, status or respawn mechanics.

### Audio

- Compare `docs/forest-monsters-qa-sounds.json` with the source recordings and the events in Monster AI Arena and Ancient Forest. Map idle, attack/release, successful impact and death to their own event and spatial origin. Use the existing shared idle-audio component where it fits and avoid duplicate players, leaked loops or repeated impact cues.
- In the arena, `tests/monster_qa_health_sounds.gd` verified both monsters start at 50 HP, survive nonlethal damage, play one death cue at zero health and reset to 50 on selection. Bite and charge tests verified their attack and contact-only impact cues. Two other headless checks emitted resource-in-use shutdown warnings; live audio mix and playback are unverified.
- Wolf and Boar have connected idle, attack, confirmed impact and death cues. The other eight have idle and manual attack-preview cues, but no death event in this arena. The shared idle logic checks once per second at 2% while idle. Following an attack, it schedules a 40% check in a one-second window approximately four seconds after the attack ends; it avoids overlapping its own idle voice. Verify whether those shared ambient rules are appropriate for each creature, rather than assuming their attack cues are identical.
- World sound should follow the camera's world position, not player position; zoom must not change distance attenuation. Confirm the audio player actually has access to the active camera in the scene. The existing reusable audio script falls back without applying distance attenuation when it cannot find a camera on its parent; do not claim spatial behavior works without an actual runtime check.

## Implementation and QA checklist

- [ ] Read the named monster's current integration, attack, animation, status and sound sources; identify approved assets and explicitly unresolved values.
- [ ] Configure movement, collision and scale, with one selected monster in the AI arena and correct spawn on both maps. Ensure map switching resets state, sounds and references.
- [ ] Implement the monster's own detection, target eligibility, memory, roam and damage-source rules; do not leak hidden player positions. Test alive/downed/ghost and multiple local actors where supported.
- [ ] Connect the shared traversal system when available, with per-monster capabilities. Test ground, platforms, pit, slopes, obstacles, blocked/no-route and fire-wall behavior; document current Map 2 and cross-map limits. Validate jumps and landings through physics and real play, not graph selection alone.
- [ ] Implement and test the actual attack trigger, telegraph, locked/updated aim as designed, hitbox/projectile, active frames, terrain occlusion, damage, one-hit rule, cooldown, interrupt and effect/audio lifecycle. Verify both directions, close overlap, above/below, moving target, misses and effect alignment.
- [ ] Check real attack and idle audio cadence, overlapping voices, impact-only cues and camera-distance attenuation. Check death, reset, state changes and cleanup, including airborne cases.
- [ ] Run meaningful automated regressions and perform live gameplay/visual inspection in both layouts. Record failing checks, shutdown leak warnings and anything untested; screenshots are evidence of appearance at an instant, not proof of animation or behavior.
- [ ] Keep this playbook and the relevant stage Godot integration guide current when actual behavior or requirements change. Production networking, generalized dynamic pathfinding and final monster balance require their own verified implementation.


### Treant arena QA

Key 3 selects Treant with a stationary forward sweep, its own sounds and 50 temporary HP. Headless tests covered both facing directions, solid-wall blocking, death, sound triggers, a block jump and Map 2 pit and platform traversal. Branch-effect alignment, live sound, alternate routes and other edge cases still require playtesting. See the Godot project Treant QA plan for details and shutdown resource warnings.


### Giant Spider arena QA

Key 4 selects the initial ranged Spider controller with a web projectile and QA player slow. The projectile persists after owner death and is cleaned up on switching. Headless checks cover a hit after owner death, slow expiration, solid walls and one-way passage. The projectile uses a swept point, and visual alignment, sound, full pathing and multiplayer remain unverified. See the Godot project Spider QA plan for details and shutdown warnings.


### Wisp arena QA

Key 5 uses ordinary ground-monster navigation and a separate proximity float, with an independent spark. Headless tests exercised rise, descent, ceiling collision and attack during float. Ground changes, one-way platforms, live sound and other route cases require further QA; see the Godot project Wisp QA plan.

### Mushroom Folk arena QA — 21 November 2026

Mushroom Folk is an autonomous arena prototype on key 6. It uses 50 QA HP, 162 scene units/s, shared perception and navigation, and waits approximately 10 native pixels between body hitbox edges. Contact with a living player starts its stationary spore attack immediately with no warning; after the 1.2-second animation, cooldown is 8 seconds. A wall-blocked half-tile-radius burst centered above the cap deals 8 QA damage once per target and applies a refreshing 3-second poison for 2 QA damage each second. The player-owned status uses Rogue's approved poison-skull effect and clears on down, ghost, reset or map change. Existing Mushroom audio cues are connected. Headless checks covered spacing, hit, poison, wall blocking, cooldown, death and reset. Its collision sizing, live VFX/audio, multiplayer and navigation across both maps remain unverified; Map 2 still lacks a generated route graph. See the Godot project plan for details.


Mushroom Folk pauses its idle animation while waiting at the player-spacing threshold; movement and attack resume animation. Headless combat checks cover the pause and attack resumption.

Mushroom Folk's newer sketch uses separate cap and stem rectangles and a burst circle approximately 32 native pixels in radius, centered 32 native pixels above its feet. The existing effect canvas is centered there to match the damage diameter; its visible pixels vary by animation frame. Some Fire Mage QA attacks still use a single bounding rectangle around the compound hitbox. Review live appearance.


Golem initial arena implementation: key 7 uses a 0.3-second warning, slam, 25 QA damage, collision-aware knockback, one-second player stun with Paladin halo and a three-second cooldown. Only a basic headless hit and active stun have been verified; ground connectivity, all player input channels, collision edges and live VFX/audio require testing. See the Godot project Golem QA plan.


Golem's latest drawn hitbox uses a 116-by-116-scene-unit body. Its fist-centered ground-level damage circle has 100-scene-unit radius and a trigger radius of 50; the effect canvas scales uniformly to the damage diameter and is bottom-aligned. The circular attack can hit airborne players and no longer requires connected ground; walls still block it. Canvas alignment is headlessly checked, while actual animation footprint remains visually unverified.


Golem slam impact audio now plays once on the ground impact whether it hits a player or misses. Its effect was lowered 8 scene units to align the dust; live visual placement remains unverified.


Golem block-jump obstacle and overhead probes account for its own larger body. A headless test verified landing on a one-tile Map 1 block; other geometry and firewall pathing remain unverified.


Golem restores its one-way-platform collision when jumping after a drop. Its large collider could otherwise retain the exception in a shallow pit and fall back through the bridge. A headless test simulated that post-drop state and confirmed landing; live drop-and-return remains unverified.


Golem death animation plays at 0.7 times its earlier speed in the arena; other actions retain normal playback. Headless death/reset verification passed with shutdown resource warnings.


Troll is an initial autonomous arena prototype (key 8): 117 scene units/s, 19 QA damage and provisional 1.5-tile knockback. Headless open-space hit and knockback passed; terrain, visuals, audio and multi-target behavior need further testing. Golem death speed was subsequently halved from 0.7 to 0.35 times the original rate.


Correction: the user intended Golem death playback at 0.5 times the original speed, superseding the earlier 0.35 interpretation. The headless death/reset test passed with resource-in-use shutdown warnings.


Troll arena strike now matches Forest Monster QA's 16-native-pixel forward step (32 scene units), from 0.5 to 0.7 seconds; the cleave is attached to the body and follows the step. Headless tests verify step and attachment; live effect alignment and terrain remain unverified.


Latest Troll QA uses a 63x63 native-pixel body/receiving rectangle, a moving forward strike based on the user's sketch, a 20-native-pixel attack step and 0.8x its prior knockback. Headless tests checked step, attachment, damage and open-space knockback; live fist alignment and terrain remain unverified.


Troll's attack trigger is half its strike reach, with approach adjusted to enter it. Headless combat passed with shutdown resource warnings.


Troll's attack cooldown is 1 second after its animation; this supersedes the previous 3-second QA value.


Troll's attack step is now 24 native pixels, superseding prior step values. Headless movement and effect-attachment test passed.


Troll's attack step is now 30 native pixels, superseding prior step values. Headless movement and effect-attachment test passed.


Troll's swipe effect is positioned 6 native pixels farther forward; live alignment remains unverified.


Moss Monster has initial key-9 arena AI: 90 scene units/s, frame-7 fixed-world vine, 11 QA damage, 0.55-second root, 2.5-second root immunity, six-second cooldown and temporary QA root label. Headless hit, movement restriction and immunity checks passed. Root physics, external knockback, visual alignment and navigation need more verification. Crouch-dodge is deferred by user direction.


Moss Monster's vine now plays at 1.3x and spawns 5 native pixels higher. Its body holds extended-hand frame 7 until the world-space vine finishes, then resumes recovery. Headless synchronization passed; live alignment remains unverified.


Moss vine was raised another 4 native pixels after the earlier 5-pixel adjustment. Headless synchronization passed; live alignment remains unverified.


Moss Monster uses a 63x63-native-pixel body and shared one-hit hand/vine attack rectangles, both applying root. Headless tests passed for hand/root, no duplicate hit, one Map 1 block jump and post-drop pit return. The exact reported jump failure remains unconfirmed; firewall clearance now uses the actual body offset.


Moss vine is horizontally stretched 1.3x from the fingertip and its hit reach increased accordingly. One trigger rectangle spans 75% of the combined hand and vine length. Shared hand/vine hit and animation tests passed; live alignment and mirroring remain unverified.


Moss vine reach was corrected from an overly long three-tile proposal to its widest visible sprite frame (57 source pixels), scaled for the 1.3x stretch. Trigger remains 75% of combined hand and vine length. Headless hit tests passed; verify visually in both directions.


Moss attack body is 1.4x, vine is 1.2x its prior playback (15.6 FPS), and cooldown is now 3 seconds. Vine hit reach changes with its measured visible frame extents. Headless early-miss/extended-hit and sync tests passed; live alignment remains unverified.


Troll and Moss death animations play at 0.5x original. Moss vine plays at 1.6x original (16 FPS). Headless death and vine sync checks passed; death test emitted shutdown resource warnings.


Moss vine playback is now 1.8x original (18 FPS); synchronization test passed.


Troll and Moss attack initiation now requires target feet within 48 scene units vertically. A headless Map 1 higher one-way-platform pursuit check passed for both without premature attacks. Other paths and live play remain to be checked.


Goblin has an initial arena AI on key 0: 144 scene units/s, 50 QA HP, 0.3-second warning, 9 damage, light 0.25-tile knockback and 3-second cooldown. Headless hit, block jump, miss, death and map reset passed; visual alignment, audio mix and general navigation remain unverified. See the Goblin QA plan.


Goblin's latest QA rules remove the pre-attack warning and use a 1-second cooldown after its swing. Headless attack and miss/cooldown checks passed.


Goblin's stick swing no longer applies knockback, superseding the earlier light-knockback value. Headless combat passed.


Goblin's body and forward hit rectangles were adjusted to the annotated screenshots; swing effect and hit window begin at 0.3 seconds (fourth frame). Headless combat passed; live alignment and mirroring remain unverified.


Goblin swing effect is enlarged to 1.5x its previous size; hitbox is unchanged. Headless combat passed; visual alignment remains unverified.


Goblin swing effect moved 4 native pixels back toward the body. Headless combat passed; live alignment remains unverified.


Goblin's effect now starts with the attack animation and is positioned another 2 native pixels back. Damage timing is unchanged. Headless hit and miss checks passed.


The two new 25-tile AI arena maps use one hand-authored shared route graph per map, not per monster. Headless Wolf/Golem hill and raised-ledge route execution passed on both maps, and four species passed simulated pit returns. Automatic generation and arbitrary-map support remain incomplete; dynamic firewall detours, other profiles and live testing require verification.


The disabled old-layout Wolf firewall detour is isolated in Godot scripts/legacy_wolf_fire_detour.gd and remains callable by the controller; its fixed coordinates are not valid for the new maps. Experimental surface/graph builders are separate and inactive. Shared-route and legacy delegation headless checks passed; full old-map detour was not retested.

