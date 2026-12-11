extends "res://scripts/qa/characters/class_qa_arena.gd"

const TERRAIN_SCRIPTS := {
    &"rogue": "res://scripts/qa/characters/terrain_rogue_qa.gd",
    &"archer": "res://scripts/qa/characters/terrain_archer_qa.gd",
    &"paladin": "res://scripts/qa/characters/terrain_paladin_qa.gd",
    &"priest": "res://scripts/qa/characters/terrain_priest_qa.gd",
    &"fire_mage": "res://scripts/qa/characters/terrain_fire_mage_qa.gd",
    &"frost_mage": "res://scripts/qa/characters/terrain_frost_mage_qa.gd",
    &"arcane_mage": "res://scripts/qa/characters/terrain_arcane_mage_qa.gd",
}

func _fixture_path(index: int) -> String:
    if index == 0:
        return "res://tests/fixtures/class_qa/WarriorTerrainFixture.tscn"
    return super._fixture_path(index)

func _instantiate_class(index: int) -> Node2D:
    if index == 0:
        return super._instantiate_class(index)
    var script_path: String = TERRAIN_SCRIPTS.get(CATALOG.IDS[index], "")
    if not ResourceLoader.exists(script_path, "Script"):
        return null
    var terrain_script := load(script_path) as Script
    if terrain_script == null:
        return null
    var actor := super._instantiate_class(index)
    if actor != null:
        actor.set_script(terrain_script)
    return actor

func _setup_active_class() -> void:
    active._update_camera()
