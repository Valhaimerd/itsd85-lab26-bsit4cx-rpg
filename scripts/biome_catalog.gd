extends RefCounted

const DEFAULT_ID := "ancient_forest"
const ENTRIES := {
    DEFAULT_ID: {
        "id": DEFAULT_ID,
        "title": "Ancient Forest",
        "section_title": "Forest",
        "section_name": "ForestSelector",
        "card_name": "AncientForest",
        "description": "Ancient roots wind through a forest watched by an antlered guardian.",
        "preview": "res://assets/ui/map_selection/ancient_forest_preview.png",
        "entry_scene": "res://scenes/stages/ancient_forest/Stage1Entry.tscn",
        "world_scene": "res://scenes/stages/ancient_forest/Stage1QA.tscn",
        "scenarios": preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd"),
        "loading_resources": preload("res://scripts/stages/ancient_forest/stage1_loading_resources.gd"),
        "details": preload("res://scripts/stages/ancient_forest/map_details_data.gd"),
        "scenario_icons": [
            preload("res://assets/ui/map_selection/details/RENDERED_MAP_SCENARIO_DIM_ICON_V1.png"),
            preload("res://assets/ui/map_selection/details/RENDERED_MAP_SCENARIO_DARK_ICON_V1.png"),
            preload("res://assets/ui/map_selection/details/RENDERED_MAP_SCENARIO_PITCH_BLACK_ICON_V1.png"),
        ],
        "progress": preload("res://scripts/solo_stage_progress.gd"),
        "lan_enabled": true,
    },
}

static func get_entry(id: String, entries: Dictionary = ENTRIES) -> Dictionary:
    return entries.get(id, {})

static func describe(biome: Dictionary, tier: int = 0) -> Dictionary:
    var details := biome.duplicate()
    if biome.has("details"):
        details.merge(biome.details.describe(tier), true)
    return details

static func create_entry(id: String, entries: Dictionary = ENTRIES) -> Node:
    var biome := get_entry(id, entries)
    if biome.is_empty():
        return null
    var scene := load(biome.entry_scene) as PackedScene
    if scene == null:
        return null
    var entry := scene.instantiate()
    entry.configure_biome(biome)
    return entry
