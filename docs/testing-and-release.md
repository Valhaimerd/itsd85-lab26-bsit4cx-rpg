# Testing and release

## Tools

Use Godot **4.7.2.stable** and the matching export templates. The Windows export environment uses Temurin JDK 21, Android SDK 36, build tools 36.1.0 and the SDK platform tools. Open the Godot editor settings to configure the JDK and Android SDK. The Android preset uses Gradle and package ID `com.example.darkbeburpg`. [Android preset](../export_presets.cfg)

## Automated suites

Run in PowerShell 7 from the project root. Pass `-Godot` when the console executable is outside PATH. Start with Smoke on a clean copy. Use `-SkipImport` when the project is already imported. Each check records stdout and stderr, checks the exit and required marker, and has a timeout. The runner prints the log directory. Known exit-time resource warnings are tolerated. Unexpected script, parse and runtime errors fail the run.

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
./tools/verify-project.ps1 -Suite Smoke -Godot $godot
./tools/verify-project.ps1 -Suite Gameplay -Godot $godot
./tools/verify-project.ps1 -Suite Lan -Godot $godot
```

| Suite | Coverage |
| --- | --- |
| Smoke | Main launch, class initialization, catalog validation, character stats and skill details, a fixture-only second biome through selection, loading and retry, and copying the registered asset revision. |
| Gameplay | Class combat and balance, damage contacts, Leshen's receiving shapes, scenario and save behavior, monster perception and aggro, slope and map-edge pursuit, roaming, active-wave countdown and snapshots, wave timer defeat, wave audio and healing, arena map switching, Fire Wall and solo loading/retry. |
| Lan | Session and selection, input authority, Divine Oath on a selected guest, guest movement buffering and presentation, and an ENet host/guest run that checks loading, combat, recipient status effects, Penance absorption on both HUDs, P1 revival, slope pursuit, the wave clock and red pursuit bar, time-expired defeat, wave cues, boss music handoffs, ordinary and final clear healing, retry, result and progression. |

For a [component migration batch](superpowers/plans/2026-12-06-component-folders-and-shared-character-picker.md#verification-and-rollback-gates), run Smoke with import after a resource move. Check the affected entry points and their focused fixtures against the new paths. Run Gameplay and rendered Lan for batches that touch live stage loading, actor assembly, or shared selection. Record the commands and outcomes in the migration plan.

The ally-support loopback adds a caster, recipient and bystander to the LAN loading fixture. Start three Godot processes with `res://tests/lan_loading_readiness_test.gd` as their script and pass the same free UDP port and either `ally-paladin` or `ally-priest` after `--`. Pass `host` to the first process and `support-observer` to the third. To put the caster on the second process, also pass `caster-guest` to all three. Each process prints `LAN_ALLY_SUPPORT_OK` with its role.

The fixtures use per-process progress files when they write. The runner asks the OS for a free loopback port and waits for the host to bind before joining. The stage fixture records the lobby transition from the room signal so the guest can observe it even when the host immediately reopens the map. Navigation and network fixtures run at regular frame cadence.

If the headless renderer reports a texture-loading error during the LAN stage check, rerun the same suite with -RenderedLan. This runs the host and guest with rendering enabled while the smaller fixtures still run headless.

