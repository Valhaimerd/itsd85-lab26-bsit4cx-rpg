# Codebase maintenance and content onboarding plan

**Status** Implemented. Physical device verification pending.  
**Target** Dark Bebu RPG on Godot 4.7.2

Make a clean copy of the game runnable, testable and exportable from documented steps. Give maintainers one place to register each type of content and a checklist that catches missing integrations. Start with the existing eight classes, ten regular forest monsters, Leshen and Ancient Forest as compatibility fixtures. Keep the current gameplay balance, asset approvals, save format and LAN behavior as acceptance criteria for the cleanup.

## What the audit found

| Finding | Effect on future work |
| --- | --- |
| Character selection, the stage factory, the animation lineup and LAN repeat the eight-class order. LAN feeds a class index to the stage factory. | Adding or reordering a class can select one portrait and spawn another class, including on a guest. |
| Live selection loads `res://tests/fixtures/class_qa/CharacterIdleLineup.tscn`. Runtime loading also reads character manifest JSON under `docs/`, which the Android preset explicitly includes. | A folder cleanup can break the menu, stage loading or the packaged game even when the Godot editor still opens. |
| The Godot project contains backup scenes and standalone QA scenes alongside live content. The companion asset workspace also retains multiple revisions of some assets. | A lookup or copy step that selects by filename or folder order can pick an older revision. |
| Stage monsters use the arena factory. Scenario waves store numeric species references tied to the forest lineup. | Reordering a QA lineup can change the monsters in live waves. |
| Archer, Paladin, Fire Mage and Priest inherit the Rogue controller. Frost and Arcane inherit Priest. | A shared fix can change unrelated classes. A new class can inherit behavior it never declared. |
| Stage geometry, presentation, encounters and party creation are split across files, but several still assume Ancient Forest. | A second biome might run its terrain while silently retaining Forest spawn points, progression or boss behavior. |
| The live project and the asset source workspace have no Git baseline. Existing QA scripts include both runnable tests and helpers. | A clean rebuild, safe rollback and repeatable verification need explicit setup. |

Existing owners to build around include [character base stats](../../../scripts/character_base_stats.gd), [scenario rules](../../../scripts/stage1_scenarios.gd), [solo progress](../../../scripts/solo_stage_progress.gd), [LAN session](../../../scripts/multiplayer/lan_session.gd), [combat hurtboxes](../../../scripts/combat_hurtbox.gd), [projectile targeting](../../../scripts/projectile_enemy_target.gd), [statuses](../../../scripts/status_controller.gd), and the [terrain navigation guide](../../monster-reusable-navigation.md).

## 1. Establish a reproducible baseline

- [x] Before implementation, back up the active project and record the external asset workspace and approved asset sources. Recommend a local Git baseline after reviewing ignore rules and checking for signing keys, generated imports, export outputs and secrets. Identify any maintained Android template overrides before deciding what to track. If Git is deferred, retain a timestamped snapshot and a source manifest for rollback.
- [x] Record the known-good Godot version, matching export templates, and the Java/Android SDK versions actually used. Document any required editor addon, Android build input and import step. Reproduce setup in a clean copy with no inherited `.godot` cache.
- [x] Add one PowerShell runner, proposed as `tools/verify-project.ps1`, that takes an explicit Godot executable or resolves it from PATH. Give it three suites with bounded timeouts and logs per fixture. Pass only when the relevant completion marker is present, the exit code is correct, and the log has no unexpected parse, assertion or runtime error. Record known shutdown warnings separately with their fixture and follow-up.
- [x] Use temporary progress paths for tests and isolate LAN processes and ports. Wait for signal or state readiness in navigation and LAN fixtures. Use real-time physics for asynchronous tests until each is proven safe to accelerate.
- [x] Capture the baseline before moving code. Document current failures and their repro commands. Record a screen or screenshot checkpoint for the staged reveal, the current combat HUD and host/guest readiness if needed to compare later changes.

