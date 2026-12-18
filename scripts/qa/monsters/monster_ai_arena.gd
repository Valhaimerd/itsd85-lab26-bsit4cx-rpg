extends Node2D

const TEST_MAPS := [
    preload("res://scenes/qa/monsters/maps/set1/set1map1.tscn"),
    preload("res://scenes/qa/monsters/maps/set1/set1map2.tscn"),
]
const CATALOG = preload("res://scripts/forest_monster_catalog.gd")
const MONSTER_MANAGER = preload("res://scripts/game_terrain_monsters.gd")
const PURSUIT = preload("res://scripts/monster_pursuit.gd")

@export var skip_spawn_appearance := false

var pursuit := PURSUIT.new()
var player: Node
var monster: AnimatedSprite2D
var monster_owner: Node
var monster_manager: Node
var _monster_id := 0
var monster_data: Array
var info: Label
var platform_routes
var navigation_map: RefCounted
var navigation_generation := -1
var navigation_wait_frames := 0
var active_map := 0
var selected_monster := 0
var map_layout: Node2D
var terrain: Node2D
var player_spawn: Vector2
var monster_spawn: Vector2

func _ready() -> void:
    monster_data = CATALOG.lineup()
    _build_grid_map(active_map)
    _spawn_player()
    var overlay := CanvasLayer.new()
    add_child(overlay)
    info = Label.new()
    info.position = Vector2(20, 12)
    info.add_theme_font_size_override("font_size", 16)
    info.add_theme_color_override("font_outline_color", Color.BLACK)
    info.add_theme_constant_override("outline_size", 4)
    overlay.add_child(info)
    _select_monster(0)

func _physics_process(delta: float) -> void:
    if is_instance_valid(player) and _pursuit_running():
        var seconds := ceili(pursuit.seconds_left)
        var was_active: bool = pursuit.active
        pursuit.advance(delta, [player])
        if was_active != pursuit.active or seconds != ceili(pursuit.seconds_left):
            _update_info()

func _pursuit_running() -> bool:
    return is_instance_valid(monster_owner) and monster_owner.alive

func _pursuit_status() -> String:
    return "Pursuit active" if pursuit.active else "Pursuit in %ds" % ceili(pursuit.seconds_left)

func _spawn_player() -> void:
    player = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    player.camera_max_y = INF
    add_child(player)
    player.add_to_group("wolf_target_actors")
    var slow := preload("res://scripts/monster_qa_player_slow.gd").new()
    slow.name = "MonsterQASlow"
    player.add_child(slow)
    var poison := preload("res://scripts/monster_qa_player_poison.gd").new()
    poison.name = "MonsterQAPoison"
    player.add_child(poison)
    var stun := preload("res://scripts/monster_qa_player_stun.gd").new()
    stun.name = "MonsterQAStun"
    player.add_child(stun)
    var knockback := preload("res://scripts/monster_troll_knockback.gd").new()
    knockback.name = "TrollKnockback"
    player.add_child(knockback)
    var root_status := preload("res://scripts/monster_qa_player_root.gd").new()
    root_status.name = "MossRoot"
    player.add_child(root_status)
    player.get_node("SkillHUD").visible = false
    for name in ["TestEnemy", "TestEnemy2", "TestAlly"]:
        var fixture := player.get_node_or_null(name)
        if fixture:
            fixture.visible = false
            fixture.process_mode = Node.PROCESS_MODE_DISABLED
            if fixture.is_in_group("rogue_test_enemies"):
                fixture.remove_from_group("rogue_test_enemies")
            if fixture is CollisionObject2D:
                fixture.collision_layer = 0
                fixture.collision_mask = 0
            if fixture is Area2D:
                fixture.set_deferred("monitorable", false)
                fixture.set_deferred("monitoring", false)
    for name in ["Floor", "LeftBoundary", "RightBoundary", "Elevation", "PlatformOne", "PlatformTwo", "PlatformThree", "SoftPlatform"]:
        var old := player.get_node_or_null(name)
        if old: old.queue_free()
    # Match the standing body used by the other class QA fixtures.
    player._set_crouch_shape(false)
    player.body.position = player_spawn

func _build_grid_map(map_index: int) -> void:
    if is_instance_valid(map_layout):
        map_layout.free()
    map_layout = TEST_MAPS[map_index].instantiate()
    add_child(map_layout)
    terrain = map_layout.terrain
    platform_routes = map_layout.platform_routes
    player_spawn = to_local(map_layout.player_spawn.global_position)
    monster_spawn = to_local(map_layout.monster_spawn.global_position)
    _reset_navigation_map(terrain)

func _reset_navigation_map(terrain_root: Node2D) -> void:
    if navigation_map == null:
        navigation_map = preload("res://scripts/monster_navigation_map.gd").new()
        var debug := preload("res://scripts/monster_navigation_debug.gd").new()
        debug.navigation = navigation_map
        add_child(debug)
    navigation_map.set_terrain(terrain_root)
    navigation_generation = navigation_map.generation
    navigation_wait_frames = 2
    if not get_tree().physics_frame.is_connected(_publish_navigation):
        get_tree().physics_frame.connect(_publish_navigation)

func _publish_navigation() -> void:
    navigation_wait_frames -= 1
    if navigation_wait_frames > 0:
        return
    get_tree().physics_frame.disconnect(_publish_navigation)
    if navigation_map.generation == navigation_generation:
        navigation_map.mark_ready()

func _clear_monster() -> void:
    if is_instance_valid(monster_manager):
        monster_manager.free()
    if is_instance_valid(monster_owner):
        monster_owner.free()
    if _monster_id != 0:
        for child in get_children():
            if child.get_meta("monster_effect_owner", 0) == _monster_id:
                child.free()
        _monster_id = 0

func _switch_map() -> void:
    _clear_monster()
    if is_instance_valid(player): player.free()
    active_map = 1 - active_map
    _build_grid_map(active_map)
    _spawn_player()
    _select_monster(selected_monster)

func _block(center: Vector2, dimensions: Vector2, one_way := false) -> void:
    # Navigation fixtures use the map's collision builder to add obstacles.
    map_layout.add_block(center, dimensions, one_way)

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
        _select_monster(event.physical_keycode - KEY_1)
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_0:
        _select_monster(9)
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_M:
        _switch_map.call_deferred()
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_N:
        player.stop_preview()
        get_viewport().set_input_as_handled()

func _select_monster(index: int) -> void:
    if index < 0 or index >= monster_data.size():
        return
    selected_monster = index
    _clear_monster()
    pursuit.reset()
    monster_manager = MONSTER_MANAGER.new()
    monster_manager.regular_actor_root = self
    monster_manager.platform_routes = platform_routes
    monster_manager.navigation_map = navigation_map
    monster_manager.pursuit_points = pursuit.points
    monster_manager.skip_regular_appearance = skip_spawn_appearance
    if skip_spawn_appearance:
        monster_manager.health_orb_drop_chance = 0.0
    add_child(monster_manager)
    monster_manager.spawn(index, player, true, to_global(monster_spawn))
    monster_owner = monster_manager.monster_owner
    if not is_instance_valid(monster_owner):
        return
    _monster_id = monster_owner.get_instance_id()
    monster = monster_owner.get_node("Sprite")
    _update_info()

func _update_info() -> void:
    info.text = "SET 1 MOBS | MAP %d | M switch | 1-9 / 0: %s | %s\nWASD move | T down | Y revive | U ghost | N normal" % [active_map + 1, monster_data[selected_monster].name, _pursuit_status()]
