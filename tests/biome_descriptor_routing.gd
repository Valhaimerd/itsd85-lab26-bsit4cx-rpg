extends SceneTree

const BIOMES = preload("res://scripts/biome_catalog.gd")
const SECOND_ID := "fixture_quarry"
const ENTRY := "res://tests/fixtures/biome_descriptor_entry.tscn"
const WORLD := "res://tests/fixtures/biome_descriptor_world.tscn"
const PREVIEW := "res://assets/ui/character_selection/menu_forest_base.png"

class FixtureScenarios:
    const TIER_NAMES := ["Dry", "Flooded"]

class FixtureProgress:
    static func is_cleared(_path: String) -> bool:
        return false

    static func highest_unlocked_tier(_path: String) -> int:
        return 1

    static func allowed_tier(tier: int, _path: String) -> int:
        return clampi(tier, 0, 1)

class FixtureDetails:
    static func describe(tier: int) -> Dictionary:
        return {
            "wave_count": 1 if tier == 0 else 3,
            "monsters": [],
            "boss": {
                "name": "Fixture Guardian",
                "portrait": PREVIEW,
                "lore": "A boss profile for testing map selection.",
                "hp": 330 + tier * 100,
                "speed": 100,
                "attack": "Sweep · 10",
                "cooldown": "2 s",
            },
        }

    static func scenario_details(tier: int) -> Dictionary:
        return {"name": FixtureScenarios.TIER_NAMES[tier], "lore": "A route through the quarry.", "effects": ["Fixture rule"]}

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var main = load("res://scenes/Main.tscn").instantiate()
    var descriptors := BIOMES.ENTRIES.duplicate()
    var forest: Dictionary = descriptors[BIOMES.DEFAULT_ID]
    descriptors[SECOND_ID] = {
        "id": SECOND_ID, "section_title": "Quarry", "section_name": "QuarrySelector", "card_name": "Quarry",
        "title": "Fixture Quarry", "description": "A second map for routing tests.", "preview": PREVIEW,
        "entry_scene": ENTRY, "world_scene": WORLD,
        "scenarios": FixtureScenarios, "details": FixtureDetails, "progress": FixtureProgress,
        "loading_resources": forest.loading_resources, "scenario_icons": forest.scenario_icons.slice(0, 2),
        "lan_enabled": false,
    }
    assert(BIOMES.get_entry(SECOND_ID).is_empty())
    var forest_entry := BIOMES.create_entry(BIOMES.DEFAULT_ID, descriptors)
    assert(forest_entry.scene_file_path == forest.entry_scene and forest_entry.stage_path == forest.world_scene)
    assert(forest_entry.scene_file_path != ENTRY and forest_entry.stage_path != WORLD)
    forest_entry.free()

    main.biome_descriptors = descriptors
    main.progress_path = OS.get_environment("TEMP").path_join("biome-fixture-%d.cfg" % OS.get_process_id())
    root.add_child(main)
    current_scene = main
    main.show_map("main")
    var map = main.map
    await process_frame
    await process_frame
    var quarry := map.find_child("Quarry", true, false) as Button
    assert(quarry != null)
    assert(quarry.get_parent().get_node("StagePreview").texture.resource_path == PREVIEW)
    map.biome_scroll.scroll_vertical = 536
    await process_frame
    assert(quarry.focus_mode == Control.FOCUS_ALL)
    quarry.pressed.emit()
    assert(map.details_id == SECOND_ID and map.details_entry_scene == ENTRY)
    assert(map.details_card.get_node("MapPreview/ScenarioPreview").texture.resource_path == PREVIEW)
    assert(map.details_card.get_node("WaveCount").text == "1 wave" and map.highest_unlocked_tier == 1)
    map._snap_difficulty(1)
    assert(map.difficulty_tier == 1 and map.details_card.get_node("WaveCount").text == "3 waves")
    assert(map.details_boss.get_meta("monster_profile").hp == 430)
    map.details_card.get_node("Select").pressed.emit()
    await root.get_node("HUDTransition").finished
    assert(main.solo_stage.scene_file_path == ENTRY)
    assert(main.solo_stage.world.scene_file_path == WORLD and main.solo_stage.difficulty_tier == 1)
    main.solo_stage.navigation_requested.emit("Retry")
    await root.get_node("HUDTransition").finished
    assert(main.solo_stage.biome.id == SECOND_ID and main.solo_stage.difficulty_tier == 1)
    main.solo_stage.navigation_requested.emit("Map")
    await root.get_node("HUDTransition").finished
    assert(main.solo_stage == null and main.map.page == "selection")
    main.queue_free()
    await process_frame
    print("BIOME_DESCRIPTOR_ROUTING_OK")
    quit()
