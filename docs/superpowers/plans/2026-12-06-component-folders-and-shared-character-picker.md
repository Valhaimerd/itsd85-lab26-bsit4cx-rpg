# Component folders and shared character picker implementation plan

> Approved on 6 December 2026. Use the executing-plans workflow when resuming the migration, and verify each batch before starting the next one.

## Goal

Make UI screens, official stages, playable characters, monsters, bosses, and QA maps independently editable. Let class QA open the shared character preview, choose a class, and return to the same arena with one shortcut for reopening the picker.

The approved scope uses the existing Godot 4.7.2 project. No new stage, character, monster, boss, skill, asset, or save format is required to complete the reorganization.

## Design and ownership

Keep the existing top-level `scenes`, `scripts`, `assets`, and `tests` split. Within scenes and scripts, group files by the feature that owns them. Scene files compose the components for an entry point. Controllers and data own gameplay rules. Small parts can stay in their owner script until they need independent editing, reuse, or a test. Give separately authored layouts and reusable visuals their own Godot scenes.

```text
scenes/
  Main.tscn
  ui/
    menu/MenuFlow.tscn
    map_selection/MapSelectionPreview.tscn
    character_selection/CharacterSelectionPreview.tscn
    loading/LoadingPreview.tscn
    in_game/InGameOverlay.tscn
    results/StageClearedPreview.tscn
    results/StageFailedPreview.tscn
  stages/
    Stage1/Stage1Entry.tscn
    Stage1/Stage1QA.tscn
  qa/
    characters/ClassSkillQA.tscn
    characters/ClassTerrainQA.tscn
    combat/GameTerrainQA.tscn
    monsters/MonsterAIArena.tscn
    monsters/LeshenControlArena.tscn
    monsters/maps/
      MonsterTestMap01.tscn
      MonsterTestMap02.tscn

scripts/
  ui/                                    Screen controllers and shared HUD components
  stages/ancient_forest/                 Entry, world, scenarios, encounter and cinematics
  characters/shared/                     Actor assembly, input, movement and animation helpers
  characters/<class_id>/                 Class controller and class-specific skill logic
  monsters/shared/                       Shared targeting, receiving shapes and monster logic
  monsters/regular/<species_id>/        Species-specific movement, combat and presentation
  monsters/bosses/<boss_id>/             Boss phases, actions and receiving shapes
  qa/characters/                         Practice host and class fixtures' arena setup
  qa/combat/                             Class-versus-monster setup
  qa/monsters/                           Arena controls and test-map loading
tests/fixtures/                          Automated test harnesses and fixture data
```

These are destination folders. Create them in the batch that gives them an owner. Retain filenames at first, including the live `Stage1QA.tscn`, so moving a file and changing its meaning are separate checks. Keep the root `options_preview.tscn` for its options regression. Existing approved art and manifest paths stay in place during the folder migration.

| Change | First place to look |
| --- | --- |
| Screen layout, HUD placement, or the pause menu | Its UI folder, the shared HUD, or the existing in-game overlay |
| Stage geometry, spawn markers, lighting, or the wave roster | The stage's world and scenario files |
| Character balance, action, or skill | The class controller and existing balance or skill resource |
| Monster hitbox, attack, AI, or boss phase | The species or boss folder and its registered resources |
| Repeatable terrain or position for a monster test | A small map under `scenes/qa/monsters/maps` |
| Selection order, unlock access, or content IDs | The character, monster, or biome catalog and its existing policy |

Keep the catalogs as the source of truth for identity and resource lookup. Character display order can change independently of class indices. Leshen keeps wire index 10. UI and QA hosts invoke catalog-backed builders. Stage scenes own spawns, encounter rules, and lifetime in the world. The same monster controller can run in a small test map and a stage. Both QA and live selection use the same portrait, preview, skill details, and responsive UI.

### Entry points and control ownership

| Entry point | Responsibility |
| --- | --- |
| `Main` and the biome entry | Production menu, map selection, loading, retry, and Solo/LAN transitions |
| `Stage1QA` | Live Ancient Forest world. Future official worlds get their own biome folders |
| `ClassSkillQA` and `ClassTerrainQA` | Class practice with neutral targets or forest traversal |
| `GameTerrainQA` | Class-versus-monster practice with a selected target and AI toggle |
| `MonsterAIArena` | Regular-monster tuning with the existing Fire Mage probe and two small maps |
| `LeshenControlArena` | Direct boss controls, Fire Mage probe, and boss AI on the small maps |

