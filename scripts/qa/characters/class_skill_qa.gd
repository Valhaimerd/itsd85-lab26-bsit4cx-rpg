extends "res://scripts/qa/characters/class_qa_arena.gd"

const CELL := preload("res://scripts/characters/shared/character_action_qa.gd").TERRAIN_TILE_SIZE
const GROUND_Y := GEOMETRY.SPAWN.y
const PRACTICE_LEFT := 18 * CELL
const PRACTICE_RIGHT := PRACTICE_LEFT + 4 * CELL
const LOWER_Y := GROUND_Y + CELL
const PIT_FLOOR_Y := LOWER_Y + CELL
const PRACTICE_GROUND := GEOMETRY.GROUND_WEST + [
    Vector2(PRACTICE_LEFT, GROUND_Y), Vector2(PRACTICE_LEFT, PIT_FLOOR_Y),
    Vector2(PRACTICE_RIGHT, PIT_FLOOR_Y), Vector2(PRACTICE_RIGHT, GROUND_Y),
] + GEOMETRY.GROUND_EDGE
const ENEMY_FIXTURES := {
    "TestEnemy": {"feet": Vector2(2180, GROUND_Y), "label": "GROUND TARGET"},
    "TestEnemy2": {"feet": Vector2(768, GROUND_Y), "label": "BRIDGE TARGET"},
    "UpperPlatformEnemy": {"feet": Vector2(PRACTICE_LEFT + CELL, GROUND_Y), "label": "UPPER TARGET"},
    "LowerPlatformEnemy": {"feet": Vector2(PRACTICE_RIGHT - CELL, LOWER_Y), "label": "LOWER TARGET B"},
    "LowerPlatformEnemy2": {"feet": Vector2(PRACTICE_LEFT + 1.5 * CELL, LOWER_Y), "label": "LOWER TARGET A"},
}
const ENEMY_DUMMY = preload("res://scripts/rogue_test_enemy.gd")
const ALLY_DUMMY = preload("res://scripts/paladin_test_living_ally.gd")
const ALLY_HIT := 20.0

var light_elapsed := 0.0
var camera_pan_target := Vector2.ZERO
var camera_pan := Vector2.ZERO
var practice_enemies: Array[Node2D] = []
var practice_allies: Array[Node2D] = []

func _ready() -> void:
    if OS.has_feature("mobile"):
        preload("res://scripts/terrain_environment_builder.gd").use_mobile_render_resolution(self)
    super._ready()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if is_instance_valid(active) and not get_tree().paused:
            match event.physical_keycode:
                KEY_MINUS:
                    get_viewport().set_input_as_handled()
                    for ally in practice_allies:
                        if CATALOG.IDS[selected] == &"priest":
                            active.damage_recipient(ally, ALLY_HIT)
                        else:
                            ally.receive_test_damage(ALLY_HIT)
                KEY_EQUAL:
                    get_viewport().set_input_as_handled()
                    for ally in practice_allies:
                        ally.reset_fixture()
                KEY_R:
                    for enemy in practice_enemies:
                        enemy.position = ENEMY_FIXTURES[String(enemy.name)].feet
                        enemy.reset_fixture()
                    for ally in practice_allies:
                        ally.reset_fixture()
    super._input(event)

func _instantiate_class(index: int) -> Node2D:
    var actor := super._instantiate_class(index)
    if actor != null:
        actor.qa_camera_x_limits = Vector2(-INF, INF) if index == 0 else Vector2(-384.0, 4224.0)
        actor.camera_max_y = PIT_FLOOR_Y - 50.0
        actor.qa_actor_skill_lights = true
        actor.qa_use_skill_arena_shortcuts = true
    return actor

