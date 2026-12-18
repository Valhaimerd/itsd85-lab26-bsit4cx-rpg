# All Light Sources Perception QA Implementation Plan

**Status:** Superseded as an implementation approach by [Shared Perception Lighting Prototype](2026-11-20-shared-perception-lighting.md). Retain its source inventory and QA cases as coverage requirements; do not proceed with the per-light mask optimization or atlas update approach. This document does not claim sources have passed visual testing.

**Goal:** Audit and verify every existing gameplay light source against the approved perception, terrain occlusion, falloff, lifetime and overlap behavior in both class QA scenes.

**Architecture:** Inventory actual light creation and each mapped effect, then test shared mask behavior in the real Compatibility renderer and test source-specific ownership and lifecycle separately. Fix confirmed defects in the smallest shared location; retain per-source differences. Class Skill QA remains a neutral dummy arena; if the same perception behavior needs testing there, use an optional test mode rather than adding forest darkness by default.

**Tech stack:** Godot 4.7.2, GDScript, Compatibility renderer; headless regression tests and rendered in-game captures.

**Design references:** [Ancient Forest visual plan](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/ANCIENT-FOREST-ARENA-VISUAL-PLAN.md>) (Light and perception separation, plus later prototype note) and [class terrain QA lighting plan](<C:/Users/Valhaimerd/Desktop/resources/docs/Revisions/CLASS-TERRAIN-QA-LIGHTING-PLAN.md>). Earlier source-position gating descriptions are historical and are superseded by the approved per-location light rule.

## Required behavior

- Only illumination arriving at perceived locations is visible; an emitter outside perception may still illuminate a perceived location. Hidden emitters and entities stay hidden.
- Hard terrain blocks both perception to a location and light traveling from its emitter; one-way platforms retain their current separate treatment unless a user decision changes it.
- On turning, only nearby circular awareness remains for 0.2 seconds; the forward cone then expands over 0.3 seconds. Preserve camera-pan range, soft edges and the existing near radius.
- Keep smooth distance falloff, source colors, pulse/flicker, intended strength and independent lifetime. Keep skill indicators and target highlights independent of world lighting.
- Preserve assets, gameplay, UI and control timing. Do not create new light sources for unlit skills without identifying and reviewing those gaps.
- Test Compatibility renderer output rather than treating a light node, energy value or headless mask pixels as proof of visible light.

## Inventory to verify

This is a code-entry-point inventory, not a claim that every skill phase emits light. Expand it against the actual skill/effect manifests and every creation path during Task 1.

| Source or system | Existing creation path | Coverage |
| --- | --- | --- |
| Player light | `scripts/terrain_environment_builder.gd`; `scripts/class_skill_qa.gd` | All eight classes, body/ghost transitions, flicker and attachment. Terrain uses perception mask; dummy arena currently does not. |
| Fireflies | `scripts/terrain_environment_builder.gd`, `scripts/terrain_runtime.gd` | Every instance, animated pulse, invisible sprite versus independent light, terrain mask and cleanup. |
| Shared skill lights | `scripts/terrain_skill_light.gd`, `scripts/terrain_effect_light.gd`, class `_make_effect` wrappers | Warrior, Rogue, Archer, Paladin, Priest, Fire Mage, Frost Mage and Arcane Mage; enumerate every matched action and source type. |
| Long-lived and distributed effects | Priest Barrier; Paladin banner; Fire Breath and wall; Arcane Beam; other persistent/status effects found in Task 1 | Multiple samples, separate light groups, no duplicate light on animation transition or flickering particle, overlap and source ownership. |
| Moving and impact effects | Meteor flight/impact, fireball, Penance, Frost shards, Arcane missiles and other mapped projectiles, flashes and contacts | Test motion, impact position and normal, transitions, flash timing, light budgets and cleanup. |
| Forest ambient and shadows | `CanvasModulate`, terrain `LightOccluder2D`, perception overlay and depth/edge fades in `scripts/terrain_environment_builder.gd` | Baseline darkness, interaction and terrain boundaries; ambient modulation and overlays are not themselves emitters. |
| Menu firelight | `scripts/ui/menu_background.gd` | Separate UI scene without character perception; audit independently for regressions and avoid applying terrain perception rules to it. |
| Other and future emitters | Search project scripts/scenes/resources, including instanced packed scenes and shader-driven illumination | Record every discovered source and explicitly classify it. New gameplay lights must enter the shared policy and the inventory; do not claim unseen or future assets were tested. |

## Task 1: Complete the source inventory

**Read:** `scripts/terrain_skill_light.gd`, `scripts/perception_light_mask.gd`, `scripts/terrain_effect_light.gd`, `scripts/terrain_environment_builder.gd`, `scripts/terrain_runtime.gd`, `scripts/class_skill_qa.gd`, class effect creation/registries, and every `PointLight2D`/`DirectionalLight2D` reference in project scripts, scenes and resources.