| Suite | First fixtures or checks |
| --- | --- |
| Smoke | Clean Godot import, load `Main.tscn`, validate content declarations and initialize all eight stage classes. Start with [class initialization](../../../tests/stage1_class_initialization_test.gd). |
| Gameplay | [Monster skill contacts](../../../tests/stage1_monster_skill_contacts.gd), [Leshen hurtboxes](../../../tests/stage1_leshen_skill_hurtboxes.gd), [class combat](../../../tests/stage1_class_combat_test.gd), [slope combat](../../../tests/stage1_slope_combat_test.gd), and [Fire Wall collision](../../../tests/firewall_enemy_collision.gd). Add existing status, scenario, save and stage-exit coverage after confirming its entry points. |
| LAN | [Authority](../../../tests/lan_match_authority_test.gd) and [two-process loading readiness](../../../tests/lan_loading_readiness_test.gd). Verify loading, replication, results, retry, disconnect and host progress. |
| Release checks | Launch the build on Windows, export and inspect the APK, and exercise Android touch controls and real Wi-Fi or hotspot play. Record device and build details separately from headless results. |

Planning spot checks used Godot 4.7.2. All eight class controllers initialized and the monster contact fixture passed 132 projectile checks across 11 enemies. The full baseline, exports and physical device checks are deliverables of this plan.

Acceptance is a clean-copy run with repeatable fixtures, documented baseline issues and a recoverable starting point.

## 2. Write the maintainer documentation

- [x] Create a root `README.md` for setup, the main scene, desktop run, verification commands and links to deeper guides.
- [x] Create `docs/architecture.md` with the live path from menu to loading to stage, the class and enemy creation paths, combat and navigation owners, and the boundary between host simulation and guest presentation. Classify production dependencies, QA fixtures and archived prototypes.
- [x] Create `docs/content-onboarding.md` with the checklist below, one worked example per content type and links to the owning source files. Cross-link the source workspace's `Godot Sprite Integration Guide.md` and `Monster AI and Combat Integration Playbook.md`. Record how approved sources, registries and runtime copies are identified. Use machine-local paths only in setup notes and keep project assets usable from a clean copy.
- [x] Create `docs/testing-and-release.md` for the actual runner commands, expected results, isolated saves, Windows and Android exports, APK launcher identity and update checks, and LAN verification. Document where signing configuration comes from without recording secrets.
- [x] Review the existing transfer guides and dated plans for claims that read as current. Link superseded guidance to the live owner. Keep prototypes and decisions as history, including the archived WAN work. Derive preview stats, rosters and wave totals from the same data used in gameplay. Keep narrative lore authored and review it whenever the runtime roster, boss or scenario premise changes.
- [x] Put a short maintenance rule in the existing project instructions. When a change adds a content requirement, changes a command or moves an owner, update the matching guide and verification in the same change.

### Onboarding checklist

| Addition | Required wiring and coverage |
| --- | --- |
| Character | Stable class ID and presentation order, base stats, actor factory, unlock and selection rules if applicable, preview and HUD data, approved asset manifest, idle and action animations, controls and aim, basic attack, declared skills and passives, cooldowns and interrupt rules, audio and effect cleanup. Verify spawn and first-frame UI in solo and LAN, local control on a guest, party UI, and another peer seeing attacks, effects and life state. |
| Skill or passive | Input and aim rules, cast/active/recovery lifecycle, dash or other cancel handling where applicable, cooldown and HUD timing, damage/healing/status, collision and terrain interaction, effect/audio cleanup on interrupt or exit, and LAN authority and presentation. Verify accepted hit values and protected, dead or invalid targets where relevant. |
| Monster or boss | Stable species ID, stats and preview, scenario eligibility, factory, movement collision and separate receiving hurtbox, detection/targeting, attacks/statuses, approved animation and sound, spawn protection, death/despawn, drops where enabled, and replication. Verify damage against the real shape, player detection and pursuit, boss phases where present, and encounter completion. |
| AI or traversal profile | Declare supported surfaces, slopes, gaps, drops and obstacle behavior. Define who builds the navigation profile, when it is ready, how a route is followed or abandoned, and what happens when pursuit stalls. Exercise near/far detection, one-way platforms and temporary Fire Wall where applicable. Verify authority and facing on guests. |
| Biome or scenario | Stable key and unlock, selection art and description, tilemap/collision and verified navigation registration, spawn and recovery positions, waves/roster/caps/boss, perception and ambient rules, loading and reveal, victory/failure/retry/quit, save behavior and export resources. Verify the same descriptor drives preview and both solo and LAN stage creation. |

