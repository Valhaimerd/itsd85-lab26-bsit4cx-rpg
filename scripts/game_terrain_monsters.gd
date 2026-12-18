extends Node2D

const CATALOG = preload("res://scripts/forest_monster_catalog.gd")

var player: Node
var monster_owner: Node
var monster_data: Array
var navigation_map: RefCounted
var pursuit_points: Array[Vector2] = []
var platform_routes
var monster_spawn: Vector2

var leshen_ai: Node
var game: Node
var monster_light: PointLight2D
var corpse_tween: Tween
var appearance_active := false
var requested_ai := false
var intro_elapsed := 0.0
var leaf_timer := 0.0
var health_orb_drop_chance := 0.1
var stage_world: Node2D
var regular_actor_root: Node2D
var skip_regular_appearance := false
var combat_suspended := false

func _input(_event: InputEvent) -> void:
    pass

func _ready() -> void:
    monster_data = CATALOG.lineup()
    if platform_routes == null:
        platform_routes = preload("res://scripts/game_terrain_routes.gd").build()

func spawn(index: int, target: Node, enable_ai: bool, location := Vector2.INF, dormant := false, boss_rules: Dictionary = {}) -> void:
    player = target
    requested_ai = enable_ai
    appearance_active = true
    monster_spawn = player.body.global_position + Vector2(384.0, 0) if location == Vector2.INF else to_local(location)
    if index != CATALOG.LESHEN_INDEX:
        if not has_regular_art(index):
            push_error("Missing regular monster content for index %d" % index)
            return
        # The mob arena keeps actors beside the manager so released effects are also arena children.
        var actor_parent := regular_actor_root if is_instance_valid(regular_actor_root) else self
        var actor_position := monster_spawn
        if actor_parent != self:
            actor_position = actor_parent.to_local(monster_spawn if location == Vector2.INF else location)
        monster_owner = CATALOG.create_actor(monster_data[CATALOG.regular_slot(index)], player, platform_routes, actor_position)
        actor_parent.add_child(monster_owner)
        monster_owner.setup_navigation(navigation_map)
        monster_owner.pursuit_points = pursuit_points
        monster_owner.appearance_locked = true
        monster_owner.get_node("WolfHurtbox").collision_layer = 0
        monster_owner.set_physics_process(false)
        monster_owner.sprite.self_modulate = Color(0, 0, 0, 0)
        monster_owner.sprite.animation_finished.connect(_on_monster_animation_finished)
        monster_owner.defeated.connect(_on_regular_monster_defeated, CONNECT_ONE_SHOT)
        _add_monster_light(index)
        if skip_regular_appearance:
            _finish_appearance()
    else:
        monster_owner = preload("res://scripts/monsters/bosses/leshen/leshen_controlled.gd").new()
        monster_owner.stage_root_warnings = is_instance_valid(stage_world)
        if is_instance_valid(stage_world):
            monster_owner.lan_match = stage_world.get_node_or_null("LanMatch")
        if not boss_rules.is_empty():
            monster_owner.configure_encounter(boss_rules.boss_health, boss_rules.boss_damage_percent)
        monster_owner.target = player
        monster_owner.position = monster_spawn
        add_child(monster_owner)
        monster_owner.appearance_locked = true
        monster_owner.damage_area.collision_layer = 0
        leshen_ai = preload("res://scripts/monsters/bosses/leshen/leshen_boss_ai.gd").new()
        leshen_ai.boss = monster_owner
        leshen_ai.target = player
        leshen_ai.routes = platform_routes
        leshen_ai.pursuit_points = pursuit_points
        add_child(leshen_ai)
        leshen_ai.setup_navigation(navigation_map)
        leshen_ai.set_enabled(false)
        monster_owner.ai_active = false
        monster_owner.entrance_finished.connect(_finish_appearance, CONNECT_ONE_SHOT)
        if dormant:
            monster_owner.collision_mask = 0
            monster_owner.set_physics_process(false)
            monster_owner.sprite.animation = &"awaken"
            monster_owner.sprite.frame = 0
            monster_owner.sprite.pause()
        else:
            monster_owner._start("awaken")

