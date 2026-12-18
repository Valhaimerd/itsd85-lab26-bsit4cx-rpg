# Ancient Forest Map Implementation Plan

> **For implementers:** Work through the phases in order. This plan covers the map-only scene; gameplay integration is a later task.

**Goal:** Build an inspectable Ancient Forest map from the approved grid, using the environment from Game Terrain QA without its characters, HUD, monsters or gameplay systems.

**Architecture:** Create a separate Godot scene with hardcoded layout data and an independent inspection camera. Extract the actual environment behavior from Game Terrain QA into shared code, retaining its existing behavior in both scenes. Change geometry inputs for the new map only. Add existing forest artwork and lighting after geometry is in place.

**References:** [Approved grid](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/Layouts/ANCIENT-FOREST-STAGE-1-GRID-CURRENT.md>), [visual and decoration plan](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/ANCIENT-FOREST-ARENA-VISUAL-PLAN.md>), [terrain plan](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/Terrain/ANCIENT-FOREST-TERRAIN-TILE-PLAN.md>).

## Global constraints

- Keep Game Terrain QA functional and retain existing assets and source files. Do not instantiate player, monster, HUD, combat, wave or other gameplay systems in the new scene.
- The grid is 64 columns by 16 rows, zero-based, with 64 native pixels per cell; use the existing QA display scale of two scene units per native pixel (128 scene units per cell). Position grid origin at scene (0, 0). Retain all rows initially; reassess unused upper height visually.
- Use existing approved source-derived QA textures as provisional material. Ground artwork targets 64 x 70 native pixels with a six-pixel grass overlap; soil and collision grid use 64 x 64. Do not repaint source art or claim QA texture joins are production-ready.
- The free camera moves independently with W/A/S/D; normalize diagonal movement. Preserve the source camera's actual zoom, offset, smoothing and other Camera2D properties by inspecting the inherited fixture and runtime settings before implementation. Do not preserve player-follow or touch-pan behavior in the inspection controller. Start centered horizontally at column 32 and vertically at row 8. Proposed inspection speed is 480 scene units/second, pending review.
- Do not create a player proxy or attach perception/character lighting to the camera. Disable player-dependent perception for this map-only inspection; preserve ambient and firefly light. Preserve the source gameplay camera code and settings for future integration.
- Fixed artwork placements below are starting anchors, not immutable gameplay values. Test readability, lighting and actual native tile seams.
- The source implementation is authoritative for appearance and behavior. Do not invent replacement lighting, depth, fade, texture or parallax algorithms, substitute similar-looking formulas, change texture colors, or treat a matching screenshot as proof of reused code. Refactor the real code into shared functions used by both scenes. If a map-specific coordinate or contour must change, parameterize that input and preserve the original scene's existing values and calculations. Document the exact change and its reason.
- Test the source scene before and after extraction with equivalent camera, lighting and renderer settings. Then test Stage1QA. Automated/headless tests alone cannot establish visual equivalence. If an exact transfer cannot yet be made or rendered comparisons cannot be performed, report the specific gap and leave the phase incomplete.

## Phase 1 — Grid and free camera

**23 November revision:** The user extended the row-10 right one-way platform through column 54 and requested hard, non-colliding soil backdrops in the small recess and wide hollow. The platform at (54, 10) overlaps the solid slope's top edge; the text grid records that cell as `/`, while the diagram shows both. The separate tree formerly at column 51 was removed. The current resource grid records these changes; earlier counts and layout descriptions below are historical. The new platform needs traversal testing.

**Implementation status:** Grid, collision, boundaries and free camera are implemented. Headless geometry checks passed and all 1,024 encoded cells matched the approved grid document. The source camera is inherited from `CharacterIdleLineup.tscn` with no Camera2D property overrides; the new camera uses those same defaults. Interactive camera movement and a rendered full-map inspection remain unverified.

**Files:** Create `Stage1QA.tscn`, `scripts/ancient_forest_map.gd`, and `tests/ancient_forest_map_geometry.gd`. The stage scene now lives at `scenes/stages/Stage1/Stage1QA.tscn`.

