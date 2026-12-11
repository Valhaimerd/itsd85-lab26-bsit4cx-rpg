# Monster AI Arena: Multiple Map Layouts

**Status:** Planning only. The user selected the Map 2 layout and clean-reset behavior below; no scene or gameplay code has changed.

## Goal

Keep `scenes/MonsterAIArena.tscn` as one playable QA scene and use a keyboard shortcut to switch between two collision-only map layouts. Switching teleports Fire Mage and the currently selected monster to the active map's own spawn positions. Selecting monsters with 1–9 or 0 always spawns the new monster on the active map, not back at Map 1.

## Proposed behavior

- Recommend `M` to toggle Map 1 / Map 2 after checking the Fire Mage fixture and global input actions for conflicts. Keep WASD, 1–9/0, K, T/Y/U/N and existing UI behavior. Display the active map, M control and selected monster on the existing guide. Do not use function keys.
- Preserve Map 1's existing collision layout and 64-native-pixel / 128-scene-unit grid; Map 2 uses the same scale and one-way platform behavior, with no terrain textures. Map 2 will exercise a wide pit, staggered one-way platforms, a solid obstruction and slopes in different positions from Map 1. Exact geometry and reachable routes require checking against the 70-native-pixel jump and actual collision shapes; a wide pit must have a valid escape route or be marked as a deliberate unreachable case.
- On switch: clear temporary projectiles, fire walls, status effects and any old navigation state; reset Fire Mage and the current monster to their map's safe spawns in normal/alive state, with zero velocity, and update camera bounds/position. Keep the current monster selection. Switching while a monster is attacking, dead, jumping or warning must not leave a stray sound, tint or effect. This clean-reset behavior is confirmed by the user.
- Every layout owns safe player/monster spawn positions and world bounds. Switching 1–9/0 destroys the previous monster and constructs the new one using the *active* map's spawn and navigation, including all non-Wolf preview monsters and their existing sizes/idle audio. Wisp retains its hover offset. Cycling to the current monster should follow existing reset semantics unless the user requests otherwise.
- If coordinates are separated into multiple physical locales, enforce camera and collision boundaries so neither locale leaks into the other. Alternatively rebuild one dedicated terrain container on switch. Recommend rebuilding the terrain container: it avoids overlapping physics and prevents hidden obstacles affecting navigation, while keeping the same scene. Defer the exact mechanism until implementation verifies current effects, references and camera ownership.

## Navigation and testing scope

- The current `platform_routes` and center-formation detour are explicitly Map 1-specific. On switching, never reuse their coordinates or stale platform/body references in Map 2. Clear the old navigation and rebuild/select map-appropriate data before spawning Wolf. Guard the current fixed-coordinate detour from running on Map 2.
- The planned automatic, movement-profile-based navigation is a separate unfinished feature. The map switch must not claim to generate functional navigation for Map 2 by itself. Integrate the future generated graph when available; until then, clearly mark Map 2's Wolf pathing as unverified or use temporary, explicitly labeled test-only graph data. Never introduce a second hard-coded detour as the final cross-map system.
- Validate both layouts' real collision and safe spawn positions, one-way crouch/drop, slopes and bounds; switch repeatedly in both directions while standing, airborne, attacking, downed and ghost. Confirm state follows the approved switch rule; one player and one selected monster exist, with no residual map colliders or sound/effects. Cycle every monster on each layout, inspect actual spawn and Wisp hover; confirm HP/status behavior and camera view. Run previous arena and Wolf tests, then visually inspect screenshots and gameplay at both locations. Check fire-wall creation and navigation references across switching; note leak warnings or unsupported routes.

## Confirmed decisions

1. Map 2 will use the collision-only test layout with a wider pit, staggered one-way platforms, a solid barrier and slopes. Exact geometry must be verified against the actual collision and jump limits.
2. Switching resets both Fire Mage and the selected monster to normal, healthy states at the new map's spawns, clears active effects and retains the selected monster.

Related: [Reusable Monster Navigation](../../monster-reusable-navigation.md) and [Wolf navigation and combat gaps](2026-11-20-wolf-navigation-combat-gaps.md).


## Implementation record

M now switches the same Monster AI Arena between the original layout and a second collision-only layout. Switching reconstructs the terrain, Fire Mage and currently selected monster, which resets their state and clears their owned effects. The guide reports the map and warns that Map 2 pathing is unverified. Number selection uses the current map's spawn; the old fixed Wolf graph and arena-specific detour are disabled on Map 2. This does not implement the proposed reusable navigation.

Headless tests checked the actual M input, repeated map selection, healthy player reset, all ten monster spawn x positions, original arena hill and ledge controls and Map 2 bridge drop-through. The live game was launched, switched to Map 2 and a screenshot inspected. Only the visible portion was inspected; other Map 2 obstacles, monster attack placement, all effect cleanup edge cases and visual navigation remain unverified. Live logging exposed missing optional platform nodes; the fixture now uses safe lookups and the subsequent run showed no game errors.