For each row, the guide should identify the runtime owner, the content file to edit, how to test it, and which items are optional for that content. A required omission should report the content ID and the missing capability or file.

## 3. Consolidate registrations and protect packaged dependencies

- [x] Define one ordered class catalog with stable IDs, display metadata and the references needed to resolve each actor and preview. Keep stat values in the existing stats owner. Wire selection, stage creation, loading and QA discovery to the catalog. Keep the current numeric mappings at the LAN boundary and verify all eight, including a guest selection. Make changing visible order safe without changing what an existing LAN index means.
- [x] Reuse the forest lineup as a starting point for the monster catalog. Let runtime spawning, scenario validation and previews resolve the same species IDs. Preserve the existing wave-to-species mappings before allowing reorder or expansion. Keep scenario choices, wave arrays, boss scaling and live caps in the scenario rules owner.
- [x] Audit `preload`, dynamic `load`, `FileAccess`, scene dependencies and Android include filters before moves. Give live character previews a production resource that QA can also use. Route runtime manifest reads through a shared loader for paths with the same format. Keep existing paths until every consumer and the export preset can move together. Verify imported resource IDs and JSON availability in the packaged game before trimming any shipped folder.
- [x] Add a headless validation pass on the real catalogs. Check duplicate IDs, valid scenario references, and required actor, preview and animation resources. Validate enabled skills against their required assets and registered handlers. Keep optional audio or visual variants optional when the content declares a supported fallback.
- [x] Add save and LAN compatibility coverage for this migration. Preserve existing scenario enum values and progress keys, unlock order and host-only LAN clear writes. Preserve current LAN wire mappings, build/protocol compatibility and seat assignments.

Acceptance is that menu selection, stage creation, preview details, and LAN actors resolve the same registered content. The validation pass names the exact ID and broken reference when a required resource is removed.

## 4. Extract shared behavior in small changes

- [x] **Classes and skills.** Trace what the Rogue and Priest controllers supply to derived classes. Move confirmed shared behavior such as targeting or action cleanup into existing shared owners or a small common component, then switch one caller at a time. Keep skill damage, timings, hit geometry and class-specific overrides in place. Cover dash interrupts, ongoing effects and stage exit before moving lifecycle code.
- [x] **Monsters and AI.** Move stage spawning and QA spawning onto the same production factory API. Reuse current hurtbox, status and navigation code. Keep species-specific attack and movement decisions with the species. Verify spawn protection, physical movement collision, hit acceptance and death cleanup. Run the same checks with Leshen's distinct receiving shape and boss phases.
- [x] **Biomes and encounters.** Add a small biome catalog entry for Ancient Forest that identifies its stage scene, scenario rules and presentation. Separate terrain and world preparation from encounter timing and session state. Extract shared stage services only as the rehearsal needs them. Keep spawn/respawn placement, scenario unlocks, boss intro and stage shutdown covered.
- [x] **LAN match.** Keep the current transport and lobby owner. Pull local presentation concerns such as guest effect construction or encounter panel rendering out of the match controller when a tested boundary exists. Preserve message layout, authority checks, entity identity, timing and teardown. Run host and guest fixtures before and after each extraction.
- [x] Review each slice with the owner map and relevant suites. Rename or remove a QA-named production dependency only after its references are accounted for. Make deletions, asset moves and protocol changes visible in individual reviewable changes.

