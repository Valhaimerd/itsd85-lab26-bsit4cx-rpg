extends Node2D

var qa: Node2D
var arena: Node
var perception_overlay: ColorRect
var perception_rays: Image
var perception_ray_texture: ImageTexture
var perception_facing := 1
var perception_expand := 1.0
var perception_delay := 0.0
var camera_pan := Vector2.ZERO

func _ready() -> void:
    set_meta("perception_target_root", qa)
    perception_facing = qa.facing
    # Shared terrain provides solid sight and light occluders; the bridge does not.
    preload("res://scripts/terrain_environment_builder.gd").setup_perception(self, qa)
    # Projectile effects register from the actor, where this observer is nested.
    qa.set_meta("projectile_perception_observer", weakref($ProjectilePerception))

func _physics_process(delta: float) -> void:
    camera_pan = arena.camera_pan
    preload("res://scripts/terrain_perception.gd").update(self, qa.body, qa.facing, delta)

func _process(_delta: float) -> void:
    preload("res://scripts/terrain_runtime.gd").update_perception_overlay(self, qa.body, qa.get_node("Camera2D"))
