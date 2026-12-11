# Ancient Forest swarm and healing plan

The revised wave schedules and species mixes are active in Ancient Forest as of 25 November 2026. Leshen's revised HP took effect on 26 November 2026. This document also records the proposed pacing, roaming and recovery rules for review. Scenario data supplies the encounter and player-facing previews.

## Wave schedule and Leshen

Each number counts regular monsters scheduled for that wave. The last wave also contains Leshen. The final clear requires that Leshen and all ten regulars are defeated, including any pending spawns, and that the boss death presentation completes.

| Scenario | Regular monsters by wave | Total regulars | Leshen HP | Phase 2 threshold |
| --- | --- | ---: | ---: | ---: |
| Dim | 3, 4, 5, 6, 7, 8, 9, 10 | 52 | 600 | 300 |
| Dark | 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10 | 90 | 800 | 400 |
| Pitch Black | 6, 6, 6, 7, 7, 7, 8, 8, 8, 9, 9, 9, 10, 10, 10 | 120 | 1,000 | 500 |

The schedules have 8, 12 and 15 waves. With five-second breaks, the between-wave time is 35, 55 and 70 seconds. `scripts/stage1_scenarios.gd` supplies the selected HP to the encounter and both previews. Phase 2 and the boss bar use the spawned boss's maximum HP. The standalone control arena uses 800 HP for testing.

Recommended starting live caps are **5 / 6 / 7** for ordinary waves and **2 / 3 / 3** for adds during the finale. The current regular caps are 4 / 5 / 6. Keep the one-second spawn cadence, appearance warning, minimum spawn distance and random selection across eligible anchors. Choose an alternate supported point after each successful spawn. Continue to wait safely when every point is blocked.

Each wave has a higher average rank than the previous one on the same Scenario. The strength order starts with Treant, Wolf and Goblin, then rises through Giant Spider, Mushroom Folk, Boar, Wisp, Golem, Troll and Moss Monster. Dim uses the first five types, Dark adds Boar and Wisp for seven types, and Pitch Black adds Golem, Troll and Moss Monster for ten. The full schedules include seven Wolves in Dim, seven in Dark and six in Pitch Black. Pitch Black introduces Golems on Wave 8, Trolls on Wave 10 and Moss Monsters on Wave 12. Each wave can include at most one Golem, Troll or Moss Monster. Leshen's adds draw from the middle of the hierarchy.

### Monster types by wave

#### Dim

| Wave | Scheduled monsters |
| ---: | --- |
| 1 | 2 Treants, 1 Wolf |
| 2 | 2 Treants, 1 Wolf, 1 Goblin |
| 3 | 2 Treants, 1 Wolf, 1 Goblin, 1 Giant Spider |
| 4 | 2 Treants, 1 Wolf, 1 Goblin, 1 Giant Spider, 1 Mushroom Folk |
| 5 | 1 Treant, 1 Wolf, 2 Goblins, 2 Giant Spiders, 1 Mushroom Folk |
| 6 | 1 Treant, 1 Wolf, 2 Goblins, 2 Giant Spiders, 2 Mushroom Folk |
| 7 | 1 Wolf, 3 Goblins, 2 Giant Spiders, 3 Mushroom Folk |
| 8 | 4 Goblins, 3 Giant Spiders, 3 Mushroom Folk + Leshen |

#### Dark

| Wave | Scheduled monsters |
| ---: | --- |
| 1 | 2 Treants, 1 Wolf, 1 Goblin, 1 Giant Spider |
| 2 | 1 Treant, 1 Wolf, 2 Goblins, 1 Giant Spider |
| 3 | 1 Treant, 1 Wolf, 2 Goblins, 1 Giant Spider, 1 Mushroom Folk |
| 4 | 1 Treant, 1 Wolf, 1 Goblin, 2 Giant Spiders, 1 Mushroom Folk |
| 5 | 1 Wolf, 2 Goblins, 2 Giant Spiders, 1 Mushroom Folk, 1 Boar |
| 6 | 1 Wolf, 1 Goblin, 3 Giant Spiders, 1 Mushroom Folk, 1 Boar |
| 7 | 1 Wolf, 2 Goblins, 2 Giant Spiders, 1 Mushroom Folk, 1 Boar, 1 Wisp |
| 8 | 2 Goblins, 3 Giant Spiders, 1 Mushroom Folk, 1 Boar, 1 Wisp |
| 9 | 2 Goblins, 2 Giant Spiders, 2 Mushroom Folk, 2 Boars, 1 Wisp |
| 10 | 1 Goblin, 2 Giant Spiders, 3 Mushroom Folk, 2 Boars, 1 Wisp |
| 11 | 1 Goblin, 2 Giant Spiders, 3 Mushroom Folk, 2 Boars, 2 Wisps |
| 12 | 2 Giant Spiders, 3 Mushroom Folk, 4 Boars, 1 Wisp + Leshen |