The first picker migration covers Class Skill, Class Terrain, and Game Terrain QA. The fixed Fire Mage probes in Monster AI Arena and Leshen Control Arena retain their reproducible setup. Leshen's `1/2` controls switch which actor is driven within the current test. Monster selection keeps its current QA controls in this pass. The existing production Solo and LAN selection rules stay with their current owners.

## Resume the approved migration

**Current checkpoint** · All five phases are complete. Use the [live architecture map](../../architecture.md) for current owner paths and [content onboarding](../../content-onboarding.md) for the next class, monster, or stage. The [scene consolidation record](2026-12-06-scene-consolidation-and-live-parity.md) covers earlier work.

1. Work from the Godot project root. Read the [runtime instructions](../../../AGENTS.md), the relevant phase and its linked owners, and the [verification guide](../../testing-and-release.md). Check the checkout and any user changes. If there is no Git metadata, save the affected originals outside the import tree before moving or editing them.
2. Resume the first unchecked step. Check the current files before repeating a step if a prior run stopped partway. For a move, identify the old path, target, UID if present, and every caller. Search literal `res://` paths and UIDs. Inspect script-built paths, manifests, tests, and exports separately.
3. Make the phase's in-scope edits in the same batch as the caller updates. Keep live directories and instructions accurate while the migration is in progress. Complete the focused check and suite listed for that batch before moving on.
4. Update the checkpoint and append a short batch record in this plan before handing off. Record the date and phase, paths moved or changed and preserved UIDs, the completed checks and actual results, any unresolved diagnostics, and the next unchecked step. Mark only verified steps complete. When a run is interrupted, leave the actual partial state and the next safe action.
5. Continue through the approved scope when asked to resume. Ask about a new decision only when it changes that scope or prevents safe progress. Use the [content onboarding guide](../../content-onboarding.md) for new content after the owning paths are verified.

**Initial handoff record** · The user approved the five-phase plan and requested documentation for the next implementer. The project still opens `Main.tscn`, and the biome catalog still resolves the original Stage 1 paths. The practice picker and destination folders are planned work.

## Implementation order

### 1. Inventory and move scene entry points

**Owners** · [Project settings](../../../project.godot), [main flow](../../../scripts/ui/main_flow.gd), [biome catalog](../../../scripts/biome_catalog.gd), [stage entry](../../../scripts/stages/ancient_forest/stage1_entry.gd), [catalog checks](../../../scripts/content_catalog_checks.gd).

- [x] Record each moved resource's old path, destination, and Godot UID where present. Search path and UID references across scenes, scripts, manifests, tests, presets, and configuration. Check function-built paths, `FileAccess` JSON inputs, preload sites, and behavior that compares `get_script().resource_path`. Character load paths and the standalone Warrior controller have such dependencies.
- [x] Run a baseline Smoke check and the focused UI and QA launch fixtures. Snapshot only the files being changed if this folder still has no Git metadata.
- [x] Move the seven UI scenes and update their callers in one UI batch. Keep their existing scripts, node paths, input, and appearance. Use the root options fixture to verify settings. Check character selection, popups, map selection, and pause menu through their normal routes.
- [x] Move Stage1Entry and Stage1QA into a dedicated stage folder, now `scenes/stages/Stage1/`. Keep `Main.tscn` at its current boot path. Update the biome descriptor, loading inputs, and affected tests together. Verify Solo load, retry, and return to map or menu. Check rendered LAN host and guest before treating the new paths as stable.
- [x] Move the five QA entry scenes into their three folders. Keep existing fixtures under `tests/fixtures` and retain node names, input, collisions, and scene purposes for this move. Make sure all five open directly in Godot. Close all affected editor tabs before moving files on disk. Verify that the old paths are absent from the open tab list before saving or running.
- [x] Run import and validate the new paths and UIDs after each batch. Update the scene map and the launch links in the testing guide as the paths land. Leave each batch independently reversible.

#### Phase 1 batch records

