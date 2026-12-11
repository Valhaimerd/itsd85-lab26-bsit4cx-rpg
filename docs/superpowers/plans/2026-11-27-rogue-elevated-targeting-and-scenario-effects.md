# Rogue elevated targeting and Ancient Forest scenario effects

**Goal** · Let Rogue use Shadowstep and Mutilate against targets at different elevations, including while airborne. Keep the Dim look inside perception on every scenario and make the darkness outside it match the scenario details.

**Follow-up** · Scenario Details now shows enemy types, wave totals, Leshen stats, and perception. Shared run rules stay in the encounter controller. The scenario catalog supplies the selected tier's darkness when older rule data omits it.

## Implemented values

| Rule | Dim | Dark | Pitch Black |
| --- | ---: | ---: | ---: |
| Full forward perception angle | 140° | 134° | 128° |
| Angle change from Dim | 0° | −6° | −12° |
| Existing turn delay | 0.1 s | 0.2 s | 0.3 s |
| Extra darkening outside perception | 0% | 40% | 90% |
| Brightness outside perception relative to the Dim look | 100% | 60% | 10% |

Treat the requested angle changes as reductions in full cone width. Treat the requested darkness percentages as reductions in existing Dim brightness outside perception. Each tier uses Dim lighting anywhere its own perception mask is fully open. The existing soft transition blends the two at the cone boundary, near-awareness edge, and terrain occlusion edge.

Keep both Rogue skills at 240 scene units of two-dimensional targeting range. For Mutilate, allow an approach from whichever side is reachable within the 100-unit strike area. Keep the existing target selection gesture and target lock.

## 1. Rogue targeting and movement

The selector already uses two-dimensional distance and the enemy's hurtboxes for aim assist. The cast then checks whether Rogue is grounded and requires a supported destination at the target's current height. Mutilate's dash only steers horizontally. The eligibility method is inherited by other classes, so scope the exception to Rogue's own two targeted skills. [Rogue controller](../../../scripts/rogue_skill_qa.gd) and [shared actor](../../../scripts/character_action_qa.gd)

- [x] Add targeted regressions for jumping and falling releases, enemies above and below, and buffered casts that lose their locked target. Preserve the current range boundary and Leshen horn selection. Check that Rogue's Swipe and Shock Powder and other classes' grounded skills keep their cast rules.
- [x] **Shadowstep.** Start with the current point 70 units behind the target. Use Rogue's standing collider and the stage's terrain rules to validate clearance. On an uphill slope, resolve the walkable surface under that point and land on it. On a downhill slope or drop, allow a clear arrival behind the target at its height and let normal gravity take over. If a wall blocks the space behind the enemy, try the enemy's position and validate the full body again. If both positions are unsafe, cancel before applying the cooldown, root, or arrival effect. Face the enemy after arrival. Use the enemy's facing for the overlapping fallback.
- [x] **Mutilate.** Keep the collision-aware dash and let it steer along both axes toward the nearest reachable part of the existing strike area. End the dash as soon as Rogue is safely in reach, including when already in reach at cast. Recheck target validity, distance, and solid terrain at contact. Preserve one-way platform rules. A solid obstruction, target loss, or interrupted approach must give zero hits and zero healing. Keep current damage, heal-on-hit, heal-on-kill, root durations, cooldowns, and existing effects.
- [x] Check keyboard and touch selection plus host and guest casts. Host validates the target, movement, root, damage, and healing. Verify that short Shadowsteps render as immediate jumps on guests. The pose buffer currently only snaps moves over 200 units by distance, so test a short teleport and add an explicit reset through the current replication flow only if needed. [LAN pose buffer](../../../scripts/multiplayer/lan_actor_pose_buffer.gd)

## 2. Scenario lighting and details

Ancient Forest previously changed the global ambient color per tier, which darkened the visible area too. The shared perception mask already accounts for near awareness, the forward cone, facing turns, walls, and cinematics. [Scenario catalog](../../../scripts/stage1_scenarios.gd), [map lighting setup](../../../scripts/ancient_forest_map.gd), and [shared mask](../../../scripts/shared_perception_lighting.gd)

- [x] Store the new cone widths and outside-darkness percentages in the existing scenario catalog. Use one Dim ambient baseline in all three tiers and reuse the shared mask for the extra darkness. Apply it over the world, including terrain above the current background overlay, below HUD and menus. Keep the soft edges, camera tracking, local player's perspective in LAN, and the existing boss cinematic reveal. Leave the QA arenas' default lighting behavior intact.
- [x] Replace the scenario card's ambient-light row with the outside-perception darkening value and a short note that visible areas use Dim lighting. Show the actual forward angle and turn delay. Keep wave counts, enemy totals and types, spawn caps, and Leshen stats drawn from their runtime rules. Label the regular-enemy total as including the final wave's regular enemies.
- [x] Add compact shared run rules below the scenario-specific lines: 4:00 regular waves, 16:00 final wave, defeat at timeout, pursuit after 30 seconds with a 10-second refresh, and 10% max HP restored to surviving players on wave clear. Have the card read the same rule values as the encounter. Reuse the popup's scrolling and check readability at narrow resolutions. [Map details data](../../../scripts/ui/map_details_data.gd), [scenario popup](../../../scripts/ui/map_selection_preview.gd), and [encounter](../../../scripts/stage1_encounter.gd)
- [x] Update Rogue's selection descriptions and the living Rogue and scenario documentation. Verify the three cone boundaries and compare rendered pixels at identical viewpoints: equal brightness inside the fully visible region, then 60% and 10% of Dim brightness outside. Review slopes, pits, projectiles, hazard warnings, the boss cinematic, and the HUD at desktop and phone-sized viewports. Run Rogue targeting and balance fixtures, scenario and perception fixtures, the map-selection popup fixture, Gameplay, and rendered LAN.

## Verification

- Rogue targeting, buffering, existing visual effects, class balance, and Wolf and Leshen targeting passed. The Stage 1 regression covers both vertical dash directions, steep terrain, wall fallback, blocked landings, a one-way platform, and inherited grounded eligibility.
- The Gameplay suite and rendered LAN suite passed. Two separate rendered loopback runs also exercised both skills with Rogue as the host and as the guest. Short Shadowsteps snapped on the observing client, and Mutilate healed the caster after a confirmed hit.
- All three cone and turn-delay fixtures passed. At 1564 × 714 and 960 × 540, matched positions at flat ground, the pit, and the summit kept the fully visible area within one RGB level of Dim. World pixels outside perception measured about 60% for Dark and 9–10% for Pitch Black after 8-bit rounding. The cinematic mask opened fully, and the visible side retained projectile and root-warning cues.
- The map selection fixture passed. The Pitch Black popup rendered and scrolled through the updated run rules and lore at 960 × 540. The phone-sized checks used a Windows viewport. Some standalone Godot fixtures reported resource cleanup diagnostics on shutdown after passing their checks.