#### Pitch Black

| Wave | Scheduled monsters |
| ---: | --- |
| 1 | 1 Treant, 1 Wolf, 2 Goblins, 1 Giant Spider, 1 Mushroom Folk |
| 2 | 2 Wolves, 1 Goblin, 2 Giant Spiders, 1 Mushroom Folk |
| 3 | 1 Wolf, 2 Goblins, 1 Giant Spider, 1 Mushroom Folk, 1 Boar |
| 4 | 1 Wolf, 1 Goblin, 3 Giant Spiders, 1 Mushroom Folk, 1 Boar |
| 5 | 1 Wolf, 1 Goblin, 2 Giant Spiders, 1 Mushroom Folk, 1 Boar, 1 Wisp |
| 6 | 2 Goblins, 2 Giant Spiders, 1 Mushroom Folk, 1 Boar, 1 Wisp |
| 7 | 1 Goblin, 3 Giant Spiders, 1 Mushroom Folk, 2 Boars, 1 Wisp |
| 8 | 1 Goblin, 3 Giant Spiders, 1 Mushroom Folk, 1 Boar, 1 Wisp, 1 Golem |
| 9 | 2 Giant Spiders, 3 Mushroom Folk, 2 Boars, 1 Wisp |
| 10 | 3 Giant Spiders, 2 Mushroom Folk, 2 Boars, 1 Wisp, 1 Troll |
| 11 | 2 Giant Spiders, 2 Mushroom Folk, 3 Boars, 1 Wisp, 1 Golem |
| 12 | 2 Giant Spiders, 3 Mushroom Folk, 2 Boars, 1 Wisp, 1 Moss Monster |
| 13 | 2 Giant Spiders, 2 Mushroom Folk, 4 Boars, 1 Wisp, 1 Troll |
| 14 | 2 Giant Spiders, 2 Mushroom Folk, 4 Boars, 1 Wisp, 1 Moss Monster |
| 15 | 3 Mushroom Folk, 4 Boars, 3 Wisps + Leshen |

## Neutral roaming

Pure roaming here means an enemy out of combat chooses a reachable local destination from its own position. All eligible destinations have equal weight regardless of the player's location. Remove the shared Wolf controller's 70% preference for destinations toward a player beyond six tiles. Update the Boar call and verify the other inherited regular controllers. Leshen's idle roaming already chooses randomly from reachable candidates.

Use the existing route, wait, travel and retry logic. After a valid detection or damage alert, the monster can pursue and attack under its species rules. If it loses sight, its bounded search uses only its last known contact and then returns to neutral roaming. Route failure or a missing candidate leads to a pause and fresh selection. Test an occluded player on opposite sides of the same monster with identical starting state and random seed. The roaming choice should be identical. Then test visible contact, terrain barriers, pursuit loss and return to roaming.

Neutral roaming may make a distant final enemy take longer to find. Measure time to first contact and time spent finding the last enemy in west, center and east runs. Check the existing enemy direction hints and current anchor coverage, particularly for Treant, Troll and Moss Monster. Higher total counts alone cannot fill a live cap when the anchor pool is blocked.

## Wave heals and health orbs