- 6 December 2026, baseline. Smoke and focused character availability, map selection, options, Stage 1 menu, class switching, and monster map switching passed. The project has no Git metadata. Each move has a local temporary snapshot and a move manifest.
- 6 December 2026, UI. Moved all seven screens to the feature folders shown above and updated their runtime, root options, and test callers. Character Selection preserved scene UID `uid://b0y253j7yq5qd`; the six other scenes had no scene UID in their headers. Smoke with import, menu flow, adaptive menu, map selection, class availability, options, Stage 1 menu, and UI sounds passed. Resource warnings appeared at shutdown. The snapshot is `%TEMP%/dark-bebu-ui-l5ujtfrj`.

- 6 December 2026, stage scenes. Moved `Stage1Entry.tscn` and `Stage1QA.tscn` into a dedicated stage folder and updated their biome catalog and fixture callers. Their current folder is `scenes/stages/Stage1/`. Neither scene had a scene UID in its header. Smoke with import, Solo character selection and loading handoff, Stage 1 menu, stage camera, Gameplay, and rendered LAN passed. The snapshot is `%TEMP%/dark-bebu-stage-scenes-iwgmn816`.

- 6 December 2026, QA scenes. Moved the five QA entries as listed above. Godot resolved the preserved Class Terrain `uid://dkw5uf06h6fcd`, Game Terrain `uid://dbtsewrblguvi`, Leshen `uid://bwdchggphb2id`, and Character Selection UIDs from their new paths. Class Skill and Monster AI had no scene UID in their headers. Smoke with import, all five direct launches, class switch and terrain parity, live HUD settings, stage projectile perception, Game Terrain perception, monster map switching, and Leshen controls passed. Fixed four fixture paths assembled from scene names and checked the standalone class fixtures for projectile pass-through and dash cooldown. Game Terrain perception logged resource and RID diagnostics at shutdown after its success marker. Backups are `%TEMP%/dark-bebu-qa-scenes-urivo9yj` and `%TEMP%/dark-bebu-fixture-paths-3pa_2_ed`.

### 2. Add one shared picker for all class practice

**Owners** · [Character Selection](../../../scripts/ui/character_selection_preview.gd), [selection state](../../../scripts/ui/character_selection_state.gd), [class arena](../../../scripts/qa/characters/class_qa_arena.gd), [Game Terrain](../../../scripts/qa/combat/game_terrain_qa.gd), [character catalog](../../../scripts/character_catalog.gd).

**Implemented** · Practice uses the same preview, catalogue, availability, skill details, and cancel action as live selection. Solo Start and LAN ready still use their existing state flow. The portrait rail is bounded and scrolls independently.

- [x] Add a practice mode to the existing selector, configured before `add_child()`. Proposed contract is `configure_practice(available_indices: Array[int], starting_index: int = -1)` and a `practice_confirmed(class_id: StringName)` signal. Reuse the existing availability rules, portrait previews, skill details, and `selection_cancelled`. Label the confirmation `Play Class`. The QA host resolves the returned ID to the catalog index. Keep Solo loading and LAN ready flows on their current contracts.
- [x] Implement the portrait rail using a bounded `ScrollContainer` and `GridContainer`. Build children in `DISPLAY_ORDER` and bind each button to its class ID. Keep the preview, skill pane, and confirmation controls outside the scroll area. Use keyboard focus, touch scrolling, and a visible focus state. Test overflow through the layout component with a test-only roster larger than eight. Avoid adding placeholder classes to the production catalog.
- [x] Add the named `qa_choose_character` action using **F3** as the planned default. The source scan found no current F3 action in the game. Also expose a **Change Class** action in the QA overlay for touch. Open the picker on first entry, before spawning a player. Cancel at first entry returns to a small QA landing view with a Choose Character action. Once a player exists, reopen with their class selected. Cancel returns to the current run.
- [x] Use the shared class arena controller to own picker and actor lifetime. Gate camera, combat, and monster input while the modal is active. If using SceneTree pause in the isolated QA scene, track pause ownership and restore the prior state. Keep the picker processing, suppress always-processing background menu input, and clear held or buffered combat input when opening. Guard the initial empty arena and ignore duplicate confirmations. Disable legacy number-key class switching in the three hosts after this flow passes. Game Terrain's monster keys remain functional during play.
- [x] Keep `switch_class(index)` available to automated fixtures. Have the practice host validate fixture availability before replacing the player. Preserve position and facing, reset velocity and the actor's existing per-class state, and release old effects, HUD, and input bindings on replacement. Selecting the active class closes the picker without replacement. On invalid or missing fixtures, leave the picker available with an error message and preserve any current player. In Game Terrain, retarget the existing monster and keep its current health, AI setting, and selection.
- [x] Update [the class switch fixture](../../../tests/class_terrain_switch_test.gd) to exercise actual preview confirmation, F3 reopen, cancel before and after spawn, repeat confirmation, and monster retargeting. Add assertions for blocked background hotkeys, held aim on entry, manual pause state, and missing fixtures. Keep the responsive, availability, and popup fixtures. Run a desktop and narrow rendered pass with keyboard focus and simulated touch, plus Solo/LAN selection regressions.

