# Class Skill QA Terrain Parity Plan

**Status:** Implemented for desktop QA. Shared geometry and eight-class loading were checked headlessly; a desktop Compatibility-renderer screenshot was inspected. Interactive gameplay and Android performance still need verification.

**Goal:** Give Class Skill QA the same traversable layout and relevant gameplay behavior as Class Terrain QA, with plain untextured visuals and neutral ambient lighting.

**Approach:** Extract the existing Terrain QA collision geometry and placement into one shared definition, consumed by both scenes. Keep terrain visuals and environment separate so changing the test layout does not require maintaining two independent copies. Preserve existing class skill fixtures and controls.

**Technology:** Godot 4.7.2, existing GDScript and Compatibility renderer. No new plugins or generated art.

## Scope and assumptions

- Match the current terrain scene's ground, sloped hill, pit floor, one-way bridge, both invisible walls, playable distances and starting position. Treat current collision geometry and actual runtime behavior as the source of truth. One 64 × 64 native tile is displayed at 128 × 128 scene units in this fixture.
- Use solid, easy-to-distinguish colors for hard terrain and the one-way bridge. Keep the background plain; do not load forest textures, background layers, trees, plants, wildlife, night ambient, or forest edge/sky/soil darkness effects.
- Keep the existing skill test dummies and ally, rather than adding the Terrain QA wolf sprite. Place them at equivalent safe positions where practicable and preserve each class's skill-specific targets. This is a proposed interpretation of the request for no animals.
- Keep character and skill lights, perception and its soft visibility indicator, camera follow and swipe pan, HUD, controls, ghost behavior, collision, and the current mobile rendering optimizations. Neutral ambient means no night tint; it does not remove perception's faint indicator.
- Preserve the existing terrain QA look and behavior, including its textured artwork and ambient effects. Do not implement unrelated stage streaming or TileMap changes as part of this work.

## Work

### 1. Share terrain geometry

**Inspect:** `scripts/terrain_environment_builder.gd`, `scripts/class_skill_qa.gd`, `scripts/class_qa_perception.gd`, `scripts/terrain_runtime.gd`, and the class fixture scenes under `tests/fixtures/class_qa/`.

- [ ] Record the actual ground and hill polygons, one-way platform shape, collision layers, light occluders, boundaries, spawn, and camera behavior. Verify scene coordinates and collision transforms, not just sprite placement.
- [ ] Extract the smallest practical shared geometry builder or shared data used by both QA scenes. Keep terrain artwork attached separately. Remove or disable the old Skill QA floor, elevation and platforms so there are no hidden collision duplicates.
- [ ] Draw plain shapes corresponding to the shared collision surfaces and clearly mark the one-way platform. Keep the pit open, including its walkable bottom.
- [ ] Update Skill QA perception to use the shared polygon geometry and occluders. Hard terrain blocks perception and light; the one-way bridge keeps its existing behavior. Do not introduce duplicate masks or lights.

### 2. Match arena behavior

- [ ] Match spawn, camera placement, follow and pan limits to Terrain QA while retaining class switching and each character's existing skill and dummy behavior. Check whether preserving position when switching classes is safe and consistent with Terrain QA.
- [ ] Retain the shared mobile viewport scaling, perception ray timing and light handling already present in Skill QA. Do not apply night ambience or generate background content.
- [ ] Preserve the neutral dummy arena's UI and usable controls, and ensure a class can still attack, jump, drop through the bridge and use skills normally.

### 3. Verify both scenes

- [ ] Add a focused regression comparing both scenes' world-space collision polygons, platform and boundary transforms, and spawn. Verify the old Skill QA colliders are absent or disabled.
- [ ] Test all eight classes for scene loading and switching; check slopes, pit entry and exit, bridge drop-through, both invisible walls, ghost movement and panning. Confirm perception is blocked by the hill and does not treat the one-way bridge as solid.
- [ ] Run existing class perception and skill-light regression checks, plus a Terrain QA regression to catch changes caused by shared geometry. Inspect both scenes in the renderer for visual alignment and lighting behavior.
- [ ] Deploy to the Honor X9D when available and check touch controls, perception, and representative skills. Record measured results separately; do not assume the terrain performance measurements also apply to this revised scene.

**Implementation note:** `scripts/qa_terrain_geometry.gd` supplies the terrain collision and fixture geometry to both scenes. Skill QA places its first enemy at (2180, 432), second enemy when present at (2450, 432), and ally at (1740, 432); enemy patrol origins follow their positions. Class switches preserve the player's position and facing. The parity test checks the shared polygons, bridge, boundaries, ground placement and perception rays against the hill and pit.

## Acceptance

Both QA scenes have matching playable terrain and camera behavior. Skill QA presents plain terrain, neutral ambient lighting and its existing test equipment; Terrain QA retains its forest presentation. No duplicated obstacles or unintended environmental artwork appear. Record any unverified mobile or visual behavior explicitly.
