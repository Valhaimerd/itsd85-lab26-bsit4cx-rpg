# Godot QA scene cleanup

The approved scene review calls for explicit camera and skill-light settings, shared class switching, and a documented scene map. Godot 4.7.2 and the existing controllers, fixture paths, class IDs, saves, and LAN authority define the compatibility baseline.

## 1. Remove the parent-name checks

- [x] Exercise the actual Warrior and Rogue cameras after renaming an arena node in the parity fixture. Rename the arena instances in the skill-light regression and check for one light per owner. Run both fixtures on the baseline and capture the failures.
- [x] Set horizontal camera limits and actor-owned skill lights when Class Skill QA creates an actor. Keep the live stage's camera and lights and the terrain wrappers' existing setup. Rename the Class Terrain QA root after verifying callers.
- [x] Run terrain parity and skill-light regressions again.

## 2. Share class switching

- [x] Extend the shared switch fixture to cover both class arenas, class and facing handoff, airborne positions, and invalid or repeated selections. Cover Game Terrain QA's selected class and navigation behavior for ignored requests.
- [x] Share selection, fixture mounting and pose handoff. Give the arena ownership of number keys so a fixture cannot reset its actor before the arena handles the key. Let the terrain scene choose its terrain controller and let the skill scene place its dummies, lights and HUD. Keep Game Terrain QA's combat and monster ownership in its controller.
- [x] Verify the class switch and Game Terrain fixtures, including targeting and class replacement.

## 3. Document and verify ownership

- [x] Record the nine scene entry points, the two inherited arena controllers, the common class fixtures and the production entry path in the architecture guide. Update the testing guide with the targeted checks.
- [x] Verify both class arenas, both monster arenas, Solo entry and retry, and ENet host and guest through the existing Smoke, Gameplay, and LAN suites. Record shutdown diagnostics and any device checks outside the run.

## Results

The class switch, terrain parity, skill-light overlap, and class perception fixtures passed. Game Terrain checks confirmed Rogue targeting, projectile hits on Wolf and Leshen, and monster visibility after switching. The Leshen control fixture and regular monster arena map switching also passed. The Game Terrain perception fixture emits the same shutdown resource diagnostics with the pre-cleanup files.

Smoke and Gameplay passed. The headless LAN host and guest completed the fixture, and the runner flagged the documented dummy renderer texture error on the host. The rendered LAN suite passed, including ENet host and guest, on Windows. Physical Android testing is outside this run.