func has_regular_art(index: int) -> bool:
    var slot := CATALOG.regular_slot(index)
    if slot < 0 or slot >= monster_data.size():
        return false
    var entry: Dictionary = monster_data[slot]
    var clips: Dictionary = entry.get("clips", {})
    for action in CATALOG.required_clips(entry):
        if not clips.has(action) or not ResourceLoader.exists(clips[action].path):
            return false
    return true

func awaken() -> void:
    monster_owner.collision_mask = 1 | 32
    monster_owner.set_physics_process(true)
    monster_owner._start("awaken")

func _on_regular_monster_defeated() -> void:
    if not is_instance_valid(monster_owner) or health_orb_drop_chance <= 0.0 or randf() >= health_orb_drop_chance:
        return
    var feet: Vector2 = monster_owner.global_position
    var query := PhysicsRayQueryParameters2D.create(feet + Vector2(0, -4), feet + Vector2(0, 2048), 1)
    query.exclude = [monster_owner.get_rid()]
    var hit: Dictionary = monster_owner.get_world_2d().direct_space_state.intersect_ray(query)
    var ground: Vector2 = hit.position if not hit.is_empty() else feet
    if is_instance_valid(regular_actor_root):
        # Switching actors frees this manager before any queued arena pickup can be created.
        _drop_arena_health_orb.call_deferred(ground)
        return
    var terrain := stage_world if is_instance_valid(stage_world) else get_parent()
    terrain.call_deferred("add_child", _create_health_orb(terrain, ground))

func _drop_arena_health_orb(ground: Vector2) -> void:
    if not is_instance_valid(regular_actor_root) or not is_instance_valid(monster_owner):
        return
    var orb := _create_health_orb(regular_actor_root, ground)
    orb.set_meta("monster_effect_owner", monster_owner.get_instance_id())
    regular_actor_root.add_child(orb)

func _create_health_orb(terrain: Node, ground: Vector2) -> Node2D:
    var orb = preload("res://scripts/game_terrain_health_orb.gd").new()
    orb.name = "HealthOrb"
    orb.arena = weakref(terrain)
    if is_instance_valid(stage_world) and is_instance_valid(stage_world.player):
        orb.recipient = weakref(stage_world.player)
    elif is_instance_valid(player) and "player" in terrain and terrain.player == player:
        orb.recipient = weakref(player)
    orb.position = terrain.to_local(ground) + Vector2(0, -orb.RADIUS - 1.0) if terrain is Node2D else ground + Vector2(0, -orb.RADIUS - 1.0)
    return orb

func _physics_process(delta: float) -> void:
    if is_instance_valid(stage_world) and not is_instance_valid(monster_owner) and get_child_count() == 0:
        queue_free() # Only the inherited, hidden QA label remains.
        return
    if not appearance_active or is_instance_valid(leshen_ai) or not is_instance_valid(monster_owner): return
    intro_elapsed = minf(2.0, intro_elapsed + delta)
    var progress := intro_elapsed / 2.0
    monster_owner.sprite.self_modulate = Color(progress, progress, progress, progress)
    if not monster_owner.is_on_floor(): monster_owner.velocity.y += 1400.0 * delta
    monster_owner.velocity.x = 0.0
    monster_owner.move_and_slide()
    leaf_timer -= delta
    if leaf_timer <= 0.0:
        leaf_timer += 0.25
        _emit_spawn_leaf()
    if intro_elapsed >= 2.0: _finish_appearance()