- [ ] Create a coverage table in the existing lighting plan or a linked QA report: class, skill and exact phase, emitter owner, color/energy/radius, mask route, shadow behavior, lifetime and scene availability. Include `burn_particle` as intentionally unlit and Meteor flight as separately budgeted. Record skill phases that currently have no light as gaps, not successful tests.
- [ ] Identify custom shader emissions, scene-instanced lights and UI lights; mark menu firelight as independent. Record dormant, unimplemented or unavailable lights separately.
- [ ] Confirm current source entries against runtime nodes and resource paths. Note the source of each finding and any uncertain mapping.

## Task 2: Verify shared perception and occlusion

**Files:** `scripts/perception_light_mask.gd`, `scripts/terrain_perception.gd`, `scripts/terrain_environment_builder.gd`, `tests/perception_light_mask_regression.gd`.

- [ ] For player, firefly, Barrier and a colored projectile, render source inside view, outside view with falloff overlapping view, fully outside view and behind the player. Check location-based illumination and hidden sprite visibility independently.
- [ ] Render solid wall and slope cases for both viewer-to-location and emitter-to-location blocking. Check pit, ground edge and one-way platform independently. Verify no leaked light at blocked edges and no disconnected or sharp mask patches.
- [ ] Record a moving capture during rapid direction changes, the 0.2-second wait and 0.3-second expansion, camera pan and return; inspect soft transitions, natural falloff and texture-atlas refresh. Compare with the perception overlay, not just numerical node state.
- [ ] Extend targeted regression checks for transforms, texture dimensions, moving sources, class changes and mask updates. Avoid claiming a multi-stop smooth transition from a single still image.
- [ ] Only if a defect is reproduced, correct the shared path and repeat both the failing render and existing tests. Keep a clear separation between light emission, entity visibility and map darkness.

## Task 3: Cover every source and overlap

**Files:** `scripts/terrain_skill_light.gd`, `scripts/terrain_effect_light.gd`, relevant class and projectile scripts, `tests/skill_light_overlap_regression.gd`, `tests/class_terrain_light_test.gd`.

- [ ] For each Task 1 row and all eight classes, test formation, sustained phase, movement, impacts and expiry where applicable in Terrain QA and Class Skill QA. Record actual results per phase; use visual captures for representative cases and for every reported problem.
- [ ] Test the requested Barrier plus a second Priest spell inside and outside it; confirm the original field stays independently illuminated and correctly masked. Test firewall sparks, moving Meteor flight and its impact without duplicate or intermittent light.
- [ ] Test Fire Breath, Arcane Beam, Paladin banner and simultaneous projectiles/effects for continuity, light-budget saturation, clipping, washout and cleanup. No critical source should silently disappear because another phase consumes the shared budget; record any policy needing a design choice.
- [ ] Test cancellation, interruption, expiry, character movement/death/ghost, class switching, scene exit and restart. Record current class-switch fade limitations and do not change gameplay timing.
- [ ] Verify the menu firelight in its own scene and confirm HUD, target highlights and skill indicators remain legible and unaffected by gameplay lighting.

## Task 4: Renderer and performance acceptance

- [ ] Run `res://tests/perception_light_mask_regression.gd`, `res://tests/skill_light_overlap_regression.gd`, `res://tests/class_terrain_light_test.gd`, `res://tests/terrain_light_revision_test.gd` and relevant class-specific tests. Record exit status and cleanup warnings separately.
- [ ] Capture actual Compatibility-renderer output and inspect light contribution with sources on/off, looking toward/away, partial overlap and terrain blocking. Headless checks are not renderer evidence.
- [ ] Profile frame time and texture allocation/update cost with character, fireflies and several overlapping skill lights, including five Fire Breath and four Arcane Beam samples. Compare with the baseline on the same machine; test Android when available. If the current 48×48, 10 Hz per-light atlas replacement is too costly or visibly steps, evaluate a shared/GPU approach with equivalent masking and shadow rules; do not switch architecture without measuring and reproducing the original behavior.
- [ ] Update the forest and class lighting handoff with exact coverage, any corrections, renderer/device evidence and open issues. Record multiplayer/per-player-view behavior as unverified unless actually tested.

## Acceptance

Every existing source and unmapped phase is accounted for. Tested sources reveal only illumination inside perception, maintain terrain shadowing and smooth falloff, retain independent lifetimes and do not flicker or disappear during overlaps. Coverage distinguishes passed, failed and untested items. The complete result is not production-ready until interactive visual review and target-device performance checks pass.