- [ ] Encode the following exact 16 rows as hardcoded data. `#` is solid, `/` and `\` are solid 45-degree slopes, `=` is a one-way platform and `.` is empty. Index characters from zero. No inferred death pit or spawn.

```text
................................................................
................................................................
................................................................
................................................................
................................................................
................................................................
................................................................
................................................................
......................../##\.........../###\....................
....................../######\........=#####=............../####
############=======#################===#####==========/#########
#############...../##################..######\....../###########
##############\../##############################################
################################################################
################################################################
################################################################
```

- [ ] Build geometry and collision from the rows, including correct slope orientation, one-way platform top surfaces, and invisible walls at the two playable ends. Visual geometry may temporarily use simple colors. Walls must not constrain the free inspection camera.
- [ ] Create the independent W/A/S/D camera with the preserved source Camera2D properties and proposed speed above. Verify actual source fixture values rather than assuming Godot defaults.
- [ ] Run the geometry test headlessly: assert 16 rows of 64 cells, grid symbol counts and positions match the source, slope orientation, one-way collision, and walls. Run the scene to inspect the whole silhouette and camera movement. Record actual commands and results.

## Phase 2 — Reuse terrain and environment code

**Current implementation:** The source depth, upper and edge shader strings, ambient setup, light gradient, pit soil and slope backing are extracted into `scripts/forest_terrain_shared.gd`; the source builder uses these shared functions. Stage1QA uses the source tile helper and shared code. The source shader calculations remain intact; Stage1QA supplies grid-derived surface contours, world-space edge coverage and boundary inputs. Abrupt underground surface-height changes blend across one 64-native-pixel cell; overhead darkness follows a smoothed contour based on the highest solid surface or one-way platform. No character or firefly lights are present in the map-only scene.

**Verification, 22 November:** Game Terrain QA rendered before and after extraction at 1584 x 720 with perception overlay and wildlife hidden and its actor processing stopped; the final capture was pixel-identical. Stage1QA renders of the pit, mountain and both edges were inspected. A pit backdrop gap was corrected using the shared source soil helper. Small slope/flat crop joins remain visible and need further review; matching source test art is not a seamless production tileset. Headless geometry and shared-code checks passed, as did `terrain_light_revision_test.gd`, which reported RID/ObjectDB/resource cleanup warnings on shutdown. Interactive camera movement, varied viewport coverage, full light/occluder behavior and mobile performance remain unverified; phase 2 is not yet fully verified.

**Source trace:** `scenes/GameTerrainQA.tscn` loads `scripts/game_terrain_qa.gd`, which extends `scripts/class_terrain_qa.gd`. Its Warrior fixture uses `scripts/warrior_terrain_qa.gd`, which calls `scripts/terrain_environment_builder.gd` and `scripts/terrain_runtime.gd`. Also inspect `scripts/qa_terrain_geometry.gd`, `scripts/terrain_perception.gd` and `scripts/shared_perception_lighting.gd`. Trace actual runtime setup and overrides before extracting; do not assume every builder default is the final running value.

**Required source mapping:**

| Feature | Source to extract or reuse | Map-specific inputs |
| --- | --- | --- |
| Terrain sprites and grass overlay | `terrain_environment_builder.gd`, `tile()` and its terrain placement calls | Approved grid positions and tile selection; retain source filtering, scale, layering and source crops. |
| Ambient and light falloff | `terrain_environment_builder.gd`, `NightAmbient` and light gradient construction; inspect `terrain_runtime.gd` for runtime changes | No player light or player proxy in this phase; retain ambient values. Firefly emitters come in phase 3. |
| Soil depth | `terrain_environment_builder.gd`, `depth_shader` and material attachment | Replace only source-map surface-coordinate inputs with the new grid's local surface contour. Preserve the fade function, thresholds, colors and alpha behavior. |
| Upper darkness | `terrain_environment_builder.gd`, `UpperForestFade` and `upper_shader` | Supply the new map's surface contour and coverage while retaining the source fade calculation. |
| Edge darkness | `terrain_environment_builder.gd`, `StageEdgeFade` and `edge_shader` | Supply new boundary locations and coverage; retain the source curve and falloff calculations. |
| Solid light occlusion | `qa_terrain_geometry.gd`, `add_collision()` and source light settings | Use the new grid's actual solid polygons; one-way platforms remain nonblocking for light as in the source test. |

Shared extraction must keep the source QA geometry and parameters intact. The new grid has different hills and pit positions, so its contour and boundary inputs cannot be copied literally. Record original and new values and verify how each maps to geometry; do not rewrite the effects merely because those inputs differ.

- [ ] Capture source-scene baseline and map dependencies before extraction. `terrain_environment_builder.gd` creates actors, menu and player light as well as environment; do not call it unchanged. Extract the relevant original blocks into shared functions and update the existing caller and Stage1QA to use those functions. Exclude actors, HUD and gameplay systems from Stage1QA.
- [ ] Apply existing surface, soil, slope and platform QA textures to the grid with correct cell stride and visual overlap. Use collision-aligned light occluders, retaining terrain blocking. Review repeated fills, slope/flat joins, platform ends and pit floor at native and QA scales.
- [ ] Remove the independently written Stage1QA effects and use the extracted implementations in the mapping above. Parameterize only grid-derived contours, edge anchors and coverage; extend decorative terrain beyond both walls. Record each parameter and any necessary behavioral difference.
- [ ] Verify the existing scene before and after refactoring: compare rendered baseline images at the same camera, viewport, light and perception settings, and run relevant existing tests. Verify Stage1QA startup, map-only node inventory, grid, collision and occluder alignment. Inspect rendered surfaces, pit, slopes, overhead darkness and both edges with comparable lighting; explicitly account for the source character light and phase-3 fireflies. Inspect texture joins at 1x and QA scale. Report gaps and differences; do not claim equivalence from a headless check.

## Phase 3 — Background and decorations

**Placement revision:** Following the user's marked screenshots, remove the two separately placed central-rise trees and move the right-side trees from columns 56 to 57 and 61 to 63. Seven separate trees remain, at columns 2, 8, 32, 41, 51, 57 and 63. Separate plants were moved so their visible horizontal footprints avoid slope cells. The established background and tree images contain baked roots and foliage and are unchanged. The stage placement regression and mound/right render inspections passed; later gameplay and user review remain open. This supersedes the earlier nine-tree placement instructions and status below.

**Grounding follow-up:** Stage1QA trees place the bottom of their visible pixels 28 scene units below the local solid surface, matching the measured flat-ground reference from Game Terrain QA. Plant canvases end six scene units below the local surface at the source's adjusted scales. Terrain and its edge extension draw at z=4, in front of plants at z=3. The source mobile viewport-resolution helper is called on mobile. Automated placement, scale, layer, geometry, mobile-section and viewport lifecycle checks passed; left-edge and mountain render captures were inspected. Actual phone performance, slope-wide fit and gameplay overlap remain unverified. The Game Terrain plant regression passed but emitted resource cleanup warnings at exit.

**Implementation and checks — 22 November 2026:** Stage1QA uses the shared source forest builders and camera-driven parallax, nine grounded trees at the planned columns, 23 plants and seven independently drifting eight-frame fireflies with the source pulsing lights. Plant scale retains the 0.7 Game Terrain QA adjustment. The background is vertically offset 848 scene units to align the source floor at y=432 with the Stage1QA left floor at y=1280; near-forest repetition is extended for the wider map. A stretched copy of the far image's last pixel row covers lower recesses without changing the source image. The player, player light and perception remain absent.

The source scene's captured 1584 x 720 view was identical outside the changing HUD region before and after the forest extraction. Stage1QA rendered views were inspected at the pit, mountain, both boundaries, and high and low camera positions, plus a 1280 x 800 window. Small terrain tile seams remain visible, especially in the resized view. Headless stage placement, firefly drift/light, parallax, mobile background section, eight-class terrain smoke and class-light checks passed. The terrain light revision test also passed but reported cleanup warnings on exit. Actual phone performance, gameplay readability with characters and enemies, and full interactive camera/playback review remain unverified.

**Files:** `scripts/ancient_forest_map.gd` or the focused map helper, plus the existing `assets/terrain/qa_v2/` textures and approved firefly assets. Do not regenerate assets.

- [ ] Add the source scene's repeating near forest and wider far forest, preserving their existing parallax calculations and visual settings where applicable, driven by the free camera. Confirm coverage at both ends and while moving vertically.
- [x] Place non-colliding trees behind characters-to-be at columns 2, 8, 22, 28, 32, 41, 51, 56 and 61, rooted on the local solid surface. Avoid platform ledges; adjust exact visual anchors only as needed for contact and readability.
- [x] Place grass/ferns at 4–6, lower mound slopes and 30–31; shrub near 10, 35 and 59; pit-floor mushrooms and ferns at its banks; small plants at the mountain base; mushrooms/ferns at 48–50; grass at 54–55. Keep placements sparse and ledges clear.
- [x] Place independently drifting warm-yellow fireflies near columns 5, 15, 25, 33, 41, 48 and 58. Put 5 and 33 approximately two cells and one to two cells above local ground respectively; put the others above their named bridge, mound, mountain ledges, hollow and raised end. Reuse source animation and pulsing light settings; test actual visual size and readability.
- [ ] Inspect full map, parallax, edges, soil fade, firefly lights and terrain occlusion at multiple camera positions. Run the scene and relevant existing terrain lighting tests; check Game Terrain QA still starts. Report runtime, visual and device coverage separately. Update the existing forest plan with measured results and remaining issues.

## Review focus

- Characters on short one-way ledges and their traversal are not proven by a free-camera review; later gameplay testing is required.
- Overhead and edge coverage must survive camera movement and different viewport sizes without revealing gaps.
- Soil and slope texture seams, grass overlaps and pit-floor depth fade require visual inspection, not merely matching grid dimensions.
- Firefly lighting must remain visible under the map-only setup without exposing disabled player perception as an implemented feature.
- The source fixture's camera properties and Game Terrain QA behavior must remain unchanged; verify both rather than assuming extraction is harmless.
