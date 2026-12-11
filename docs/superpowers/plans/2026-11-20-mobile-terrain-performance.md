# Mobile Terrain Performance Plan

**Status:** Approved investigation. An Android device is connected; detailed profiling and controlled measurements are pending. Do not claim an optimization improves Android performance until measured on the device. Preserve perception, occlusion, camera panning, combat and approved artwork unless the user approves a change.

**Initial device observation:** The user identified the phone as Honor X9D; ADB reports model `MTN-NX1`, Android 16 and a physical 1200 × 2640 display. A short, uncontrolled SurfaceFlinger sample of 126 presented game-surface frames yielded approximately 19.6 FPS, median 50.12 ms and p95 66.83 ms between presentations. A subsequent 324-frame sample yielded 18.9 FPS, median 50.12 ms and p95 66.83 ms. The sampled screen/action and thermal state were not controlled; these confirm a slow observation but do not identify CPU, GPU, physics or rendering as the cause. Android UI `gfxinfo` results are not a reliable substitute for measuring the game SurfaceView. A live Godot remote profile and matched on-device comparisons remain necessary.

**Phone investigation and QA implementation:** The user reported `_physics_process`, `_update_perception` and `update` among the profiler's top entries. Perception continues to update cone state and individual entity visibility every physics frame, but caches its 128 terrain rays for up to 1/30 second while moving and 0.25 second while stationary. This is tuned for the current static terrain; dynamic blockers may take up to 0.25 second to update the soft perception mask while stationary and need an explicit invalidation mechanism before being used for authoritative visibility. Direct entity line-of-sight checks still run every physics frame.

On the same phone in a stationary debug-build sample, disabling the player and firefly lights yielded about 59.9 FPS; keeping lights but disabling the shared mask yielded 18.8 FPS; disabling shadows yielded 24.4 FPS; the player light alone yielded 58.9 FPS, while firefly lights without the player light yielded 21.8 FPS. A half-resolution perception mask alone yielded 20.7 FPS and was not retained. These are short samples, not a comprehensive device profile. They indicate that local-light rendering, particularly multiple fireflies, dominates the tested scene.

Terrain QA now renders into the project's logical viewport on mobile and restores the prior window scaling mode when the fixture exits. The mobile forest backgrounds use adjacent regions of the same source textures, so off-screen sections and light-affected regions can be culled separately; the assets and parallax positions are unchanged. At the same starting view, logical-viewport rendering alone yielded approximately 50.2 FPS; adding background sections yielded 59.9 FPS. The final installed debug build produced a 1,009-frame sample of 58.6 FPS, median 16.71 ms, p95 16.71 ms and p99 16.71 ms during the requested movement/skill test. The user reported the logical-resolution image, perception edge and touch controls looked acceptable before the final section test. Test workloads, thermal effects and display synchronization can influence these samples; release builds, other scenes/devices, every skill, full map, many monsters and multiplayer are not yet validated. The changes do not implement full stage streaming or pause distant enemy simulation.

## Baseline

1. Connect and authorize the Android device with USB debugging; verify with Android SDK `platform-tools/adb devices -l`. Record model, Android version, screen resolution, renderer, debug/release configuration and thermal/battery conditions.
2. Deploy a debug build with remote debugging. Run Class Terrain QA from a consistent position for at least one minute: idle, moving across the scene, panning, repeated skill use and overlapping lights. Record frame-time distribution, FPS, CPU script/physics and rendering measurements using Godot Profiler, Visual Profiler and available phone tools. Note that debug-build performance differs from release builds.
3. Measure a fresh release build separately for the user's actual experience. Do not treat desktop AMD measurements as phone evidence.

## Isolate the bottleneck

Use temporary, reversible diagnostic configurations; change one variable at a time, repeat the same movement and record actual output and frame times.

- Shared perception-mask SubViewport and overlay: compare enabled with disabled only as a diagnostic. Verify the chosen solution still hides unseen light without darkening ambient or exposing entities.
- Perception rays: measure `terrain_perception.gd`'s 128 terrain rays each physics frame plus entity checks. Evaluate fewer rays, lower refresh or caching only after measuring; test movement, turning delay/expansion, thin obstructions, slopes and nearby awareness.
- Local lights and terrain shadows: profile character, five fireflies, skill and burning lights separately and under overlap. Preserve the approved effect of hard terrain blocking light and perception; any shadow simplification is a proposal until visually reviewed.
- Display and render-target resolution: test shared-mask resolution independently of HUD and world pixels. Compare visible softness and perception alignment at multiple aspect ratios.
- Terrain representation: compare the current per-tile Sprite2D approach with a small directly authored TileMapLayer prototype, including slopes, soft platforms, physics and visual grass overlays. Measure draw calls, frame time, memory and load cost before committing to a conversion.
- Off-screen sections: distinguish GPU culling, process/animation work, physics and asset memory. Test camera pan, long-range skills and entities at section boundaries; do not stop authoritative enemy simulation simply because an enemy is off-screen.

## Acceptance

- Before/after measurements use the same device, scene, camera and workload, with 1% low or p99 frame time and median reported; target smooth 60 FPS where device capability permits, with explicit lower-device findings.
- Real-device visual checks cover perception softness and timing, light occlusion, lighting falloff, foreground/background seams, target indicators, touch controls, distant camera pan and transitions between terrain sections.
- Existing class, projectile, collision and terrain QA tests pass. Android release validation and multiplayer performance are recorded separately; synthetic desktop results do not establish either.
- Do not install plugins or replace the renderer unless profiling shows a specific need and the replacement's compatibility and benefit have been verified.