#### Phase 2 batch record

- 6 December 2026. Class Skill, Class Terrain, and Game Terrain QA show the shared selector before creating the player. F3 and Menu → Change Class reopen it. The QA host handles pause ownership and combat input cleanup. Game Terrain retains the current monster and retargets it after a class changes. Moved the class hosts to `scripts/qa/characters/` and the Game Terrain host to `scripts/qa/combat/` with matching script UIDs.
- Smoke with import, practice switching, terrain parity, Game Terrain spawn and selection, HUD settings, class availability and rendered Solo handoff passed. The rendered portrait rail passed at 1584×720 and 960×540 with a test roster of twelve, keyboard focus and a simulated touch drag. Some QA fixtures log resource or RID diagnostics at shutdown. The rendered Solo handoff passed after the headless dummy renderer emitted texture errors. Gameplay and rendered LAN also passed, including live host and guest loading. Host backups are `%TEMP%/dark-bebu-practice-hosts-j_ixbin1`; picker and fixture edits have separate `%TEMP%/dark-bebu-practice-*` snapshots.

### 3. Move character ownership by class

**Owners** · [Character catalog](../../../scripts/character_catalog.gd), [actor setup](../../../scripts/characters/shared/character_action_qa.gd), [live spawn](../../../scripts/stages/ancient_forest/ancient_forest_map.gd), [fixture host](../../../scripts/qa/characters/class_qa_arena.gd).

- [x] Make actor and HUD locations explicit in the existing catalog before moving individual controllers. Keep stable class IDs and indices. Document the available QA fixture for each class in the QA host or its fixture registry. The production catalog should resolve runtime actors and UI, while the QA host resolves QA-only layouts.
- [x] Pilot Fire Mage because the live stage, class arenas, and both monster arenas use her. Move the controller to `scripts/characters/fire_mage/` and class HUD code to `scripts/ui/hud/`, updating scene UID references, preloads, path comparisons, and export imports together. Move remaining classes in dependency order after their caller tests pass. Recheck the Warrior and Rogue base classes before moving their inherited controllers.
- [x] Before adding a ninth playable class, separate single-class sprite assembly from stage-only flags. The live stage creates the selected actor from its script. QA fixtures currently inherit the eight-character lineup and expect named sprite nodes across the roster. Reuse the existing frame loader and actor setup so one class can mount with its own animation, collision, and HUD. Keep the QA host responsible for dummy targets, terrain and debug controls. Convert one fixture first and compare attack, interruption, revive, camera and teardown with the previous fixture.
- [x] Keep balance and skill readings with their existing sources while migrating folders. Put independent skills under their owning class's `skills/` directory when the skill has its own state, effect scene, or reuse boundary. Continue to use the existing shared combat and projectile helpers for cross-class mechanics. Validate catalog imports, one-class loading, Game Terrain, Fire Mage probe controls, and LAN class initialization before widening the pilot.

#### Phase 3 batch records

- 6 December 2026, catalog. Recorded explicit actor and HUD paths in the character catalog and registered fixture and terrain-setup paths in the QA hosts. Catalog validation and all eight live class initializations passed. The snapshot is `%TEMP%/dark-bebu-explicit-class-catalog-dbe14gag`.

- 6 December 2026, Fire Mage pilot. The controller and HUD moved with UIDs `uid://74ijg7qykcfu` and `uid://b1ndcgx5qq1y1`. Fire Mage's fixture assembles one sprite while keeping QA input, camera, and targets. Smoke with import, Fire skill and interruption, burn refresh, Fire walk grounding, both arenas' Fire Mage collision checks, Leshen Fireball contact, Game Terrain Fire Breath and the shared class switch fixture passed. Corrected stale test values to the existing 40×90 standing body, 14-damage Fireball, and eight-second Burning. Some fixtures logged resources at shutdown. Snapshots are `%TEMP%/dark-bebu-fire-pilot-h3ywb2nr` and the `%TEMP%/dark-bebu-fire-*` edit snapshots.

