# Runtime architecture and file map

The tables below describe the live project. The [component migration record](superpowers/plans/2026-12-06-component-folders-and-shared-character-picker.md#resume-the-approved-migration) records the completed batches and verification. Update this map when ownership or resource paths change.

## File map

| Location | Contents |
| --- | --- |
| project.godot and export_presets.cfg | Main scene, autoloads, input, rendering, and export configuration. |
| scenes/ | `Main.tscn` boots the game. `stages/ancient_forest/` holds the official stage entry and world. `ui/` groups screens by feature. `qa/` groups the character, combat, and monster arenas. |
| scripts/ | Catalogs, combat, traversal, and shared runtime helpers. |
| scripts/stages/ancient_forest/ | Ancient Forest world, entry, loading, scenario and encounter rules, map details, routes, hints, and cinematics. |
| scripts/characters/ | One folder per class for the live actor. `shared/` holds actor assembly and frame loading. |
| scripts/qa/characters/ and scripts/qa/combat/ | Class practice hosts, terrain wrappers, and class-versus-monster setup. |
| scripts/qa/monsters/ | Monster and Leshen arena hosts, player probe, and shared map builder. |
| scripts/monsters/ | Mushroom Folk's species controller and Leshen's boss-specific controllers. The catalog records the other regular controller paths. |
| scripts/ui/ | Menu and selection flow, view state, skill details, and presentation. `hud/` contains class skill HUDs. |
| scripts/multiplayer/ | LAN room and match protocols, input handling, snapshots, guest interpolation and effect presentation. |
| assets/ | Registered runtime art, audio, and data. Approved high-resolution sources and design records live in the companion asset workspace. |
| docs/ | Current maintenance guides and runtime JSON manifests. docs/superpowers/ records dated decisions and implementation history. |
| tests/ and tests/fixtures/ | Headless and visual checks, fixture scenes and test data. |
| tools/ | Verification and registered-asset maintenance scripts. |
| .godot/ and android/ | Local editor/import cache and Android build workspace. [Export settings and verification](testing-and-release.md) |

## Play flow

`Main.tscn` mounts the menu and map selection. The biome catalog supplies map-card art, scenario details, progress policy, loading resources, and the entry and world scenes. Solo and LAN route through the selected descriptor and mount its entry scene. The entry scene preloads terrain and registered class resources, builds the stage with presentation hidden, waits for navigation and party readiness, then reveals the stage and begins the encounter. Retry and stage exits release the entry and its active resources. [Main flow](../scripts/ui/main_flow.gd) · [Biome catalog](../scripts/biome_catalog.gd) · [Stage entry](../scripts/stages/ancient_forest/stage1_entry.gd)

| Concern | Owner |
| --- | --- |
| Playable IDs, stable class indices, actor and HUD paths, skill preview names | [Character catalog](../scripts/character_catalog.gd) |
| Character Selection and skill inspection | [Selection scene](../scenes/ui/character_selection/CharacterSelectionPreview.tscn), [selection view](../scripts/ui/character_selection_preview.gd), [selection state](../scripts/ui/character_selection_state.gd), and [skill detail data](../scripts/ui/character_skill_details.gd). Compact cards and their Details panel share the same readings and [stat icons](../scripts/ui/combat_stat_icon.gd). |
| HP, movement and base damage values | [Character base stats](../scripts/character_base_stats.gd) |
| Body animation and per-class effects, icons and sound inputs | [Character manifest](character-phase1-manifest.json) and the class manifests beside it. These are runtime files. |
| Class controllers, aim and action phases | Each class's `*_skill_qa.gd` controller lives under `scripts/characters/<class_id>/` and is used in the live stage. [Character frame loader](../scripts/characters/shared/character_frame_loader.gd) handles the shared atlas assembly. |
| Formations, terrain and class spawn | [Ancient Forest world](../scripts/stages/ancient_forest/ancient_forest_map.gd) |
| Ordinary monster spawn and presentation | [Forest monster catalog](../scripts/forest_monster_catalog.gd) supplies base health and speed and selects the controller and assets from the [lineup](../assets/monsters/forest_qa/lineup.json). Stage and arena both call the factory. |
| Regular monster targeting and boss perception | [Regular monster controller](../scripts/monster_wolf_ai.gd) owns roaming, threat and attack commitment. [Shared targeting](../scripts/monster_targeting.gd) owns actor eligibility and stable tie ordering. [Leshen AI](../scripts/monsters/bosses/leshen/leshen_boss_ai.gd) applies its own sight, memory and attack rules. |
| Terrain graph and profile readiness | [Navigation map](../scripts/monster_navigation_map.gd), [navigator](../scripts/monster_navigator.gd) and [navigation guide](monster-reusable-navigation.md) |
| Playable footstep and action sound | [Shared action audio](../scripts/warrior_qa_audio.gd) plays class-manifest cues with camera distance falloff and a 0.70 footstep multiplier. |
| Attack contacts and status | [Hurtbox geometry](../scripts/combat_hurtbox.gd), [projectile targets](../scripts/projectile_enemy_target.gd), and [status controller](../scripts/status_controller.gd) |
| Waves, spawn limits, Leshen scaling and preview | [Scenario rules](../scripts/stages/ancient_forest/stage1_scenarios.gd) fill in missing darkness values from the selected tier when the [map](../scripts/stages/ancient_forest/ancient_forest_map.gd) resolves its rules. The [encounter](../scripts/stages/ancient_forest/stage1_encounter.gd) owns the shared wave timers, pursuit cadence, and clear healing. [Map details](../scripts/stages/ancient_forest/map_details_data.gd) show enemy types, wave totals, Leshen stats, and perception. |
| Ancient Forest perception and lighting | [Scenario rules](../scripts/stages/ancient_forest/stage1_scenarios.gd) configure 140° / 134° / 128° forward sight. [Shared perception lighting](../scripts/shared_perception_lighting.gd) keeps the Dim baseline within perception and reduces outside brightness by 0% / 40% / 90% on the world canvas. |
| Active-wave timers and pursuit | The [encounter](../scripts/stages/ancient_forest/stage1_encounter.gd) runs the 4-minute regular-wave and 16-minute final-wave clocks, plus the separate 30-second pursuit clock and sampled party positions. Expiry sends the existing defeated result to solo or LAN. [Monster navigation](../scripts/monster_navigator.gd) routes toward the samples. The [encounter HUD](../scripts/ui/warrior_encounter_qa.gd) displays both timers and the red pursuit state. The [cinematic controller](../scripts/stages/ancient_forest/stage1_cinematic.gd) plays Wave Start and Wave End through a limited wave cue bus. Wave Growl plays at source gain through SFX. [LAN match](../scripts/multiplayer/lan_match.gd) replicates presentation. |
| Party health, absorption and status presentation | Host class controllers apply effects. [LAN match](../scripts/multiplayer/lan_match.gd) carries authoritative state. [Status definitions](../scripts/player_status_icons.gd) and [party status HUD](../scripts/ui/party_status_display.gd) display it. |
| Solo progression and LAN host clear writes | [Solo stage progress](../scripts/solo_stage_progress.gd). The current save keys and numeric scenario tiers remain compatibility contracts. |
| Discovery, lobby, host map permissions, character selection, and party readiness | [LAN session](../scripts/multiplayer/lan_session.gd) |
| Authoritative stage simulation and guest presentation | [LAN match](../scripts/multiplayer/lan_match.gd) owns RPCs, input, actor state and replicated effect lifetime. [Guest pose buffering](../scripts/multiplayer/lan_actor_pose_buffer.gd) smooths ordinary movement and resets its samples on a teleport revision. [LAN effect presentation](../scripts/multiplayer/lan_effect_presentation.gd) applies received visuals. |

## Scene entry points

| Scene | Responsibility and dependencies |
| --- | --- |
| [Main.tscn](../scenes/Main.tscn) | Project startup and menu flow. Solo and LAN use the biome catalog to create the selected stage entry. |
| [Stage1Entry.tscn](../scenes/stages/ancient_forest/Stage1Entry.tscn) | Ancient Forest class selection, loading, encounter startup, results, and retry. Loads the world registered in the biome catalog. |
| [Stage1QA.tscn](../scenes/stages/ancient_forest/Stage1QA.tscn) | Live Ancient Forest world, terrain, lighting, and player spawning. Builds players and HUDs from the class catalog's scripts. |
| [ClassSkillQA.tscn](../scenes/qa/characters/ClassSkillQA.tscn) | Neutral dummy practice with skill fixtures, aiming, perception, and skill lights. Uses the shared QA terrain geometry for collision. |
| [ClassTerrainQA.tscn](../scenes/qa/characters/ClassTerrainQA.tscn) | Class tests on textured forest terrain. Loads the Warrior terrain fixture or mounts another class fixture with its terrain wrapper. |
| [GameTerrainQA.tscn](../scenes/qa/combat/GameTerrainQA.tscn) | Class-versus-monster arena. Inherits the Class Terrain QA controller and adds monster selection, navigation, and combat setup. |
| [MonsterAIArena.tscn](../scenes/qa/monsters/MonsterAIArena.tscn) | Regular monster AI and navigation tests on two authored maps. Builds monsters from the monster catalog and loads the Fire Mage fixture. |
| [LeshenControlArena.tscn](../scenes/qa/monsters/LeshenControlArena.tscn) | Boss controls and combat tests. Inherits the Monster AI Arena host and mounts the same test maps with a dedicated Leshen and Fire Mage setup. |

The [shared class arena controller](../scripts/qa/characters/class_qa_arena.gd) opens the shared picker before mounting an actor. F3 or Menu → Change Class opens it again. The host pauses combat and preserves position and facing on a class change. The [Game Terrain host](../scripts/qa/combat/game_terrain_qa.gd) retains the selected monster, health, and AI setting while retargeting. Class Skill QA sets its actors' camera limits and enables actor-owned effect lights. Class Terrain QA uses its terrain wrappers for camera and lighting. The two arenas share collision through [QA terrain geometry](../scripts/qa_terrain_geometry.gd).

The [in-game overlay](../scripts/ui/in_game_overlay.gd) binds HUD opacity, control size, and launcher placement in Ancient Forest and the class arenas. [Channel skill lights](../scripts/channel_skill_lights.gd) supplies the Fire Breath and Arcane Beam sampling and cleanup used by the live stage and class QA. The stage and arenas supply their own terrain and ambient lighting. QA entry points are listed in test order below the live flow. The [testing guide](testing-and-release.md#retired-files-and-recovery) records the retired scene wrappers.

Class fixtures under [tests/fixtures/class_qa](../tests/fixtures/class_qa) reuse Warrior or Rogue arena nodes. Fire Mage's fixture mounts only her own sprite through [shared actor assembly](../scripts/characters/shared/character_action_qa.gd). Check both class arenas and the fixed Fire Mage probes when changing inherited fixture nodes. Live actors are created through the [character catalog](../scripts/character_catalog.gd) by the [world controller](../scripts/stages/ancient_forest/ancient_forest_map.gd).

The monster QA hosts mount [Map 1](../scenes/qa/monsters/maps/MonsterTestMap01.tscn) and [Map 2](../scenes/qa/monsters/maps/MonsterTestMap02.tscn). The map scenes hold the layout configuration and spawn markers. Their [shared builder](../scripts/qa/monsters/monster_test_map.gd) creates collision, one-way ledges, and platform routes. The arena hosts own actor spawning, map switching, navigation readiness, input, and cleanup.

## Resource ownership

Use the catalogs and manifest paths when resolving live resources. Character Selection and the default Skins slot share the body manifest’s `default_portrait` texture, with the idle crop as a fallback. Party portraits read the selected idle sheets. `CharacterIdleLineup.tscn` remains a shared QA scene under `assets/characters/`. A QA suffix can still identify a live controller or scene such as `Stage1QA.tscn`. Check paths, UIDs and dynamic references before moving it. The Android preset explicitly includes JSON loaded through `FileAccess`. [Android preset](../export_presets.cfg)

Standalone fixtures remain documented under [testing and release](testing-and-release.md). Historical plans describe decisions at the time they were written. The [November maintenance plan](superpowers/plans/2026-11-26-codebase-maintenance-and-content-onboarding.md) records the earlier archive and catalog work.
