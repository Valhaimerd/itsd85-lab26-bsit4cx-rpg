# Shared Perception Lighting Prototype Plan

**2026-11-21 update:** Class Skill QA now uses the same perception timing, ray updates, shared light mask and mobile viewport scaling as Class Terrain QA. Its arena retains neutral ambient lighting. Solid arena obstacles block perception and light; one-way platforms do not. This supersedes the earlier instruction below to omit perception from the arena. Headless tests cover class switching and timing; rendered behavior and performance on Android still need verification.

**Later update:** Both QA scenes use `scripts/qa_terrain_geometry.gd` for their shared ground, hill and one-way bridge. Skill QA now tests perception against the actual terrain polygons; the invisible boundary walls retain Terrain QA's collision and perception behavior.

**Status:** Shared GPU mask integrated into Class Terrain QA for testing. The per-light CPU mask has been removed from this scene. Further interactive visual, exhaustive source, target-device and multiplayer checks remain open.

**Integration evidence:** `scripts/shared_perception_lighting.gd` generates one view-local mask in a SubViewport and applies it in canvas light shaders, preserving ambient modulation and existing eligible terrain materials. Existing player, firefly and skill lights retain their original textures. Godot Compatibility renderer checks verified a Priest Barrier behind and in front of perception in the actual forest; a synthetic probe verified ambient preservation and an occluder. On the same AMD Radeon desktop at 1584 × 720, 150-frame samples gave median 16.68 ms, p95 17.28 ms, p99 17.59 ms in the normal scene; an additional five Fire Breath lights gave median 16.66 ms, p95 17.37 ms, p99 17.63 ms. These short measurements are not a mobile or multiplayer guarantee. Headless class light and overlapping-light regressions passed, with some existing shutdown resource warnings. Every individual skill, material replacement, device and terrain case remains unverified.

**Desktop prototype evidence:** On AMD Radeon Graphics, Godot 4.7.2 Compatibility, a 1584 × 720 terrain scene with six masks measured 150 sampled frames at 15.97 ms median, 61.13 ms p95 and 62.00 ms p99. Disabling mask updates in the same scene gave 16.68 ms median, 17.31 ms p95 and 17.55 ms p99. This is a short desktop diagnostic, not a device benchmark or proof of a replacement's speed. `tests/shared_light_gpu_probe.gd` demonstrates one GPU-rendered SubViewport mask sampled in a canvas light shader: ambient stays constant, visible illumination matches the native light in one opaque sample, moving the mask updates the renderer, and an occluder blocks that light. It is a minimal synthetic probe, not integrated gameplay, and does not verify existing terrain shaders, transparent edges, all lights, camera, performance of the shared solution, Android or multiplayer. The source inventory has not yet been completed.

**Goal:** Preserve location-based perception of all gameplay lights while eliminating per-light CPU texture generation and reducing stutter, subject to renderer and device verification.

**Architecture:** Prototype one view-local perception mask shared across the combined local-light contribution, using GPU composition. Render ambient world appearance independently of local-light contribution so the mask limits only additional local illumination; do not darken the whole world a second time. Existing emitters, light lifetimes and hard-terrain shadows remain independent of whether their centers are perceived. The exact composition mechanism is an unverified design: investigate a Godot `SubViewport` and shader or a simpler equivalent in the Compatibility renderer before choosing the implementation. Maintain a single-player local view first; each multiplayer client computes only its own view, with split-screen requiring independent masks per viewport if added.

**Technology:** Godot 4.7.2, 2D Compatibility renderer, existing GDScript and Godot shaders. No new dependency or asset generation.

**References:** Companion design [Ancient Forest visual plan](<C:/Users/Valhaimerd/Desktop/resources/stages/Stage 1 - Ancient Forest/ANCIENT-FOREST-ARENA-VISUAL-PLAN.md>); prior inventory and QA matrix [all light sources plan](2026-11-20-all-light-sources-perception-qa.md), whose per-light implementation direction is superseded.

## Non-negotiable behavior

- A light outside perception can illuminate any location that is perceived and physically reachable by that light. Unperceived entities and source sprites remain hidden, independent of their light.
- The viewer's perception is blocked by solid terrain; the light's path to each surface is separately blocked by the existing terrain light occluders. Preserve current one-way-platform behavior.
- Preserve the 0.2-second forward-perception wait on facing change, 0.3-second expansion, local circular awareness, soft transition, range and camera panning behavior.
- Preserve existing ambient darkness and ground/sky/edge fades, natural light falloff, color, source lifetimes, brightness, pulse and flicker. Avoid hard clipping, doubled ambient, screen washout, ghost silhouettes and light leakage.
- HUD, skill indicators and target highlights remain readable and outside world-light masking. Class Skill QA remains a neutral dummy arena; shared emitter lifecycle still works without mandatory forest darkness or perception.
- Player lights, environmental fireflies and all current or future gameplay skill lights use the same view-local policy. The menu firelight is a separate UI scene, outside gameplay perception.
- Do not change approved artwork, gameplay collision, skill timing, damage or source identities. Larger light radius is an artistic setting, not a substitute for masking.

## Failure modes to resolve during the prototype

