extends "res://scripts/qa/characters/class_terrain_qa.gd"

const MONSTER_CATALOG := preload("res://scripts/forest_monster_catalog.gd")
var selected_monster := -1
var ai_enabled := false
var status: Label
var monster_manager: Node
var navigation_map: RefCounted
var navigation_generation := -1
var navigation_wait_frames := 0
const PROJECTILE_SCRIPTS := ["warrior_test_projectile.gd", "rogue_test_projectile.gd", "archer_test_projectile.gd", "frost_projectile.gd", "fire_test_effect.gd", "leshen_arena_projectile.gd"]

func _ready() -> void:
    get_tree().node_added.connect(_on_world_node_added)
    var overlay := CanvasLayer.new()
    overlay.layer = 30
    add_child(overlay)
    status = Label.new()
    status.position = Vector2(12, 110)
    status.add_theme_font_size_override("font_size", 16)
    status.add_theme_color_override("font_outline_color", Color.BLACK)
    status.add_theme_constant_override("outline_size", 4)
    overlay.add_child(status)
    super._ready()
    _update_status()

func _input(event: InputEvent) -> void:
    super._input(event)
    if get_tree().paused or not is_instance_valid(active) or not event is InputEventKey or not event.pressed or event.echo:
        return
    var key: Key = event.physical_keycode
    if not event.shift_pressed and key >= KEY_1 and key <= KEY_9:
        get_viewport().set_input_as_handled()
        select_monster.call_deferred(key - KEY_1)
    elif not event.shift_pressed and key in [KEY_0, KEY_MINUS]:
        get_viewport().set_input_as_handled()
        select_monster.call_deferred(9 if key == KEY_0 else MONSTER_CATALOG.LESHEN_INDEX)
    elif key == KEY_F and not event.shift_pressed:
        get_viewport().set_input_as_handled()
        ai_enabled = not ai_enabled
        if is_instance_valid(monster_manager): monster_manager.set_ai(ai_enabled)
        _update_status()

func switch_class(index: int) -> void:
    var previous_selection := selected
    var previous_observer = active.get_node_or_null("ProjectilePerception") if is_instance_valid(active) else null
    var previous_visuals: Array = previous_observer.visuals.values() if is_instance_valid(previous_observer) else []
    super.switch_class(index)
    if selected == previous_selection:
        return
    active.body.z_as_relative = false
    active.body.z_index = 1
    for entry in [["ForestPlants", 3], ["TerrainVisuals", 4], ["UpperForestFade", 9], ["StageEdgeFade", 9], ["PerceptionOverlay", 10]]:
        var layer := active.get_node_or_null(entry[0]) as CanvasItem
        if layer:
            layer.z_as_relative = false
            layer.z_index = entry[1]
    var plants := active.get_node_or_null("ForestPlants")
    if plants and not plants.has_meta("game_terrain_scaled"):
        for plant in plants.get_children():
            if plant is Sprite2D and plant.texture:
                var old_height: float = plant.texture.get_height() * plant.scale.y
                plant.scale *= 0.7
                plant.position.y += old_height * 0.3
        plants.set_meta("game_terrain_scaled", true)
    var bridge := active.get_node_or_null("SoftPlatform")
    if bridge: bridge.add_to_group("qa_drop_platform")
    # Remove inherited test actors and superseded terrain after setup.
    for node_name in ["TestAlly", "TestEnemy", "TestEnemy2", "Floor", "Elevation"]:
        var fixture := active.get_node_or_null(node_name)
        if fixture:
            active.remove_child(fixture)
            fixture.queue_free()
    if "living_allies" in active:
        for ally in active.living_allies:
            if is_instance_valid(ally): ally.queue_free()
        active.living_allies.clear()
    active.add_to_group("wolf_target_actors")
    var observer := active.get_node("ProjectilePerception")
    set_meta("projectile_perception_observer", weakref(observer))
    if observer != previous_observer:
        for entry in previous_visuals:
            var visual = entry[0].get_ref()
            if is_instance_valid(visual):
                visual.remove_meta("projectile_visibility_observer")
                visual.visibility_layer = entry[1]
                observer._register(visual, entry[2])
    if not active.has_node("GameTerrainLife"):
        var life := preload("res://scripts/game_terrain_life.gd").new()
        life.name = "GameTerrainLife"
        life.player = active
        active.add_child(life)
    for spec in [["MossRoot", "monster_qa_player_root.gd"], ["TrollKnockback", "monster_troll_knockback.gd"], ["MonsterQASlow", "monster_qa_player_slow.gd"], ["MonsterQAPoison", "monster_qa_player_poison.gd"], ["MonsterQAStun", "monster_qa_player_stun.gd"]]:
        if not active.has_node(spec[0]):
            var component = load("res://scripts/" + spec[1]).new()
            component.name = spec[0]
            active.add_child(component)
    if not active.has_method("_advance_fire_status") and not active.has_node("GameTerrainStatusDriver"):
        var driver = preload("res://scripts/game_terrain_status_driver.gd").new()
        driver.name = "GameTerrainStatusDriver"
        driver.player = active
        active.add_child(driver)
    if navigation_map == null:
        navigation_map = preload("res://scripts/monster_navigation_map.gd").new()
        var debug := preload("res://scripts/monster_navigation_debug.gd").new()
        debug.process_mode = Node.PROCESS_MODE_PAUSABLE
        debug.navigation = navigation_map
        add_child(debug)
    navigation_map.set_terrain(active)
    navigation_generation = navigation_map.generation
    navigation_wait_frames = 2
    if not get_tree().physics_frame.is_connected(_publish_navigation):
        get_tree().physics_frame.connect(_publish_navigation)
    if is_instance_valid(monster_manager): monster_manager.retarget(active)
    _register_perception()
    _refresh_hud()