- 6 December 2026, remaining classes. Moved the shared actor assembly and frame loader, the seven remaining actor and HUD pairs, and seven terrain wrappers. The stable class indices and manifest paths continue through the catalog. Godot resolved all 23 moved script UIDs after import. Smoke, class picker, HUD settings, Game Terrain crouch parity, Fireball contact, Gameplay, and rendered LAN host/guest passed. The snapshot and complete move manifest are `%TEMP%/dark-bebu-class-actors-25wnlouc`.

### 4. Separate monster controllers from small test maps

**Owners** · [Forest monster catalog](../../../scripts/forest_monster_catalog.gd), [Monster AI Arena](../../../scripts/qa/monsters/monster_ai_arena.gd), [Leshen arena](../../../scripts/qa/monsters/leshen_control_arena.gd), [navigation guide](../../monster-reusable-navigation.md).

- [x] Move a regular monster and Leshen in separate batches. Use Mushroom Folk as the regular pilot. Preserve its catalog ID, receiving shapes, action timings, and approved resources. Leshen retains his reserved wire index and uses a boss-specific controller. Keep shared targeting and navigation in their current modules while moving the species files.
- [x] Extract the two existing layouts into `MonsterTestMap01.tscn` and `MonsterTestMap02.tscn`. Give each layout a terrain root, collision layers and one-way groups, and baseline `PlayerSpawn` and `MonsterSpawn` markers. Keep any Leshen-specific spawn offsets as explicit arena overrides. Use the existing platform route graph for each layout. Keep route points and links beside their map, preserving the current geometry, units, masks, and link data.
- [x] Let the arena host own map selection, navigation readiness, selected actor creation, debug controls, and cleanup. Both arena controllers mount the same small layouts. Map scenes expose geometry and markers without running monster AI or creating a player. Stage navigation continues to build from its own registered terrain and movement profiles.
- [x] Verify map switching, monster effects and sound cleanup, slopes, pit return, one-way platforms, and Leshen controls on both maps. Use [regular monster map switching](../../../tests/monster_arena_map_switch.gd), [Leshen control](../../../tests/leshen_control_arena.gd), and [Game Terrain selection](../../../tests/game_terrain_phase2.gd). Run the closest species fixture and the live stage contact tests after each controller move.

#### Phase 4 batch records

- 6 December 2026, Mushroom Folk. Moved its controller to `scripts/monsters/regular/mushroom_folk/` with UID `uid://d2ld71lyxgalh`, and updated the forest lineup path. Smoke with import, Mushroom approach/contact/poison, status reset, and live stage contact checks passed. The snapshot is `%TEMP%/dark-bebu-mushroom-controller-nvh20mz0`.

- 6 December 2026, Leshen. Moved manual control, boss AI, perception, and thorn projectile scripts to `scripts/monsters/bosses/leshen/` and preserved all four UIDs. Smoke with import, direct control, AI, Leshen receiving shapes and the live stage contact check passed. The snapshot is `%TEMP%/dark-bebu-leshen-controller-1iv_8c7b`.

- 6 December 2026, shared monster maps. Both arenas now mount `MonsterTestMap01.tscn` and `MonsterTestMap02.tscn`. Collision geometry, masks, platform flags, route nodes and links, and spawn positions matched the previous layouts in both hosts. Map 1 has 114 colliders and 33 route points; Map 2 has 113 colliders and 31 route points. Fixed readiness when a second map mounts before the first physics frame. Smoke with import, all-monster map switching with effect and audio teardown, map and slope traversal, Leshen routes on both maps, Game Terrain selection and class switching passed. Some fixtures log shutdown resource diagnostics. Backups are `%TEMP%/dark-bebu-monster-arena-hosts-xaumlsk2`, `%TEMP%/dark-bebu-shared-arena-maps-1hm1ox47`, and `%TEMP%/dark-bebu-arena-navigation-readiness-gtkxbb3c`.

### 5. Prepare the next official stage

**Owners** · [Biome catalog](../../../scripts/biome_catalog.gd), [map selection](../../../scripts/ui/map_selection_preview.gd), [map details](../../../scripts/stages/ancient_forest/map_details_data.gd), [progression](../../../scripts/solo_stage_progress.gd), [LAN session](../../../scripts/multiplayer/lan_session.gd).

