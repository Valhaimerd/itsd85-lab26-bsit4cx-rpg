extends Node

signal stage_entered
signal navigation_requested(action: String)

var biome: Dictionary
var progress_path: String
var difficulty_tier: int
var world: Node

func configure_biome(descriptor: Dictionary) -> void:
    biome = descriptor

func _ready() -> void:
    world = load(biome.world_scene).instantiate()
    add_child(world)
    stage_entered.emit()
