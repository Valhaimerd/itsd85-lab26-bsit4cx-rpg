extends "res://scripts/qa/characters/class_qa_arena.gd"

var light_elapsed := 0.0
var camera_pan_target := Vector2.ZERO
var camera_pan := Vector2.ZERO

func _ready() -> void:
    if OS.has_feature("mobile"):
        preload("res://scripts/terrain_environment_builder.gd").use_mobile_render_resolution(self)
    super._ready()

func _instantiate_class(index: int) -> Node2D:
    var actor := super._instantiate_class(index)
    if actor != null:
        actor.qa_camera_x_limits = Vector2(-INF, INF) if index == 0 else Vector2(-384.0, 4224.0)
        actor.qa_actor_skill_lights = true
    return actor

func _setup_active_class() -> void:
    camera_pan_target = Vector2.ZERO
    camera_pan = Vector2.ZERO
    GEOMETRY.configure_fixture(active)
    var ground := StaticBody2D.new()
    ground.name = "TerrainVisuals"
    ground.z_index = 1
    active.add_child(ground)
    GEOMETRY.add_collision(ground)
    for points in [GEOMETRY.GROUND, GEOMETRY.HILL]:
        var surface := Polygon2D.new()
        surface.polygon = PackedVector2Array(points)
        surface.color = Color(0.36, 0.43, 0.35)
        ground.add_child(surface)
    var bridge_surface: Polygon2D = active.get_node("SoftPlatform/Surface")
    bridge_surface.polygon = PackedVector2Array([Vector2(-128,-6), Vector2(128,-6), Vector2(128,6), Vector2(-128,6)])
    var second_enemy_position := Vector2(2450, 432)
    if CATALOG.IDS[selected] == &"rogue":
        var bridge := active.get_node("SoftPlatform/CollisionShape2D") as CollisionShape2D
        var bridge_top := Vector2(0, -(bridge.shape as RectangleShape2D).size.y * 0.5)
        second_enemy_position = active.to_local(bridge.to_global(bridge_top))
    for entry in [["TestEnemy", Vector2(2180, 432)], ["TestEnemy2", second_enemy_position], ["TestAlly", Vector2(1740, 432)]]:
        var target := active.get_node_or_null(entry[0]) as Node2D
        if target != null:
            target.position = entry[1]
            if "patrol_origin" in target:
                target.patrol_origin = target.global_position.x
    if CATALOG.IDS[selected] in [&"paladin", &"priest"]:
        active.living_allies[0].position = Vector2(1850, GEOMETRY.SPAWN.y)
        active.living_allies[1].position = Vector2(2236, GEOMETRY.SPAWN.y)
        active.get_node("TestEnemy").label_vertical_offset = -34.0
    var gradient := Gradient.new()
    gradient.set_color(0, Color.WHITE)
    gradient.set_color(1, Color.TRANSPARENT)
    gradient.add_point(0.20, Color(1, 1, 1, 0.78))
    gradient.add_point(0.48, Color(1, 1, 1, 0.34))
    gradient.add_point(0.75, Color(1, 1, 1, 0.09))
    var texture := GradientTexture2D.new()
    texture.width = 256
    texture.height = 256
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1.0, 0.5)
    texture.gradient = gradient
    var light := PointLight2D.new()
    light.name = "CharacterLight"
    light.texture = texture
    light.energy = 0.63
    light.texture_scale = 1.4
    light.position = Vector2(0, -42)
    light.shadow_enabled = true
    active.body.add_child(light)
    if not active.has_node("EncounterQA"):
        var encounter := preload("res://scripts/ui/warrior_encounter_qa.gd").new()
        encounter.name = "EncounterQA"
        active.add_child(encounter)
    if not active.has_node("InGameOverlayQA"):
        var menu := preload("res://scenes/ui/in_game/InGameOverlay.tscn").instantiate()
        menu.name = "InGameOverlayQA"
        active.add_child(menu)
        menu.bind_player_hud(active.get_node("SkillHUD"), active.get_node("EncounterQA"))
    var perception := preload("res://scripts/class_qa_perception.gd").new()
    perception.name = "ClassPerception"
    perception.qa = active
    perception.arena = self
    active.add_child(perception)

func set_camera_pan(offset: Vector2, is_active: bool) -> void:
    camera_pan_target = offset.limit_length(384.0) if is_active else Vector2.ZERO

func _physics_process(_delta: float) -> void:
    if not get_tree().paused and is_instance_valid(active):
        preload("res://scripts/channel_skill_lights.gd").update(active)

func _process(delta: float) -> void:
    if get_tree().paused:
        return
    camera_pan = camera_pan.lerp(camera_pan_target, 1.0 - exp(-8.0 * delta))
    if is_instance_valid(active):
        active.get_node("Camera2D").offset = camera_pan
    light_elapsed += delta
    if is_instance_valid(active) and is_instance_valid(active.body):
        var light := active.body.get_node_or_null("CharacterLight") as PointLight2D
        if light:
            light.energy = (0.42 + 0.04 * sin(light_elapsed * 2.0) + 0.012 * sin(light_elapsed * 9.0) + 0.008 * sin(light_elapsed * 15.7)) * 1.5