func _publish_navigation() -> void:
    navigation_wait_frames -= 1
    if navigation_wait_frames > 0:
        return
    get_tree().physics_frame.disconnect(_publish_navigation)
    if navigation_map.generation == navigation_generation:
        navigation_map.mark_ready()

func select_monster(index: int) -> void:
    if not is_instance_valid(active) or is_instance_valid(picker):
        return
    var slot := MONSTER_CATALOG.regular_slot(index)
    if index != MONSTER_CATALOG.LESHEN_INDEX and (slot < 0 or slot >= MONSTER_CATALOG.IDS.size()):
        return
    if is_instance_valid(monster_manager): monster_manager.free()
    active.body.global_position = Vector2(1920, 432)
    active.body.velocity = Vector2.ZERO
    active._update_camera()
    selected_monster = index
    monster_manager = preload("res://scripts/game_terrain_monsters.gd").new()
    monster_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
    monster_manager.navigation_map = navigation_map
    add_child(monster_manager)
    monster_manager.spawn(index, active, ai_enabled)
    monster_manager.monster_owner.modulate.a = 0.0
    _register_perception()
    _refresh_hud()
    _update_status()

func _register_perception() -> void:
    if not is_instance_valid(active): return
    var actor = monster_manager.monster_owner if is_instance_valid(monster_manager) else null
    if is_instance_valid(actor):
        active.set_meta("perception_extra_target", weakref(actor))
    elif active.has_meta("perception_extra_target"):
        active.remove_meta("perception_extra_target")

func _on_world_node_added(node: Node) -> void:
    if not is_ancestor_of(node) or not node is Node2D: return
    var script := node.get_script() as Script
    if script and script.resource_path.get_file() in PROJECTILE_SCRIPTS:
        node.z_as_relative = false
        node.z_index = 2

func _refresh_hud() -> void:
    if not is_instance_valid(active): return
    var hud = active.get_node_or_null("EncounterQA")
    if hud:
        hud.show_selected_monster(monster_manager.monster_owner if is_instance_valid(monster_manager) else null, selected_monster == MONSTER_CATALOG.LESHEN_INDEX)

func _update_status() -> void:
    var name := "None"
    if selected_monster == MONSTER_CATALOG.LESHEN_INDEX:
        name = "Leshen"
    elif is_instance_valid(monster_manager):
        name = monster_manager.monster_data[MONSTER_CATALOG.regular_slot(selected_monster)].name
    status.text = "GAME TERRAIN QA | F3: choose class | 1–9 / 0 / -: monster | F: AI\nSelection: %s | AI: %s" % [name, "ON" if ai_enabled else "OFF"]