For an interactive playthrough, start with [Main.tscn](../scenes/Main.tscn). Open a QA scene directly with F6 to isolate a mechanic. Use [Class Terrain](../scenes/qa/characters/ClassTerrainQA.tscn) for traversal, [Game Terrain](../scenes/qa/combat/GameTerrainQA.tscn) for class-versus-monster combat, [Monster AI Arena](../scenes/qa/monsters/MonsterAIArena.tscn) for ordinary monsters, and [Leshen Control Arena](../scenes/qa/monsters/LeshenControlArena.tscn) for boss controls. The [scene entry point map](architecture.md#scene-entry-points) records which controller and fixtures each scene uses.

For changes to scene setup or switching, run the [class switch fixture](../tests/class_terrain_switch_test.gd), [Game Terrain monster perception fixture](../tests/game_terrain_monster_perception.gd), and [Leshen control fixture](../tests/leshen_control_arena.gd). The switch fixture checks picker confirmation, F3, Menu → Change Class, cancel before and after spawn, held aim cleanup, manual pause, a missing fixture, and actor handoff. In Game Terrain QA it verifies that the current monster keeps its health and AI setting while retargeting. Use Gameplay and Lan for solo entry and retry, monster arena map switching, and host and guest loading.

Run the [shared HUD settings fixture](../tests/qa_live_hud_settings.gd) for opacity, control size, and menu anchor parity across Ancient Forest and all three class arenas. The [channel light fixture](../tests/stage1_special_lights_test.gd) covers wall clipping, beam ownership, and end-of-cast cleanup. [Terrain skill lighting](../tests/terrain_light_revision_test.gd) checks the forest test terrain.

### Monster arena maps

Press **M** in Monster AI Arena or Leshen Control Arena to switch between [Map 1](../scenes/qa/monsters/maps/MonsterTestMap01.tscn) and [Map 2](../scenes/qa/monsters/maps/MonsterTestMap02.tscn). Run [map switching and teardown](../tests/monster_arena_map_switch.gd), [Map 2 bridge drop](../tests/monster_map_two_platform.gd), and [Leshen pursuit](../tests/leshen_both_maps_routes.gd) when changing a layout. The maps share a builder and have their own spawn markers.

### Character camera

The gameplay camera aims about 50 scene units above the feet of playable characters to keep the standing sprite near the vertical midpoint. Check this at spawn and after entering a hollow in Ancient Forest, after switching classes in Class Terrain and Class Skill QA, and after changing maps in Monster AI Arena. In Leshen Control Arena, switch between Fire Mage and Leshen to check framing for both sprite heights. Release a camera pan to check the return to the character.

### Class Skill QA

Open [ClassSkillQA.tscn](../scenes/qa/characters/ClassSkillQA.tscn) and press F6 in Godot. Select a portrait and press **Play Class** to enter. Press **F3** or use **Menu → Change Class** to select another class. Cancel before the first selection returns to **Choose Character**. Cancel during play resumes the current run. Game Terrain's monster keys remain 1–9, 0, and minus, with F for AI. The arena uses shared combat controllers, plain terrain, and local practice targets. Paladin and Priest each have two living allies within reach of the starting area. One stands near the main enemy dummy for testing skills that affect both enemies and allies.

| Adjustment | What to check |
| --- | --- |
| Rogue elevated targeting | Select Rogue and head left from the starting area to the one-way bridge. Drop into the pit and hold C for Shadowstep or V for Mutilate. Aim up toward the bridge dummy within 240 scene units and release. Shadowstep arrives behind the target and roots it. Mutilate dashes up, hits once, and restores 4 HP if the caster is injured. The main dummy remains on flat ground. |
| Paladin timing | Purge Heal casts in 0.3 seconds, stuns for 0.5 seconds on contact, and has a 4-second cooldown. Divine Oath casts in 0.4 seconds before the separate 0.35-second hammer fall. |
| Priest Penance | Each bolt impact deals 5 damage to eligible enemies and grants 4 base shield to eligible recipients. Check the 12-point cap per Priest per recipient and the 3-second refresh. A fourth grant can restore shield lost to damage. Later impacts in the same shield window refresh the duration. |

Run [arena terrain parity and Rogue bridge casts](../tests/class_qa_terrain_parity.gd), [class perception](../tests/class_skill_perception_test.gd), and [skill light overlap](../tests/skill_light_overlap_regression.gd) for arena coverage. The [Paladin skill fixture](../tests/paladin_phase2_skills.gd) and [Priest skill fixture](../tests/priest_phase2_qa.gd) check the shared timing, damage, and shield rules. Use the [Stage 1 knockback fixture](../tests/stage1_leshen_knockback_immunity.gd) for Troll, Golem, Moss Monster, and Leshen.

### Ancient Forest and shared UI

Open [Character Selection](../scenes/ui/character_selection/CharacterSelectionPreview.tscn) for its stand-alone preview. Use [Main](../scenes/Main.tscn) for menu and map routing and [the root options fixture](../options_preview.tscn) for settings checks.

The [biome routing fixture](../tests/biome_descriptor_routing.gd) adds a second descriptor in memory and verifies its own preview, scenario details, entry and world, retry, and return to map selection through Main.

The live Ancient Forest world is [Stage1QA.tscn](../scenes/stages/ancient_forest/Stage1QA.tscn). Open [Stage1Entry.tscn](../scenes/stages/ancient_forest/Stage1Entry.tscn) to test its selection and loading flow, or use Main to include map selection.

For Ancient Forest audio checks, verify the Music and Sound sliders independently. Forest Music loops at 30% source gain. Forest 2 loops at 20% on the Music bus through the forest and boss music transitions and stops at the stage result. Start and Growl play at 120% on Sound, one second apart. Wave End plays at source level and can finish over the clear result. The registered source files and hashes are in the [stage audio manifest](stage1-audio-assets.json). At maximum Music and Sound, the previous offline first-wave mix with Forest Music at 25% peaked at −0.07 dBFS. A physical-device listening pass remains open.

Ancient Forest status art uses the approved 16 × 16 exports for Root, Stun, Poison and Web Slow. Check the recipient's top-right strip and press-and-hold details on host and guest. Resize the game during a status hold and check that the health rows and status strip follow the safe edges. When Penance hits an ally, both LAN peers should see the recipient's gold shield segment and remaining shield points next to HP. Check that a blocked hit shrinks the shield while leaving HP intact. The [status icon manifest](stage1-status-icons-manifest.json) records the exact source and native hashes.

For Character Selection changes, use the Smoke suite’s responsive fixture. It checks the centered attribute card, the current portrait in the selected Skins slot, the two disabled future slots, and all 40 skill cards at standard, wide, compact, and inset safe-area sizes. Spot-check mixed enemy and friendly effects on Penance and Divine Oath, the cooldown start on Battle Banner, and the range limit on Throw Weapon in the rendered game. Open Details to compare the readings, check the different icons for attack speed and cast time, and resize with the panel open. Check keyboard and touch scrolling on a small view and confirm that a LAN countdown dismisses Details.

For HUD changes, run the mobile movement HUD and Stage 1 menu fixtures. Check the touch controls and information panels at landscape 20:9, 16:10, and 4:3, including an inset safe area. Check both ends of Control Size and resize while a skill is held.

## Export and device checks

1. Build to a distinct local path and keep signing credentials in the configured Godot export environment. The debug command below uses the existing preset and a temporary output file.
2. Inspect the APK with Android build tools. Check package ID, launcher label, version and icon references. The Android activity should report userLandscape (11 in the APK), which supports both landscape directions and follows the phone rotation setting. Confirm the export contains the runtime class/monster manifests and excludes retired fixtures.
3. Test a fresh install and an update from the prior build with the same package ID and signing key. Confirm progress survives the update. Play through loading, aim, dash, skill and menu controls. Rotate between landscape directions in a menu and during a stage. Check that the touch controls and HUD move away from the cutout and that a held touch is released if the layout shifts. Then check host and guest over real Wi-Fi or a hotspot. Record devices, build and outcome.

```powershell
& $godot --headless --path . --export-debug Android (Join-Path $env:TEMP 'dark-bebu-smoke.apk')
```

Loopback verifies the game flow on one machine. Device results verify Android input, platform permissions, discovery and real network conditions.

## Retired files and recovery

The pre-cleanup project snapshot is under `C:/Dev/ITSD85-Game/maintenance-baseline-2026-11-26/project`. The `retired-files` folder beside it has the map-only Stage 1 backup and its script, the obsolete Paladin walk-only comparison and its controller, and the unreferenced encounter HUD wrapper. Keep this archive outside Godot's import tree. The live Paladin controller, skill QA fixture, approved art and encounter HUD script remain available. Editor-resaved copies of the retired Stage 1 and encounter HUD scenes are stored beside the originals.

The latest retired Stage 1 copy is retired-files/scenes/Stage1QAbackup.editor-resave-2026-11-27.tscn. Its SHA-256 is C7D6A628F710AB5EE7556A8D6BD6ED1C92BA2F89E3B3120CC3E82242376205C0.

The 6 December scene cleanup is archived at `C:/Dev/ITSD85-Game/retired-scenes-2026-12-06`. Its `manifest.json` lists original project paths and SHA-256 hashes. It contains Forest Monster QA and both old preview scripts with their UIDs, the resaved Encounter HUD scene, and the duplicate Options Preview scene. Review monsters in Monster AI Arena or Game Terrain QA. The encounter HUD is instantiated from its script, and the [options regression](../tests/options_adaptive_test.gd) uses the [root options fixture](../options_preview.tscn).

For future retirements, check source references, Godot UIDs, dynamic loaders, export inputs and QA entry points. Close all affected Godot scene tabs before moving their files on disk. Godot marks tabs with missing scene files as unsaved. Save All and save-before-run can write those tabs back at their old paths. Check the open tabs and disk paths after the move. Archive needed history outside active inputs. Record the replacement and run a clean import after each batch.
