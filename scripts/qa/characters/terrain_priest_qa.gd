extends "res://scripts/characters/priest/priest_skill_qa.gd"

const CELL := 128.0
var near_forest: Node2D
var far_forest: Sprite2D
var perception_overlay: ColorRect
var perception_rays: Image
var perception_ray_texture: ImageTexture
var perception_facing := 1
var perception_expand := 1.0
var perception_delay := 0.0
var camera_pan := Vector2.ZERO
var camera_pan_target := Vector2.ZERO
var camera_pan_active := false
var light_elapsed := 0.0
var terrain_player: CharacterBody2D

func _ready() -> void:
    super._ready()
    preload("res://scripts/terrain_environment_builder.gd").build(self)
    bind_terrain_player(body)

func bind_terrain_player(player: CharacterBody2D) -> void:
    if is_instance_valid(terrain_player) and terrain_player != player:
        var character_light := terrain_player.get_node_or_null("CharacterLight") as PointLight2D
        if character_light != null and is_instance_valid(player):
            character_light.reparent(player, false)
    terrain_player = player


func _update_camera() -> void:
    if is_instance_valid(terrain_player):
        preload("res://scripts/terrain_runtime.gd").update_camera(self, terrain_player)

func set_camera_pan(offset: Vector2, active: bool) -> void:
    preload("res://scripts/terrain_runtime.gd").set_camera_pan(self, offset, active)

func _process(delta: float) -> void:
    if is_instance_valid(terrain_player):
        preload("res://scripts/terrain_runtime.gd").process(self, terrain_player, delta)

func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    if camera_pan_active or camera_pan.length() > 0.1:
        _update_camera()
    _update_perception(delta)

func _update_perception(delta: float) -> void:
    if is_instance_valid(terrain_player):
        preload("res://scripts/terrain_perception.gd").update(self, terrain_player, facing, delta)

func _audio_class() -> String:
    return "priest"

func _make_effect(action: String) -> AnimatedSprite2D:
    var effect := super._make_effect(action)
    if not action.begins_with("barrier_"):
        preload("res://scripts/terrain_skill_light.gd").attach(effect, action, _audio_class(), self)
    return effect

func _start_barrier() -> void:
    super._start_barrier()
    if is_instance_valid(barrier_body):
        var anchor := Node2D.new()
        preload("res://scripts/terrain_skill_light.gd").attach(anchor, "barrier_field", _audio_class(), self)
        barrier_body.add_child(anchor)

func _camera_min_x() -> float:
    return -384.0

func _camera_max_x() -> float:
    return 4224.0
