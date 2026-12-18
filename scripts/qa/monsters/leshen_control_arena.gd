extends "res://scripts/qa/monsters/monster_ai_arena.gd"

const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")

var selected_actor := 1
var camera: Camera2D
var leshen: CharacterBody2D
var ai_enabled := false
var boss_ai: Node
var scenario_tier: int = SCENARIOS.Tier.DIM

func _ready() -> void:
    _build_grid_map(active_map)
    camera = Camera2D.new()
    add_child(camera)
    camera.make_current()
    var overlay := CanvasLayer.new()
    add_child(overlay)
    info = Label.new()
    info.position = Vector2(20, 12)
    info.add_theme_font_size_override("font_size", 16)
    info.add_theme_color_override("font_outline_color", Color.BLACK)
    info.add_theme_constant_override("outline_size", 4)
    overlay.add_child(info)
    _spawn_actors()

func _spawn_actors() -> void:
    pursuit.reset()
    player = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    player.set_script(preload("res://scripts/qa/monsters/leshen_arena_fire_mage.gd"))
    add_child(player)
    player.add_to_group("wolf_target_actors")
    var root_status := preload("res://scripts/monster_qa_player_root.gd").new()
    root_status.name = "MossRoot"
    player.add_child(root_status)
    var knockback := preload("res://scripts/monster_troll_knockback.gd").new()
    knockback.name = "TrollKnockback"
    player.add_child(knockback)
    player.get_node("SkillHUD").visible = false
    for fixture_name in ["TestEnemy", "TestEnemy2", "TestAlly"]:
        var fixture = player.get_node_or_null(fixture_name)
        if fixture and fixture_name != "TestAlly":
            fixture.free()
        elif fixture:
            fixture.visible = false
            fixture.process_mode = Node.PROCESS_MODE_DISABLED
            fixture.remove_from_group("rogue_test_enemies")
            if fixture is CollisionObject2D:
                fixture.collision_layer = 0
                fixture.collision_mask = 0
    for terrain_name in ["Floor", "LeftBoundary", "RightBoundary", "Elevation", "PlatformOne", "PlatformTwo", "PlatformThree", "SoftPlatform"]:
        var old = player.get_node_or_null(terrain_name)
        if old:
            old.queue_free()
    player._set_crouch_shape(false)
    player.body.position = player_spawn
    leshen = preload("res://scripts/monsters/bosses/leshen/leshen_controlled.gd").new()
    leshen.name = "Leshen"
    leshen.target = player
    leshen.position = monster_spawn
    var rules := SCENARIOS.get_rules(scenario_tier)
    leshen.configure_encounter(rules.boss_health, rules.boss_damage_percent)
    leshen.stage_root_warnings = true
    add_child(leshen)
    boss_ai = preload("res://scripts/monsters/bosses/leshen/leshen_boss_ai.gd").new()
    boss_ai.boss = leshen
    boss_ai.target = player
    boss_ai.routes = platform_routes
    boss_ai.pursuit_points = pursuit.points
    add_child(boss_ai)
    boss_ai.setup_navigation(navigation_map)
    boss_ai.set_enabled(ai_enabled)
    leshen.ai_active = ai_enabled
    select_actor(selected_actor)
    camera.global_position = _camera_target()

func _camera_target() -> Vector2:
    if selected_actor == 1:
        var feet: Vector2 = player.body.global_position
        return Vector2(feet.x, preload("res://scripts/terrain_runtime.gd").character_camera_y(feet.y))
    return leshen.global_position - Vector2(0, 130)

func select_actor(index: int) -> void:
    if index not in [1, 2]:
        return
    selected_actor = index
    if index == 2 and ai_enabled: _set_ai(false)
    player.set_arena_controlled(index == 1)
    leshen.set_arena_controlled(index == 2)
    _update_info()

func _update_info() -> void:
    var pursuit_label := _pursuit_status() if ai_enabled else "Pursuit off"
    info.text = "SET 1 BOSS | MAP %d | %s | MAGE %.0f HP | LESHEN %.0f / %.0f HP | CONTROL: %s | AI: %s | %s\n1 Mage | 2 Leshen | M map | R reset | 3 half/full HP | 4 AI toggle | 5 scenario\nLeshen: A/D move, W jump, P + A/D charge | J claw, K branch, L roots\nI airborne scream | G grounded scream | B entrance | H defeat" % [
        active_map + 1, SCENARIOS.TIER_NAMES[scenario_tier], player.test_health, leshen.health, leshen.max_health,
        "MAGE" if selected_actor == 1 else "LESHEN", "ON" if ai_enabled else "OFF", pursuit_label,
    ]

func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    if is_instance_valid(camera):
        camera.global_position = camera.global_position.lerp(_camera_target(), 1.0 - exp(-6.0 * delta))
        _update_info()

func _pursuit_running() -> bool:
    return ai_enabled and is_instance_valid(leshen) and leshen.alive and not leshen.appearance_locked \
        and leshen.action not in ["awaken", "rise", "settle"]

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.physical_keycode:
        KEY_1: select_actor(1)
        KEY_2: select_actor(2)
        KEY_M: _switch_map.call_deferred()
        KEY_R: _reset_actors.call_deferred()
        KEY_3: _toggle_leshen_health()
        KEY_4: _set_ai(not ai_enabled)
        KEY_5: _cycle_scenario.call_deferred()

func _cycle_scenario() -> void:
    scenario_tier = (scenario_tier + 1) % SCENARIOS.TIER_NAMES.size()
    _reset_actors()

func _set_ai(value: bool) -> void:
    ai_enabled = value
    boss_ai.set_enabled(value)
    leshen.ai_active = value
    if value:
        selected_actor = 1
        player.set_arena_controlled(true)
        leshen.set_arena_controlled(false)
    else:
        pursuit.reset()
    _update_info()

func _toggle_leshen_health() -> void:
    if not is_instance_valid(leshen) or not leshen.alive: return
    var half_health: float = leshen.max_health * 0.5
    leshen.health = half_health if leshen.health > half_health else leshen.max_health
    _update_info()

func _clear_actors() -> void:
    if is_instance_valid(boss_ai): boss_ai.free()
    for projectile in get_tree().get_nodes_in_group("leshen_arena_projectiles"):
        if projectile.get_parent() == self:
            projectile.free()
    if is_instance_valid(leshen): leshen.free()
    if is_instance_valid(player): player.free()

func _reset_actors() -> void:
    _clear_actors()
    _spawn_actors()

func _switch_map() -> void:
    _clear_actors()
    active_map = 1 - active_map
    _build_grid_map(active_map)
    _spawn_actors()