- **Wave clear.** Restore 20% of each living recipient's current max HP once when the last scheduled enemy is gone. Clamp to max HP. Clear the final wave only after the boss and its adds qualify. Grant no heal on failure or Quit Stage. Reuse the heal effect when HP actually increases. Downed and ghost recovery use their separate rules.
- **Orb drop.** Roll a 15% chance per eligible regular-monster defeat. A successful drop rolls an integer heal from 8% through 16% of max HP. Resolve it once, then use that same value at collection and for the orb's visual size. Collection remains limited to a living injured character and capped by missing HP.
- **Size proposal.** Apply the previously requested 20% reduction to the reference size. Map the 8% orb to 1.0× of that reference, the 12% orb to 1.4×, and the 16% orb to 1.8×. The resulting visual range is 0.80× to 1.44× of today's orb. Scale the sprite and glow while retaining the existing collision radius, attraction distance, pickup distance, bounce and lifetime.

The expected heal per dropped orb is 12% of max HP. At a 15% drop rate, ten regular kills offer an average of 1.5 orbs and up to 18% of max HP in expected orb healing if every drop is collected and the player has enough missing HP. Playtest that supply together with the 20% wave-clear heal, especially in the shorter Pitch Black run.

## Map and in-game information

- Map Details shows 8, 12 or 15 waves. Its Scenario popup derives the total regular enemies, the regulars in the finale, both live caps, the roster and Leshen's HP from Scenario data. Lore describes the enemies that appear in each tier.
- Put the recovery rules in one compact line in Scenario Details. Check the popup at desktop, compact landscape and with a safe-area inset. Use the existing scroll behavior if the row exceeds the available height.
- The in-game wave HUD uses the new wave denominator and each wave's actual remaining count. The boss HUD uses Leshen's runtime HP and pending-plus-living add count. The health HUD and heal effect reflect the actual recovery. Keep result and Retry routing tied to the selected tier. The saved tier unlock is keyed by the Scenario ID.
- Check stage and encounter documentation for stale counts, caps, HP, roam behavior and heal values. Update volatile live text from Scenario or healing data if possible.

## LAN compatibility to confirm

The current LAN game shares the same Scenario data and simulates the encounter on the host. Treat these schedules as base values. Reinforcements can add one monster to every third non-final wave, and the in-match HUD should show that actual count. Apply healing rolls, pickup and wave-clear HP on the host once. The existing LAN snapshot includes player HP and encounter status, and there is no dedicated orb visual payload in `scripts/multiplayer/lan_match.gd`. Showing the same randomly sized orb to remote players would require sending the host-selected size with the orb's lifetime and collection state. Confirm remote orb visuals as a separate scope decision if LAN needs the new visual cue in this pass.

## Implementation and verification order

1. Update `scripts/stage1_scenarios.gd`, the spawn composition, and the expectations in `tests/stage1_difficulty_profiles.gd`. Check exact ordered counts, the total, all tier rosters, the final cap and the 50% boss phase thresholds. Confirm each scheduled species has at least two usable anchors in its tier with `tests/stage1_navigation_spawns.gd`.
2. Remove the shared roam bias in `scripts/monster_wolf_ai.gd` and update `scripts/monster_boar_ai.gd`. Extend `tests/wolf_roam_route.gd` or its existing fixture for player-independent rolls and run alert, perception and traversal regressions. Check the other forest species and Leshen against their own integration records.
3. Apply the wave-clear recovery in `scripts/stage1_encounter.gd`. Update `scripts/game_terrain_monsters.gd` and `scripts/game_terrain_health_orb.gd` for the drop and size mapping. Check forced zero/guaranteed drops, minimum and maximum heal and scale, clamping, single pickup, multiple simultaneous defeats, no duplicate clear heal, and failure or quit. Use deterministic rolls in `tests/game_terrain_health_orb.gd`.
4. Refresh `scripts/ui/map_details_data.gd` and any static UI copy, then update `tests/map_selection_preview_test.gd`, `tests/stage1_wave_enemy_bar.gd`, and `tests/stage1_encounter_flow.gd`. Play through the finale in both defeat orders. Check the wave-clear amount on a low-HP character and on Paladin. Verify stage clearing and tier upgrades on a fresh save and with existing unlocks.
5. Playtest each Scenario at the recommended cap before tuning spawn timing or adding new anchors. Record combat density, navigation waits and the visibility of the smallest orb in Pitch Black. For a LAN rollout, check the Reinforcements count and that two peers cannot consume the same orb or apply duplicate healing.
