# Content onboarding

Adding content means wiring a playable path from selection or encounter through loading, input or AI, combat, presentation and teardown. Use one stable ID per class, monster or biome. Keep variant names and approved source revisions in the asset registry.

Resolve current owner paths from the [architecture map](architecture.md). Register each resource in its owning catalog and use that catalog from the scene. The [component migration record](superpowers/plans/2026-12-06-component-folders-and-shared-character-picker.md#resume-the-approved-migration) lists the verified path changes and rollback snapshots.

## Choose and verify assets

Read the companion workspace guidelines before importing a sprite or effect. The entry points are `character definitions/Godot Sprite Integration Guide.md` and `monster definitions/Monster AI and Combat Integration Playbook.md` under the resources workspace. On the current setup that workspace is `C:/Users/Valhaimerd/Desktop/resources`.

- Select the recorded native export and confirm its approval, path, frame size, frame order, playback and anchor. Retain its original source and review history.
- Record the chosen `res://` path, exact source path and SHA-256 in the runtime manifest. Where the destination is a transformed derivative, record the transformation and follow the associated integration guide. A raw source hash can differ from a transformed audio asset.
- Run the copy helper with a manifest and an exact runtime path for an unmodified approved export. Preview the result first. Pass `-Apply` when updating the runtime copy is intended. Keep historical copies outside runtime imports and copy inputs.

```powershell
./tools/copy-content-asset.ps1 -Manifest docs/archer-phase2-manifest.json -ResourcePath 'res://assets/ui/phase2/Archer/Kick.png'
```

## Add a class or skill

Use Archer as an example for weapon aim and Priest for a held spell. Append a stable index in the [class catalog](../scripts/character_catalog.gd) and the [base stats](../scripts/character_base_stats.gd). Change `DISPLAY_ORDER` to adjust portrait placement. Keep existing gameplay and LAN indices fixed. Add the manifest class key, homeland background, lore and fallback idle portrait crop. Register the approved portrait and square face crop under `default_portrait` in the [body manifest](character-phase1-manifest.json). [Character Selection](../scripts/ui/character_selection_preview.gd), the default Skins slot and party rows share the same [portrait control](../scripts/ui/character_portrait.gd). Check the face against the stepped edges in each frame.

Put the actor under `scripts/characters/<class_id>/` and the HUD under `scripts/ui/hud/`. Register both paths in `ACTOR_PATHS` and `HUD_PATHS` at the class's stable index. For one-class QA assembly, use Fire Mage's fixture and its `fixture_character_index`. This lets the fixture supply its own actor animation while sharing input, collision, and the arena's layout. The three class practice arenas use the shared Character Selection screen. Register any available practice fixture with the [class practice host](../scripts/qa/characters/class_qa_arena.gd) and confirm it can be selected from the preview. Add the required body animation keys and the class's phase 2 manifest. Register weapon and skill slots, input and aim details, cast phases, accepted hit and status rules, cooldown and HUD state, audio and effect cleanup. Verify interruption, movement, basic attack, downed/revive, and stage exit. Where a class uses a held attack, test hold, aim updates and reliable release from a LAN guest. [Archer manifest](archer-phase2-manifest.json) · [Priest manifest](priest-phase2-manifest.json)

Use the companion skill details guide when writing the card, Details panel, and tooltips. Add the skill’s categories, description, and applicable readings in class slot order. Match values to the active controller and use shared balance constants where available. Include the recipient, units, and any condition that changes the reading. Run the Character Selection resize fixture after updating a skill. [Skill details](../scripts/ui/character_skill_details.gd) · [Companion skill details and tooltip guide](C:/Users/Valhaimerd/Desktop/resources/docs/Layouts/SKILL-DETAILS-GUIDE.md)

## Add a monster or traversal profile

Use [Mushroom Folk](../scripts/monsters/regular/mushroom_folk/monster_mushroom_ai.gd) as the regular monster folder example. Giant Spider shows a separate movement collider, receiving hitbox and ranged attack. Register the stable species ID, base health and speed, explicit controller path, and idle/move/attack/death clips. Set `airborne_art` if the controller requires a jump clip. Keep movement limits and the profile on the controller. Add attack notes, cooldown, and lore to the map preview. Existing species indices and Leshen's reserved index 10 are part of the LAN format. The first appended regular species uses index 11 in waves and snapshots. [Forest lineup](../assets/monsters/forest_qa/lineup.json) · [Spider controller](../scripts/monster_spider_ai.gd) · [Map details](../scripts/stages/ancient_forest/map_details_data.gd)

Verify spawn protection, detection and pursuit, an accepted hit on the receiving shape, attack/telegraph timing, status behavior, sound and death teardown. For navigation, declare supported surfaces and movement limits, wait for profile preparation, then test slope, drop, temporary obstacle and unreachable-route behavior as applicable. Check guest-facing attack and status presentation with the host simulating combat. [Reusable navigation](monster-reusable-navigation.md)

For repeatable terrain tests, use the shared [small-map scenes](../scenes/qa/monsters/maps) with the arena's Fire Mage probe. Edit the pit and bridge layout and the `PlayerSpawn` and `MonsterSpawn` markers in the map scene. Verify collision and routing in both arena hosts. Leshen's controller, AI, perception, and projectile live in [his boss folder](../scripts/monsters/bosses/leshen).

Keep the bottom of the movement collider aligned with the actor's feet. When its height changes, update its local offset and verify the monster fits at multiple stage spawn anchors. Give the receiving hurtbox its own shape and placement.

## Add a biome or scenario

Use Ancient Forest's descriptor as the example. Register a stable ID, map-card labels and preview art, entry and world scenes, loading resources, scenario rules and icons, details provider, progress policy, and LAN eligibility. The entry receives the full descriptor through `configure_biome()`. In the world, register collision terrain and verify player spawns, respawns, monster anchors, wave eligibility, and boss introduction. Store stage-specific controllers and layout in the biome's folders. [Biome catalog](../scripts/biome_catalog.gd) · [Scenario rules](../scripts/stages/ancient_forest/stage1_scenarios.gd) · [Ancient Forest entry](../scripts/stages/ancient_forest/stage1_entry.gd)

The details provider exposes `describe(tier)` for wave count, monster roster, boss profile, and optional preview tint. It exposes `scenario_details(tier)` for the scenario title, lore, and effects. A progress policy supplies `is_cleared`, `highest_unlocked_tier`, `allowed_tier`, and `record_clear`. Ancient Forest's policy keeps its existing save keys. Use the [fixture descriptor](../tests/biome_descriptor_routing.gd) as an example of exercising a new entry and world through Main.

Test map details, scenario availability, load/reveal, combat HUD, clear/failure, retry and quit through the live route. Update the LAN map permission and compatibility behavior when a new biome is added to LAN. Verify the host and guest see the same map and scenario. Preview the authored lore when the wave roster changes.

## Complete verification

Run catalog validation before gameplay and LAN checks. The validator reports missing classes, duplicate IDs, invalid wave species, missing resources and mismatched approved body/skill asset hashes. Run the specific gameplay fixture for the behavior you added. Optional clips, cues and visual variants need a documented fallback when a controller can run without them. [Verification commands](testing-and-release.md)

When a released build adds content that a previous guest cannot load, update the LAN build revision and verify that the old guest receives the version mismatch message. Keep existing IDs stable across compatible releases. [LAN session](../scripts/multiplayer/lan_session.gd)