func _setup_active_class() -> void:
    camera_pan_target = Vector2.ZERO
    camera_pan = Vector2.ZERO
    GEOMETRY.configure_fixture(active)
    var ground := StaticBody2D.new()
    ground.name = "TerrainVisuals"
    ground.z_index = 1
    active.add_child(ground)
    var solid_polygons := [PRACTICE_GROUND, GEOMETRY.HILL]
    GEOMETRY.add_collision(ground, solid_polygons)
    for points in solid_polygons:
        var surface := Polygon2D.new()
        surface.polygon = PackedVector2Array(points)
        surface.color = Color(0.36, 0.43, 0.35)
        ground.add_child(surface)
    var bridge_surface: Polygon2D = active.get_node("SoftPlatform/Surface")
    bridge_surface.polygon = PackedVector2Array([Vector2(-128,-6), Vector2(128,-6), Vector2(128,6), Vector2(-128,6)])
    _add_practice_platform("UpperPracticePlatform", GROUND_Y, 2)
    _add_practice_platform("LowerPracticePlatform", LOWER_Y, 4)
    _configure_practice_targets()
    preload("res://scripts/terrain_environment_builder.gd").add_character_light(active.body)
    if not active.has_node("EncounterQA"):
        var encounter := preload("res://scripts/ui/warrior_encounter_qa.gd").new()
        encounter.name = "EncounterQA"
        active.add_child(encounter)
    active.get_node("EncounterQA").set_process_input(false)
    if not active.has_node("InGameOverlayQA"):
        var menu := preload("res://scenes/ui/in_game/InGameOverlay.tscn").instantiate()
        menu.name = "InGameOverlayQA"
        active.add_child(menu)
        menu.bind_player_hud(active.get_node("SkillHUD"), active.get_node("EncounterQA"))
    var perception := preload("res://scripts/class_qa_perception.gd").new()
    perception.name = "ClassPerception"
    perception.qa = active
    perception.arena = self
    perception.set_meta("practice_targets", practice_enemies.duplicate())
    active.add_child(perception)

func _add_practice_platform(platform_name: String, top: float, cells: int) -> void:
    # Forest cells are 64 native pixels at 2x scale, with thin one-way collision.
    const THICKNESS := 8.0
    var width := cells * CELL
    var platform := StaticBody2D.new()
    platform.name = platform_name
    platform.position = Vector2(PRACTICE_LEFT + width * 0.5, top + THICKNESS * 0.5)
    platform.add_to_group("qa_drop_platform")
    var collision := CollisionShape2D.new()
    collision.name = "CollisionShape2D"
    var box := RectangleShape2D.new()
    box.size = Vector2(width, THICKNESS)
    collision.shape = box
    collision.one_way_collision = true
    platform.add_child(collision)
    var surface := Polygon2D.new()
    surface.color = Color(0.75, 0.51, 0.28)
    var corner := box.size * 0.5
    surface.polygon = PackedVector2Array([-corner, Vector2(corner.x, -corner.y), corner, Vector2(-corner.x, corner.y)])
    platform.add_child(surface)
    active.add_child(platform)

func _configure_practice_targets() -> void:
    practice_enemies.clear()
    for node_name in ENEMY_FIXTURES:
        var enemy := active.get_node_or_null(node_name) as Area2D
        if enemy == null:
            enemy = ENEMY_DUMMY.new()
            enemy.name = node_name
            enemy.collision_layer = 4
            enemy.collision_mask = 0
            active.add_child(enemy)
        if not enemy.is_in_group("rogue_test_enemies"):
            if enemy.has_method("attach_qa"):
                enemy.attach_qa(active)
            else:
                enemy.add_to_group("rogue_test_enemies")
        enemy.position = ENEMY_FIXTURES[node_name].feet
        if "patrol_origin" in enemy:
            enemy.patrol_origin = enemy.global_position.x
        enemy.display_name = ENEMY_FIXTURES[node_name].label
        practice_enemies.append(enemy)
    active.get_node("TestEnemy").label_vertical_offset = -18.0

    active.get_node("TestAlly").free()
    practice_allies.clear()
    if CATALOG.IDS[selected] in [&"paladin", &"priest"]:
        practice_allies.assign(active.living_allies)
    else:
        for _index in range(2):
            var ally := ALLY_DUMMY.new()
            active.add_child(ally)
            practice_allies.append(ally)
    for index in range(practice_allies.size()):
        var ally = practice_allies[index]
        ally.name = "TestAlly" if index == 0 else "TestAlly2"
        ally.display_name = "Ally %d" % (index + 1)
        ally.start_health = ally.max_health
        ally.position = Vector2(1850 if index == 0 else 2080, GROUND_Y)
        ally.reset_fixture()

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