1. A normal `CanvasModulate`/`PointLight2D` scene combines ambient, materials and lighting; masking the final image would also remove ambient or double-darken the world. Prove separation of ambient and local-light contribution with rendered comparisons before replacing the current path.
2. Multiple layers, parallax backgrounds, the pit, terrain shaders, shadows, transparent sprites and screen-space effects may not compose identically across viewports. Verify each rather than assuming a duplicated world or viewport shares the right canvas, transforms and draw order.
3. GPU composition adds full-screen fill and possible extra render targets; it is not automatically faster on mobile. Benchmark against a no-mask baseline and the current per-light prototype on the same scene and hardware.
4. Future networked clients must not share another player's camera or perception state. A visual mask is not authoritative gameplay visibility or security; gameplay/network design must independently handle hidden entities.
5. Existing light budgets and soft masks may produce artifacts when many sources overlap. Do not fix a rendering limitation by silently dropping critical lights.

## Phase 1: Baselines and all-light inventory

**Inspect:** `scripts/perception_light_mask.gd`, `terrain_environment_builder.gd`, `terrain_perception.gd`, `terrain_runtime.gd`, `terrain_skill_light.gd`, `terrain_effect_light.gd`, `class_skill_qa.gd` and all emitter creation paths in scripts and scenes.

- [ ] Preserve the previous plan's full source inventory and identify all eight class skill phases, player light, fireflies, persistent sources, projectile/impact lights and menu firelight. Mark intentionally unlit and unavailable sources separately.
- [ ] Reproduce the reported spikes in the current Compatibility build while idle and while several lights overlap. Record hardware, resolution, renderer, light counts, CPU/GPU frame-time distributions, 1% lows and allocation/update activity when available.
- [ ] Measure the same scene, camera and lighting with only the per-light mask disabled as a comparison. Record no-mask leakage explicitly; this is a diagnostic baseline, not the desired final behavior.
- [ ] Capture reference output for ambient-only and lit pixels to compare the replacement with the current intended appearance. Do not equate headless checks with rendered validation.

## Phase 2: Minimal shared-light prototype

**Likely integration points:** terrain environment/perception setup and runtime; a small dedicated composition shader or scene only if needed. Exact files depend on the prototype.

- [ ] Build a temporary minimal scene with a viewer, unmodified ambient world, a colored shadow-casting light, an off-view light overlapping perceived space, a hidden sprite and solid wall/slope. Reuse the existing perception state and collision samples where practical.
- [ ] Show mathematically and visually that the mask affects only the light contribution while ambient remains stable. Validate pixel colors with light off/on and masks on/off, including overlapping colored lights and transparent material edges.
- [ ] Show that the shared mask follows the viewer and camera, preserves softness and turn timing, and remains consistent when the light or camera moves. Check how the existing perception overlay and the shared mask use the same geometry without disagreeing.
- [ ] Validate terrain shadowing and viewer occlusion independently, including one-way platforms and off-screen emitters. Test the actual Compatibility renderer, not only headless execution.
- [ ] Compare frame-time spikes, GPU load, memory and texture/render-target churn with Phase 1. Try reasonable viewport resolution/filter choices without introducing visible blockiness or changing gameplay coordinates. Document the best measured option and limitations.
- [ ] If ambient separation, light occlusion or performance cannot meet the visual rule, report the failure and compare alternatives before replacing the current system. Source-based whole-light fading is a fallback only with the user's acceptance of its changed behavior.

## Phase 3: Integration after prototype passes

**Files to assess:** `terrain_environment_builder.gd`, `terrain_runtime.gd`, `terrain_perception.gd`, `terrain_skill_light.gd`, `perception_light_mask.gd`, class QA scenes and regression tests. Final file choices follow the measured prototype.

- [ ] Route all terrain gameplay lights through the shared view composition; remove the existing per-light `setup` calls and per-light mask/atlas-update code after equivalent behavior is verified. Keep original light textures and emitter lifecycle intact. Do not delete unrelated lights or artwork.
- [ ] Keep entity visibility separate and ensure source location does not turn off a light that overlaps visible space. Preserve terrain occluders, world depth/edge fades and HUD rendering.
- [ ] Handle character switching, ghost state, source expiry, scene teardown and viewport resizing without stale textures or leaks. Ensure Class Skill QA retains its current neutral appearance and shared skill lights; any perception preview there is optional.
- [ ] Revise the old `perception_light_mask_regression.gd` tests to cover the replacement behavior rather than requiring obsolete per-light texture identities; retain meaningful skill-light lifecycle tests.

## Phase 4: Coverage and acceptance

- [ ] Exercise every inventory entry and light phase in the prior all-light plan; record pass/fail/not tested for all eight classes, character, fireflies, particles, Barrier, Meteor, firewall, beams, overlaps and menu firelight.
- [ ] Render and inspect Barrier plus another cast, firefly pulse, moving projectile and terrain obstruction while looking toward/away, panning, turning and during the delay/expansion. Verify no hard mask edges or light leaks and no change to unrelated UI.
- [ ] Run relevant class, terrain, perception and overlap regression tests and record cleanup warnings. Use a real renderer for visual checks.
- [ ] Compare frame-time distributions against the same-device no-mask and current-mask baselines at representative and stress light counts. Aim for smooth 60 FPS where the device and baseline support it; record frame-time spikes and GPU/memory costs rather than claiming an arbitrary speedup.
- [ ] Test target Android hardware when available and report results separately from desktop. Record multiplayer and split-screen as unverified until actually exercised.
- [ ] Update the forest and class lighting handoff with exact implementation, measured performance, coverage and remaining limitations.

**Acceptance:** No per-light CPU-generated perception textures remain; all existing gameplay lights follow one correct view-local policy, including off-view emitters illuminating visible areas. Real-renderer tests pass and observed spikes are materially reduced against the current implementation without regressing no-mask baseline unreasonably. Android and multiplayer readiness require their own measurements.
