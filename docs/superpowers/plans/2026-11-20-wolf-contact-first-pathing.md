# Wolf Contact-First Pathing and Attack Timing Plan

**Status:** Partially implemented; supersedes conflicting anticipation and fast-firewall-jump directions in `2026-11-20-wolf-attack-warning.md`. Existing code remains unchanged.

**Goal:** Wolf contacts obstacles before deciding to jump or reroute, moves and jumps consistently, and uses the revised warning and attack delay.

## Confirmed behavior

- Reduce the faint-white idle warning from 0.5 to **0.3 seconds**, retaining committed facing, current subtle tint, valid-target rules and actual-contact-only bite effect and sound. The existing 0.2-second attack animation wind-up remains, so earliest contact is roughly 0.5 seconds after warning begins.
- Increase Wolf's existing normal movement speed **1.1×**, from 105 to **115.5 scene units/s**. Walking, pursuit and normal airborne horizontal movement must use the same normal speed; preserve deliberate roaming speed fraction and the separately established bite lunge unless otherwise requested. Preserve the 70-native-pixel jump height.
- Set the bite cooldown to **3 seconds after the attack animation ends**, including misses. Wolf can move, pursue, investigate and roam during cooldown; it cannot begin another warning or attack until the timer expires. No cooldown reset from target loss or movement.
- Against solid walls, platforms and Fire Mage's fire wall, Wolf approaches at normal speed until its movement body contacts the obstacle boundary. Then promptly evaluate jump clearance and a physically reachable landing; jump with normal horizontal speed and no long diagonal boost or special fire-wall speed. For one-way platforms, distinguish body contact from their pass-through underside so the correct traversal is selected.
- Fire wall is an Area2D, not a solid terrain body; define contact at the approved wall's physical boundary against Wolf's movement body, without treating its larger damage radius as a solid barrier. Existing fire damage may begin before boundary contact. Wolf may touch flames and take damage while crossing, as the user confirmed; do not silently grant immunity, alter the wall, or push/teleport Wolf through it. Respect existing burning and damage cadence.
- If a jump is blocked or not physically reachable, only after contact investigate alternate paths. Search the existing graph for executable routes around the obstacle (including the pictured route over the structure); validate launch, body clearance and landing with actual terrain. No route means stay at a safe reachable point, avoid repeated jumping, and reconsider on obstacle or route change. Fire wall expiry or relocation invalidates blocked-edge state. Navigation does not grant sight through solid walls or live tracking of an unseen player.

## Design and implementation steps

1. **Timing and speed.** Update constants and warning pulse timing in `scripts/monster_wolf_ai.gd`; retain a visible subtle rapid pulse within 0.3 seconds. Confirm cooldown starts at the attack animation end rather than warning/attack start.
2. **Shared contact and jump.** Replace early 480-unit/s fire-wall leap and its special arc with a shared contact-first transition using Wolf's movement-body dimensions, normal jump physics and contact detection. A solid body uses physics collision; the wall Area2D uses boundary/overlap detection. Distinguish approach, contact, jump, land and failed/blocked; commit during airborne travel to prevent jitter.
3. **Damage and collision integration.** Inspect existing `scripts/fire_test_effect.gd` wall displacement and damage behavior. Keep legitimate damage on contact while ensuring it does not teleport Wolf, double-apply a hit or bypass terrain. Test walls spawning at/near Wolf and existing wall lifetime. Avoid altering other monsters' established wall behavior without need.
4. **Detours.** Extend `scripts/platform_route_graph.gd` and `scripts/monster_ai_arena.gd` as needed for the actual arena's surfaces, including both sides of the center stack, platforms, ramps, pit and mountain. Mark edges blocked by active wall and solid ceiling; find and execute a reachable alternate route after contact, avoid immediate selection of the same failed edge and restore availability when terrain changes. The current nearest-point graph is incomplete: validate the destination and each transition instead of claiming an AStar path alone proves traversal.
5. **Testing.** Add/update Godot physics tests for: warning and cue exactly once; 0.3-second warning and 3-second post-animation cooldown; hit and miss; speed both facings on ground and in air; wall contact occurs before jump/detour; normal horizontal speed throughout non-attack jumps; fire damage when crossing; no boosted leap; one-tile solid block and pass-through platforms; blocked ceiling with reachable detour and with no route; expiry/repath; moving player, ghost/downed target; unchanged 70-native-pixel jump height; prior pit/slope regressions. Fail tests on Godot script errors or timeouts, not just exit status. Observe both depicted cases live at game scale and record remaining stutter, resource leaks and untested edges.

## Physics tradeoff

At 115.5 scene units/s and a 140-scene-unit jump, Wolf cannot fully clear a 120-unit-high wall plus its own width during the short interval above the top. The user explicitly accepted contact with fire and damage. Tests must prove a physically plausible crossing with actual collision and damage rules; if the wall remains a solid gameplay barrier throughout the crossing, it may still be impossible at that speed and height. Do not bypass collision or increase jump speed to force a pass; report the limitation and use a valid detour.


## Implementation record — 20 November

The user revised the attack cooldown to three seconds after the attack animation. Wolf now uses a 0.3-second warning, 115.5 scene-unit/s normal movement, contact-triggered firewall jumps at normal horizontal speed and the three-second cooldown. The Wolf-specific wall displacement is disabled while damage remains active. The solid-block probe now waits until the Wolf body is nearly in contact.

Headless tests passed for warning/cooldown, a right-facing fire-wall crossing with contact, normal airborne speed and damage, plus the prior block, route, pit/arena and attack-bound checks. The Fireball test emitted existing shutdown resource-leak warnings. Visually inspecting the changed AI in the running arena remains outstanding. The nearest-point graph still does not calculate a new route around a fire wall beneath a solid ceiling: Wolf stops when its jump is blocked. The second direction and fire-wall lifecycle/multiple-wall cases need further testing; the 2.5-second jump retry may still delay jumps. The separate `wolf_warning.gd` and `wolf_firewall.gd` older tests encode superseded timings and no-damage crossing expectations and must be updated before reuse.


## Arena detour update

For the center formation in MonsterAIArena, a blocked fire-wall jump now triggers an arena-specific sequence using existing graph links via the adjacent one-way ledges and upper surfaces. Wolf first reaches the wall; in a real physics test with a prolonged wall it completed the detour in both directions. The detour is abandoned when the active wall is removed. This is authored for the center formation, not general dynamic graph pathfinding: other ceilings, simultaneous walls, alternate landing failures and arbitrary maps remain unverified. Tests for both fire-wall directions, warning, attack timing, collision contact, pit, block and last-seen routes ran. A live scene launch and initial screenshot were inspected; the complete detour was observed via physics test positions rather than visual playback.


Future cross-map direction: [Reusable Monster Navigation](../../monster-reusable-navigation.md). The current arena-specific detour is not an automatic navigation system.