func _emit_spawn_leaf() -> void:
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", 10.0)
    frames.set_animation_loop("default", false)
    var sheet := load("res://assets/monsters/forest_qa/effects/RENDERED_FOREST_SPAWN_LEAF.png") as Texture2D
    if not sheet: return
    for index in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = sheet
        atlas.region = Rect2(index * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
    var leaf := AnimatedSprite2D.new()
    leaf.sprite_frames = frames
    leaf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    leaf.position = to_local(monster_owner.global_position) + Vector2(randf_range(-50, 50), randf_range(-95, -20))
    add_child(leaf)
    leaf.animation_finished.connect(leaf.queue_free, CONNECT_ONE_SHOT)
    leaf.play()

func _finish_appearance() -> void:
    if not appearance_active or not is_instance_valid(monster_owner): return
    appearance_active = false
    monster_owner.appearance_locked = false
    if not is_instance_valid(leshen_ai):
        monster_owner.sprite.self_modulate = Color.WHITE
    _update_hurtbox()
    set_ai(requested_ai)

func suspend_combat(value: bool) -> void:
    combat_suspended = value
    if not is_instance_valid(monster_owner) or not monster_owner.alive: return
    _update_hurtbox()
    set_ai(requested_ai)

func _update_hurtbox() -> void:
    var area: Area2D = monster_owner.damage_area if is_instance_valid(leshen_ai) else monster_owner.get_node("WolfHurtbox")
    var locked := appearance_active or combat_suspended
    monster_owner.appearance_locked = locked
    area.collision_layer = 0 if locked else 4

func _on_monster_animation_finished() -> void:
    if not is_instance_valid(monster_owner) or monster_owner.alive: return
    if monster_owner.sprite.animation != &"death" or corpse_tween: return
    var corpse := monster_owner
    corpse_tween = create_tween()
    corpse_tween.tween_interval(8.0)
    corpse_tween.tween_property(corpse.sprite, "self_modulate:a", 0.0, 1.0)
    corpse_tween.tween_callback(func():
        if is_instance_valid(corpse): corpse.queue_free())

func set_ai(value: bool) -> void:
    requested_ai = value
    if appearance_active: return
    if not is_instance_valid(monster_owner): return
    value = value and not combat_suspended and monster_owner.alive
    if is_instance_valid(leshen_ai):
        leshen_ai.set_enabled(value)
        monster_owner.ai_active = value
    else:
        monster_owner.set_physics_process(value)
        if not value: monster_owner.velocity.x = 0.0

func current_target() -> Node:
    if is_instance_valid(monster_owner) and is_instance_valid(monster_owner.target):
        return monster_owner.target
    return null

func retarget(target: Node) -> void:
    player = target
    if is_instance_valid(monster_owner): monster_owner.target = target
    if is_instance_valid(leshen_ai): leshen_ai.target = target
    if is_instance_valid(monster_light) and not is_instance_valid(stage_world): monster_light.qa = target

func forget_party_actor(actor: Node) -> void:
    if player == actor:
        player = null
    if is_instance_valid(leshen_ai):
        leshen_ai.forget_actor(actor)
    elif is_instance_valid(monster_owner):
        monster_owner.forget_actor(actor)


func _add_monster_light(index: int) -> void:
    if index not in [4, 6, 8]: return
    var gradient := Gradient.new()
    gradient.set_color(0, Color.WHITE)
    gradient.set_color(1, Color.TRANSPARENT)
    var texture := GradientTexture2D.new()
    texture.width = 128
    texture.height = 128
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1.0, 0.5)
    texture.gradient = gradient
    var light = preload("res://scripts/game_terrain_monster_light.gd").new()
    monster_light = light
    light.name = "MonsterLight"
    light.qa = stage_world.player if is_instance_valid(stage_world) else player
    light.source = weakref(monster_owner)
    var shape := monster_owner.get_node_or_null("CollisionShape2D") as CollisionShape2D
    monster_owner.set_meta("terrain_light_offset", shape.position if shape else Vector2(0, -40))
    light.texture = texture
    light.color = Color("51efff") if index == 4 else (Color.WHITE if index == 6 else Color("ffe16a"))
    light.base_energy = 0.55 if index == 4 else (0.40 if index == 6 else 0.16)
    light.texture_scale = 1.3 if index == 4 else (1.0 if index == 6 else 0.8)
    light.flicker = index == 4
    light.energy = 0.0
    light.shadow_enabled = true
    add_child(light)