- [x] Move the Ancient Forest encounter, world, loading resources, and scenario scripts as a biome-owned batch once its scenes have completed phase 1. Keep shared inputs and controllers accessible through existing interfaces. Keep boss and species logic in the monster folders.
- [x] Before onboarding a second playable biome, make the map rail and details follow the selected catalog descriptor. The current preview path, details, unlock checks, and some LAN selection paths default to Ancient Forest. Register preview art, entry and world paths, scenario details, loading resources, and access policy per biome. Reuse the current Main flow and add a biome entry only where its runtime rules differ.
- [x] Use a second descriptor in a test fixture to prove two maps route to different entry/world scenes and display their own rules. Keep the existing Ancient Forest progress keys readable and preserve current LAN map permissions. Add a new progression scheme only when a second stage has actual rules. New stages should reuse appropriate monster controllers and have their own terrain, spawn markers, wave roster, and boss setup.
- [x] Update [content onboarding](../../content-onboarding.md), [architecture](../../architecture.md), and [testing and release](../../testing-and-release.md) with the proven owner paths. Verify Solo and LAN route selection, locked and unlocked states, retry and quit, and production export packaging before publishing a second playable stage.

#### Phase 5 batch records

- 6 December 2026, stage ownership. Moved the Ancient Forest map, entry, loading resources, scenarios, encounter, cinematic, hints, routes, and map details data to `scripts/stages/ancient_forest/` and kept their script UIDs. Smoke with import, stage camera and Solo loading, retry and return passed. The snapshot and move manifest are `%TEMP%/dark-bebu-forest-scripts-047yahuw`.

- 6 December 2026, descriptor routing. The rail, details, scenario readings, and Solo/LAN entry lookups now use the selected biome descriptor. The second map exists in test fixtures and exercises its own preview, scenario rules, entry, world, retry, and return to selection through Main. Ancient Forest keeps its existing progress keys and host-only LAN map permissions. Smoke, Map Selection navigation and progress, LAN selection, and LAN session fixtures passed. Backups are `%TEMP%/dark-bebu-biome-descriptors-zamtw5o6`, `%TEMP%/dark-bebu-biome-routing-fixture-6fh9twjl`, and `%TEMP%/dark-bebu-biome-preview-default-p4b4tg_1`.

- 6 December 2026, final verification. Smoke with import, Gameplay, and rendered LAN host and guest passed. The UID check resolved the moved resources at their destination paths. The Android debug export reached completion and produced a signed APK. Closed its lingering console wrapper after verifying the completed package. The launcher manifest exposes the existing package, app label, and landscape setting. Verified 64 scene/script resources and their remap targets and read 21 exact packaged JSON files with Godot FileAccess after extraction. APK path `%TEMP%/dark-bebu-migration-android-fe2bc01882f14f63979b77d7727dca4f/dark-bebu-migration.apk`. Some fixtures log shutdown resource diagnostics after passing. Physical Android input and real-network play remain open release checks.

- 6 December 2026, editor tab cleanup. Godot rewrote ten migrated scenes at their former paths because the old tabs remained open. Compared the scene content and checked the old paths and UIDs for active callers. Closed the ten clean tabs, archived their resaves in `C:/Dev/ITSD85-Game/retired-scene-tab-resaves-2026-12-06`, and launched the migrated Class Skill QA with save-before-run enabled. The old paths stayed absent and the migrated scenes retained their hashes.

## Verification and rollback gates

Use the existing project runner after focused checks. Run Smoke with import after a move and Gameplay and Lan for any live stage, class actor, or selection changes. Use `-RenderedLan` for the documented Windows headless renderer issue. Inspect an Android package after moving runtime scenes, scripts, or manifest inputs. Confirm it includes the live dependencies and that `FileAccess` can read registered JSON. Physical Android touch and real-network checks are separate from Windows loopback.

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
./tools/verify-project.ps1 -Suite Smoke -Godot $godot
./tools/verify-project.ps1 -Suite Gameplay -Godot $godot
./tools/verify-project.ps1 -Suite Lan -RenderedLan -Godot $godot
```

Stop a migration batch on an unresolved resource, UID conflict, action or layout regression, changed class/species identity, older-save regression, or mismatched host/guest selection. Restore that batch's files and references together. Record actual results and shutdown diagnostics per batch. The completed [scene consolidation record](2026-12-06-scene-consolidation-and-live-parity.md) is the starting baseline.
