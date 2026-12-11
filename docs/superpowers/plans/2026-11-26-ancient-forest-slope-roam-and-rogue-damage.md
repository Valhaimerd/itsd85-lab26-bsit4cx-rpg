# Ancient Forest slope roaming and Rogue dagger damage

**Status** · Implemented and verified in Godot on 26 November 2026. Android playtest pending.

**Goal** · Let regular monsters resume neutral roaming on walkable slopes. Set Rogue’s basic attack to 6 physical damage per dagger and show that value in Character Selection.

## 1. Refresh routes when a monster chooses a new roam destination

A headless reproduction on the western hill’s upper ramp at cell `(24, 8)` parked a Wolf on a supported slope with the player outside detection range. The Wolf finished a short walk and held a `ready` navigator state with an empty route. Its next roam destination was about 57 scene units from the previous one, including about 41 units of elevation change. A direct query found a four-step route to the new goal. The live controller reused the completed route and moved about 0.1 units over 2.5 seconds. When a player entered clear detection range, the Wolf switched to combat and moved about 95 units in 0.75 seconds. A temporary probe that reset the route before assigning the same destination recorded about 32 units of movement in 2.5 seconds with the player still undetected. The forest perception and Character Selection fixtures passed on the current build.

`scripts/monster_wolf_ai.gd::_roam()` chooses discrete destinations. `scripts/monster_navigator.gd::steer()` tolerates up to 72 units of destination movement or 48 units of elevation change when reusing a route. The tolerances help with moving targets. When the old route is empty, the short walk fallback also requires the new destination to be within 20 units vertically of the monster. This combination can leave the new uphill destination unrequested while the roam timer keeps running.

- [x] Added `tests/stage1_slope_roam_test.gd` with the real Stage 1 terrain. It reproduces the completed-route stall uphill and downhill and checks a flat-ground control.
- [x] `_roam()` resets the generated navigator once per new destination. The navigator requests that route through its existing search budget.
- [x] The longer probe found a second stall at the join below ramp `(43, 8)`. Physics supported the Wolf with about 3.7 scene units of overlap, below the sampler’s regular minimum of four. Source projection now accepts a narrow ramp contact near the current foot height when ordinary projection cannot find a nearby support. The ramp-to-platform regression verifies the Wolf can resume roaming there while undetected.
- [x] Wolf, Treant, Wisp and Golem roamed on sampled Ancient Forest ramps for 2,200 physics ticks per trial. The floor, pit-return, geometry, perception, and all three spawn-profile checks passed. Opposite occluded player positions produced the same seeded roam choice. An ENet host simulation also moved an undetected Wolf off its initial ramp position.

## 2. Set Rogue’s basic dagger damage and verify the preview

`scripts/character_base_stats.gd::ROGUE_DAGGER_DAMAGE` supplies both `scripts/rogue_skill_qa.gd::dagger_hit()` and the Rogue row in `PHYSICAL_DAMAGE`. Character Selection renders that shared row in `scripts/ui/character_selection_preview.gd`.

- [x] The damage regression expects 194 HP after one accepted hit on a 200 HP target and 188 HP after two, before any poison tick. The solo preview regression expects `6` Physical Damage. Both failed with the previous value of seven.
- [x] Set `ROGUE_DAGGER_DAMAGE` to `6.0`. Each accepted dagger hit deals 6 base physical damage, for 12 when both land.
- [x] Stage 1 balance, two-dagger release, solo preview and party preview checks passed. On the ENet host, one dagger and a subsequent two-dagger release reduced Treant from 50 to 44 to 32 HP through actual projectile contacts.