Order work by risk. First fix shared IDs and dependencies, then extract the smallest behavior needed to make onboarding reliable. Leave a stable adapter in place where removing it would add migration risk without simplifying extensions.

## 5. Retire unused files and old copies

- [x] Inventory superseded scenes, scripts, assets and manifest entries in the Godot project and in the companion resources workspace. Check Godot paths and UIDs, indirect scene dependencies, dynamic loads, editor and QA entry points, asset registries, copy or export inputs, and documented recovery uses. Record the active replacement and the evidence for retiring each candidate.
- [x] Review `Paladin.tscn`, `PaladinTestQA.tscn`, `EncounterHUDQA.tscn` and `Stage1QAbackup.tscn`. The Paladin pair forms an older walk-only comparison. Current Paladin QA uses its class skill fixture. The map-only backup retains recovery value. The eight retired files and their recovery location are recorded in [testing and release](../../testing-and-release.md).
- [x] Point each active catalog or manifest entry at the exact selected file. Replace ambiguous filename or folder-order lookups wherever the audit finds them. Remove stale entries from active lookup and copy inputs. Preserve required approved originals and revision history outside active lookup paths, with their provenance and original bytes intact.
- [x] Remove confirmed unused files from the live Godot project and active resource folders in small batches backed by the baseline snapshot or history. Archive obsolete copies that have a documented historical or recovery use outside Godot's import tree and asset copy inputs. Update references and documentation in the same batch. Run a fresh import, the affected gameplay or QA path, and an Android export smoke check for removed packaged resources.

Acceptance is one explicitly registered active file per content role, a clean import with no broken dependencies, and no retired copy in the active asset inputs or exported package.

## 6. Rehearse onboarding and run release checks

- [x] In an isolated fixture, follow the new guide to register one test class using approved existing assets, one test monster with its own hurtbox and movement profile, and one small biome with a slope and one-way platform. Exercise the real selection, load and spawn paths, including solo and host/guest. Keep rehearsal entries out of the shipping roster.
- [x] Deliberately omit a required manifest or actor reference, duplicate a content ID and supply an invalid species reference. Confirm validation fails with an actionable message. Restore the inputs and verify the same commands pass.
- [x] Verify that a retired revision placed next to its replacement in an isolated asset copy cannot be selected by the copy step or loaded in the game. Check the resolved path and, where revisions share a filename, compare the loaded asset with the registered approved file.
- [x] Run the Windows stage fixture with rendering active and verify loading, wave presentation, results and retry. Run the supported LAN flow and verify the guest sees the assigned class, effects and result.
- [ ] Check launch, touch controls, update behavior and LAN on physical Android devices over Wi-Fi or hotspot.
- [x] Review the owner guides and rehearse content onboarding from a clean copy. Record the results and remaining release checks.

The cleanup is complete when a maintainer can add each rehearsal entry through documented production extension points, the validator catches skipped required wiring, and the existing solo and LAN paths pass their regression checks.

## Implementation record

- The rollback point is the timestamped project snapshot described in [testing and release](../../testing-and-release.md). The eight retired files remain recoverable outside the project. The source asset inventory records SHA-256 hashes for 70 registry and JSON files.
- The disposable rehearsal appended one class, added one regular monster after Leshen's reserved wire index, and loaded a biome fixture with a slope and one-way platform. Solo and both LAN peers reached the stage and loaded the new content. The rehearsal prompted fixes to the party HUD class limit and the onboarding guidance for collider offsets.
- The smoke suite validates current catalog references, loaded preview paths and the exact registered asset copy with a same-named retired file present. Gameplay and LAN suites exercise current combat, scenario/save behavior, pathing, loading, host authority, effects and retry.
- The Windows OpenGL stage fixture passed loading, encounter and retry. The signed debug APK passed metadata and archive checks for the Dark Bebu RPG label, launcher icon resources, required manifests and retirement exclusions.
- Physical Android install, update, touch input and real Wi-Fi or hotspot checks still need a connected device.
