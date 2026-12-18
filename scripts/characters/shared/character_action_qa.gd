extends Node2D

# Isolated visual QA. Movement constants and down/revive triggers are test-only.
const CLASS_CATALOG = preload("res://scripts/character_catalog.gd")
const NAMES := CLASS_CATALOG.NODE_NAMES
const BASE_STATS = preload("res://scripts/character_base_stats.gd")
const TERRAIN_RUNTIME = preload("res://scripts/terrain_runtime.gd")
const MOVE_SPEED := BASE_STATS.MOVE_SPEED
const BASE_HEALTH := BASE_STATS.HEALTH
const BASIC_ATTACK_RATE := 1.2
const BODY_DRAW_SCALE := 2.0
const TERRAIN_TILE_SIZE := 128.0
# 70 native pixels = 140 scene pixels at this QA scene's 2x sprite scale.
# Tuned at the project's 60 Hz physics step; verify if that step or scale changes.
const JUMP_SPEED := -515.75
const GRAVITY := 980.0
const DASH_SPEED := 500.0
const DASH_MOVE_SECONDS := 0.25
const DASH_ANIMATION_SPEED := 3.2
const DASH_COOLDOWN_SECONDS := 2.0
const CROUCH_ANIMATION_SPEED := 2.25
const SKILL_CANCEL_TINT := Color(1.0, 0.30, 0.35)

enum DamageSource { PRACTICE, STAGE, POISON }

var catalog: Dictionary
var _prepared_practice_frames: SpriteFrames
var sprites: Array[AnimatedSprite2D] = []
var body: CharacterBody2D
var collision: CollisionShape2D
var standing_body_height := 90.0
var status: Label
var help: Label
var current: AnimatedSprite2D
var selected := -1
var max_health: float:
    get:
        return BASE_HEALTH[selected] if selected >= 0 else 100.0
var test_health := 100.0
var skill_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var skill_cancel_hover_mask := 0
var recovery_cooldown_slot := -1
var recovery_cooldown_seconds := 0.0
var animation_rate := 1.0
var untargetable_left := 0.0
var facing := 1
var attack_facing := 1
var mode := "alive"
var transition := ""
var previewing := false
var preview_index := 0
var dash_left := 0.0
var dash_pointer_direction := 0.0
var dash_cooldown_timer: Timer
var crouched := false
var notice := ""
var last_down_ms := -10000
var dropping := false
var drop_platform: PhysicsBody2D
var stage_drop_platforms: Array[PhysicsBody2D] = []
var stage_character_index := -1
@export var fixture_character_index := -1
var qa_camera_x_limits := Vector2(640.0, 2560.0)
var qa_actor_skill_lights := false
var qa_class_selection_managed := false
var qa_use_skill_arena_shortcuts := false
var camera_max_y := 510.0
var lan_match: Node
var lan_controls: Dictionary = {}
var lan_pressed: Dictionary = {}
var lan_released: Dictionary = {}
var lan_dash_cooldown := 0.0
var lan_replica := false
var pose_discontinuity := 0

func _control_strength(action: String) -> float:
    return float(lan_controls.get(action, 0.0)) if is_instance_valid(lan_match) else Input.get_action_strength(action)

func _control_axis(negative: String, positive: String) -> float:
    return _control_strength(positive) - _control_strength(negative)

func _control_pressed(action: String) -> bool:
    return _control_strength(action) > 0.0

func _control_just_pressed(action: String) -> bool:
    return lan_pressed.has(action) if is_instance_valid(lan_match) else Input.is_action_just_pressed(action)

func _control_just_released(action: String) -> bool:
    return lan_released.has(action) if is_instance_valid(lan_match) else Input.is_action_just_released(action)

func _control_press(action: String) -> void:
    if not is_instance_valid(lan_match):
        Input.action_press(action)
        return
    lan_controls[action] = 1.0
    lan_pressed[action] = true

func _control_release(action: String) -> void:
    if not is_instance_valid(lan_match):
        Input.action_release(action)
        return
    lan_controls.erase(action)
    lan_released[action] = true

func receive_stage_damage(amount: float, _regular_monster := false) -> bool:
    return mode == "alive" and _apply_incoming_damage(amount, facing, DamageSource.STAGE)

func take_test_damage(amount: float) -> void:
    _apply_incoming_damage(amount, facing)

func take_poison_damage(amount: float) -> void:
    _apply_incoming_damage(amount, facing, DamageSource.POISON)

func _apply_incoming_damage(amount: float, source_direction: int, source := DamageSource.PRACTICE) -> bool:
    if amount < 0.0 or test_health <= 0.0 or lan_replica:
        return false
    if source != DamageSource.POISON and is_dodging():
        return false
    var use_party_protection := source == DamageSource.STAGE and is_instance_valid(lan_match)
    amount *= _personal_damage_multiplier(source_direction)
    if oath_remaining(use_party_protection) > 0.0:
        amount *= 0.8
    if source != DamageSource.POISON:
        amount -= BASE_STATS.armor(selected) + _bonus_armor()
    if amount <= 0.0:
        return true

    if use_party_protection:
        amount = lan_match.absorb_party_damage(self, amount)
    amount = _absorb_personal_damage(amount)
    if amount > 0.0:
        _flash_personal_damage()
        test_health = maxf(0.0, test_health - amount)
    return true

func _personal_damage_multiplier(_source_direction: int) -> float:
    return 1.0

func _bonus_armor() -> int:
    return 0

func _absorb_personal_damage(amount: float) -> float:
    return amount

func _uses_local_presentation() -> bool:
    return not is_instance_valid(lan_match) or lan_match.player == self

func _uses_local_aim() -> bool:
    return _uses_local_presentation() and (not is_instance_valid(lan_match) or (
        lan_match.active and not lan_match.gameplay_input_blocked()))

func _skill_cancel_hovered(slot: int) -> bool:
    return slot >= 0 and (skill_cancel_hover_mask & (1 << slot)) != 0

func _skill_indicator_color(slot: int, color: Color) -> Color:
    return color * SKILL_CANCEL_TINT if _skill_cancel_hovered(slot) else color

func _style_skill_guides(slot: int, guides: Array[CanvasItem]) -> void:
    var tint := _skill_indicator_color(slot, Color.WHITE)
    for guide in guides:
        guide.self_modulate = tint

func _clear_local_aim() -> void:
    for guide in ["aim_pointer", "powder_guide", "target_cursor", "area_preview", "range_preview"]:
        if guide in self:
            var visual: CanvasItem = get(guide)
            if is_instance_valid(visual):
                visual.hide()
    if has_method("_update_target_highlight"):
        call("_update_target_highlight", null)
    queue_redraw()

func _flash_personal_damage() -> void:
    if _uses_local_presentation():
        preload("res://scripts/damage_flash.gd").flash(current)

func _tag_lan_effect(effect: Node2D) -> void:
    if is_instance_valid(lan_match):
        effect.set_meta("lan_effect_owner", lan_match._peer(self))

func stage_support_recipients(fixture: Array) -> Array:
    return lan_match.living_bodies_except(self) if is_instance_valid(lan_match) else fixture

func _combat_target_distance(target: Node2D, point: Vector2, anchor_offset := Vector2(0, -40)) -> float:
    return preload("res://scripts/combat_hurtbox.gd").distance_to(target, point, Rect2(target.global_position + anchor_offset, Vector2.ZERO))

func oath_remaining(include_party := true) -> float:
    return body.oath_left if include_party and is_instance_valid(body) and "oath_left" in body else 0.0

func _oath_damage(amount: float) -> float:
    return amount * BASE_STATS.OATH_DAMAGE_MULTIPLIER if oath_remaining() > 0.0 else amount

func _combat_hit(enemy: Node, amount: float) -> bool:
    var damage := _oath_damage(amount)
    if enemy.has_method("receive_damage_from"):
        return enemy.receive_damage_from(self, damage)
    return enemy.receive_test_hit(damage)

func _body_class_index() -> int:
    return stage_character_index if stage_character_index >= 0 else fixture_character_index

func _read_body_catalog() -> Dictionary:
    var parsed = CLASS_CATALOG.MANIFEST.read(CLASS_CATALOG.BODY_MANIFEST)
    if not parsed is Dictionary or not parsed.get("classes") is Dictionary:
        push_error("Phase 1 manifest is missing or invalid")
        return {}
    return parsed.classes

func prepare_practice_body(index: int) -> bool:
    var body_catalog := _read_body_catalog()
    var actions: Dictionary = body_catalog.get(NAMES[index], {}).get("actions", {})
    if actions.is_empty():
        return false
    var frames := CLASS_CATALOG.FRAME_LOADER.build_library(actions)
    if frames == null:
        return false
    fixture_character_index = index
    catalog = body_catalog
    _prepared_practice_frames = frames
    return true

func _ready() -> void:
    dash_cooldown_timer = Timer.new()
    dash_cooldown_timer.one_shot = true
    dash_cooldown_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
    add_child(dash_cooldown_timer)
    _register_inputs()
    if catalog.is_empty():
        catalog = _read_body_catalog()
    if catalog.is_empty():
        return
    var only_class := _body_class_index()
    for index in range(NAMES.size()):
        var character_name: String = NAMES[index]
        var sprite := get_node_or_null(character_name) as AnimatedSprite2D
        if only_class >= 0:
            var label := get_node_or_null(character_name + "Label")
            if label != null:
                label.free()
            if index != only_class:
                if sprite != null:
                    sprite.free()
                sprites.append(null)
                continue
            if sprite == null:
                sprite = AnimatedSprite2D.new()
                sprite.name = character_name
                add_child(sprite)
        if sprite == null or not _configure_frames(sprite, catalog[character_name].actions):
            push_error("Unable to configure phase 1 animations for " + character_name)
            return
        sprite.animation_finished.connect(_animation_finished.bind(sprite))
        sprite.animation_looped.connect(_animation_looped.bind(sprite))
        sprite.animation_changed.connect(_sync_body_presentation.bind(sprite))
        sprite.frame_changed.connect(_sync_body_presentation.bind(sprite))
        sprite.play("idle")
        sprites.append(sprite)
    body = preload("res://scripts/multiplayer/lan_support_body.gd").new() if is_instance_valid(lan_match) else CharacterBody2D.new()
    if is_instance_valid(lan_match):
        body.actor = self
    body.name = "ControlledBody"
    body.collision_layer = 2 | 16 if is_instance_valid(lan_match) else 2
    body.collision_mask = 1
    add_child(body)
    collision = CollisionShape2D.new()
    body.add_child(collision)
    _set_crouch_shape(false)
    if stage_character_index < 0:
        $Heading.text = "CHARACTER ACTIONS — QA ONLY | 1–8 select character"
        $ReviewNote.text = "A/D move • W jump • S crouch • J attack • Shift dash • K Archer kick"
    help = Label.new()
    help.name = "ActionHelp"
    help.position = Vector2(48, 90)
    help.add_theme_font_size_override("font_size", 16)
    help.text = "Double S: drop through orange platform • X down • R revive • G ghost • Q/E clip • P preview"
    if stage_character_index < 0:
        add_child(help)
    else:
        help.free()
        help = null
    status = Label.new()
    status.name = "ActionStatus"
    status.position = Vector2(48, 122)
    status.add_theme_font_size_override("font_size", 16)
    if stage_character_index < 0:
        add_child(status)
    else:
        status.free()
        status = null
    select_character(maxi(0, only_class))

func _register_inputs() -> void:
    var bindings := {
        "qa_left": [KEY_A, KEY_LEFT], "qa_right": [KEY_D, KEY_RIGHT],
        "qa_jump": [KEY_W, KEY_UP], "qa_crouch": [KEY_S, KEY_DOWN],
        "qa_attack": [KEY_J], "qa_dash": [KEY_SHIFT], "qa_down": [KEY_X],
        "qa_revive": [KEY_R], "qa_ghost": [KEY_G], "qa_kick": [KEY_K],
        "qa_previous": [KEY_Q], "qa_next": [KEY_E], "qa_preview": [KEY_P],
    }
    for action in bindings:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
            for code in bindings[action]:
                var event := InputEventKey.new()
                event.physical_keycode = code
                InputMap.action_add_event(action, event)

func _configure_frames(sprite: AnimatedSprite2D, actions: Dictionary) -> bool:
    if not CLASS_CATALOG.FRAME_LOADER.configure(sprite, actions, _prepared_practice_frames):
        return false
    _prepared_practice_frames = null
    for action in sprite.sprite_frames.get_animation_names():
        if action.begins_with("attack"):
            var fps := sprite.sprite_frames.get_animation_speed(action)
            sprite.sprite_frames.set_animation_speed(action, fps * BASIC_ATTACK_RATE)
    return true

func _sync_body_presentation(sprite: AnimatedSprite2D) -> void:
    var entry: Dictionary = catalog.get(String(sprite.name), {})
    var actions: Dictionary = entry.get("actions", {})
    var action: Dictionary = actions.get(String(sprite.animation), {})
    if action.is_empty() and "skill_assets" in self:
        action = get("skill_assets").get(String(sprite.animation), {})
    sprite.scale = Vector2.ONE * BODY_DRAW_SCALE * float(action.get("draw_scale", 1.0))
    var grounding: Dictionary = action.get("qa_grounding", {})
    var offsets: Array = grounding.get("offset_y_native", [])
    var offset_y := float(action.get("draw_offset_y_native", 0.0))
    if sprite.frame >= 0 and sprite.frame < offsets.size():
        offset_y = float(offsets[sprite.frame])
    sprite.offset = Vector2(0, offset_y)

func select_character(index: int) -> bool:
    if index < 0 or index >= sprites.size() or body == null:
        return false
    if sprites[index] == null:
        return false
    if dropping and is_instance_valid(drop_platform):
        if stage_character_index >= 0:
            _stage_drop_end()
        else:
            body.remove_collision_exception_with(drop_platform)
        dropping = false
        drop_platform = null
    last_down_ms = -10000
    if current != null:
        _set_animation_rate(1.0)
        current.reparent(self)
        current.position = Vector2(150 + 140 * selected, 508)
        current.scale = Vector2.ONE * BODY_DRAW_SCALE
        current.flip_h = false
        current.play("idle")
        if _body_class_index() < 0:
            get_node(NAMES[selected] + "Label").modulate = Color.WHITE
    selected = index
    test_health = max_health
    untargetable_left = 0.0
    current = sprites[index]
    current.reparent(body)
    current.position = Vector2(0, -52)
    current.scale = Vector2.ONE * BODY_DRAW_SCALE
    current.flip_h = false
    body.position = Vector2(150 + 140 * index, 560)
    body.velocity = Vector2.ZERO
    facing = 1
    mode = "alive"
    transition = ""
    previewing = false
    preview_index = 0
    dash_left = 0.0
    dash_cooldown_timer.stop()
    _set_crouch_shape(false)
    current.play("idle")
    if _body_class_index() < 0:
        get_node(NAMES[selected] + "Label").modulate = Color(1.0, 0.80, 0.35)
    notice = ""
    _update_status()
    return true

func get_selected_sprite() -> AnimatedSprite2D:
    return current

func get_controlled_body() -> CharacterBody2D:
    return body

func get_total_action_count() -> int:
    var count := 0
    for character_name in NAMES:
        count += catalog[character_name].actions.size()
    return count

func _get_move_speed() -> float:
    return MOVE_SPEED * movement_speed_multiplier()

func is_targetable() -> bool:
    return mode == "alive" and untargetable_left <= 0.0

func is_dodging() -> bool:
    return mode == "alive" and transition == "dash" and dash_left > DASH_MOVE_SECONDS - BASE_STATS.DASH_DODGE_SECONDS

func in_battle_banner() -> bool:
    if mode != "alive" or not is_inside_tree() or not is_instance_valid(body):
        return false
    for paladin in get_tree().get_nodes_in_group("active_battle_banners"):
        if paladin.banner_remaining > 0.0 and paladin._banner_area().has_point(body.global_position):
            return true
    return false

func action_speed_multiplier() -> float:
    return 1.25 if in_battle_banner() else 1.0

func movement_speed_multiplier() -> float:
    return 1.2 if in_battle_banner() else 1.0

func _set_animation_rate(rate: float) -> void:
    if is_equal_approx(animation_rate, rate):
        return
    for action in current.sprite_frames.get_animation_names():
        var fps := current.sprite_frames.get_animation_speed(action)
        current.sprite_frames.set_animation_speed(action, fps * rate / animation_rate)
    animation_rate = rate

func _queue_action_cooldown(slot: int, seconds: float) -> void:
    recovery_cooldown_slot = slot
    recovery_cooldown_seconds = seconds

func _advance_skill_cooldowns(delta: float) -> void:
    for i in range(skill_cooldowns.size()):
        skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - delta)

func _finish_action_cooldown() -> void:
    if recovery_cooldown_slot < 0:
        return
    skill_cooldowns[recovery_cooldown_slot] = recovery_cooldown_seconds
    recovery_cooldown_slot = -1

func _uses_actor_skill_lights() -> bool:
    return stage_character_index >= 0 or qa_actor_skill_lights

func _camera_base_y() -> float:
    var max_y := INF if stage_character_index >= 0 else camera_max_y
    return TERRAIN_RUNTIME.character_camera_y(body.global_position.y, max_y)

func set_camera_pan(offset: Vector2, active: bool) -> void:
    if stage_character_index >= 0:
        set_meta("stage_camera_pan_target", offset.limit_length(384.0) if active else Vector2.ZERO)

func _process(delta: float) -> void:
    if stage_character_index >= 0:
        var pan: Vector2 = get_meta("stage_camera_pan", Vector2.ZERO)
        var target: Vector2 = get_meta("stage_camera_pan_target", Vector2.ZERO)
        set_meta("stage_camera_pan", pan.lerp(target, 1.0 - exp(-8.0 * delta)))

func _attack_requested() -> bool:
    return _control_just_pressed("qa_attack")

func dash_cooldown_remaining() -> float:
    if lan_replica:
        return lan_dash_cooldown
    return dash_cooldown_timer.time_left if is_instance_valid(dash_cooldown_timer) else 0.0

func _dash_requested() -> bool:
    return _control_just_pressed("qa_dash") and dash_cooldown_remaining() <= 0.0 and mode == "alive" and not previewing and not crouched and is_instance_valid(body) and body.is_on_floor()

func _is_drop_platform(collider: Object) -> bool:
    return collider is Node and (collider.is_in_group("qa_drop_platform") or collider == get_node_or_null("SoftPlatform"))

func _stage_drop_begin(platform: PhysicsBody2D) -> void:
    stage_drop_platforms.clear()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(42, 12)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(0, body.global_position + Vector2(0, 2))
    query.collision_mask = body.collision_mask
    query.exclude = [body.get_rid()]
    for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
        var other = hit.collider
        if other is PhysicsBody2D and _is_drop_platform(other) and absf(other.global_position.y - platform.global_position.y) < 2.0:
            stage_drop_platforms.append(other)
    if platform not in stage_drop_platforms:
        stage_drop_platforms.append(platform)
    for other in stage_drop_platforms:
        body.add_collision_exception_with(other)

func _stage_drop_end() -> void:
    for platform in stage_drop_platforms:
        if is_instance_valid(platform):
            body.remove_collision_exception_with(platform)
    stage_drop_platforms.clear()

func preview_action(action: String) -> bool:
    if current == null or not current.sprite_frames.has_animation(action):
        return false
    previewing = true
    body.velocity = Vector2.ZERO
    current.play(action)
    notice = "Clip preview: " + action + " (P exits; no gameplay events)"
    _update_status()
    return true

func stop_preview() -> void:
    if current == null:
        return
    previewing = false
    mode = "alive"
    transition = ""
    body.velocity = Vector2.ZERO
    _set_crouch_shape(false)
    current.play("idle")
    notice = ""
    _update_status()

func request_down() -> bool:
    if current == null or previewing or mode != "alive" or not body.is_on_floor():
        return false
    mode = "downing"
    transition = "down"
    body.velocity.x = 0
    current.play("down")
    notice = "QA down; no actual health or revive timer"
    _update_status()
    return true

func request_revive() -> bool:
    if current == null or previewing or mode != "downed":
        return false
    mode = "reviving"
    transition = "revived"
    current.play("revived")
    notice = "QA successful revival"
    _update_status()
    return true

func _set_crouch_shape(enabled: bool) -> void:
    if collision == null:
        return
    var shape := RectangleShape2D.new()
    shape.size = Vector2(40, standing_body_height * 0.5 if enabled else standing_body_height)
    collision.shape = shape
    collision.position = Vector2(0, -shape.size.y / 2.0)
    crouched = enabled

func _can_stand() -> bool:
    var shape := RectangleShape2D.new()
    shape.size = Vector2(40, standing_body_height - 4.0)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(0, body.global_position + Vector2(0, -standing_body_height * 0.5))
    query.collision_mask = body.collision_mask
    query.exclude = [body.get_rid()]
    return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _input(event: InputEvent) -> void:
    if _body_class_index() >= 0 or qa_class_selection_managed:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        var code: int = event.physical_keycode
        if code >= KEY_1 and code <= KEY_8:
            select_character(code - KEY_1)

func _can_preview_qa_clips() -> bool:
    return stage_character_index < 0 and not qa_class_selection_managed and not qa_use_skill_arena_shortcuts

func _qa_clip_hint() -> String:
    return " • [ / ] clips • P preview" if _can_preview_qa_clips() else ""

func _physics_process(delta: float) -> void:
    if current == null:
        return
    if dropping and is_instance_valid(drop_platform) and body.global_position.y - (54 if crouched else 90) > drop_platform.global_position.y + 6:
        if stage_character_index >= 0:
            _stage_drop_end()
        else:
            body.remove_collision_exception_with(drop_platform)
        dropping = false
        drop_platform = null
    if _can_preview_qa_clips():
        if _control_just_pressed("qa_previous") or _control_just_pressed("qa_next"):
            var names := current.sprite_frames.get_animation_names()
            var offset := -1 if _control_just_pressed("qa_previous") else 1
            preview_index = posmod(preview_index + offset, names.size())
            notice = "Selected clip: " + str(names[preview_index]) + " (P previews)"
            if previewing:
                preview_action(names[preview_index])
            _update_status()
        if _control_just_pressed("qa_preview"):
            if previewing:
                stop_preview()
            else:
                var names := current.sprite_frames.get_animation_names()
                preview_action(names[preview_index])
    if previewing:
        return
    if stage_character_index < 0 and _control_just_pressed("qa_down"):
        request_down()
    if stage_character_index < 0 and _control_just_pressed("qa_revive"):
        request_revive()
    if stage_character_index < 0 and _control_just_pressed("qa_ghost") and mode == "downed" and not has_node("GameTerrainLife"):
        mode = "ghost"
        transition = "ghost_float"
        current.play("ghost_float")
        notice = "QA ghost movement; gravity and terrain collision active"
    if mode == "ghost":
        var ghost_direction := _control_axis("qa_left", "qa_right")
        body.velocity.x = ghost_direction * _get_move_speed()
        if ghost_direction != 0.0:
            facing = 1 if ghost_direction > 0.0 else -1
            current.flip_h = facing < 0
        if _control_just_pressed("qa_crouch"):
            var now := Time.get_ticks_msec()
            if body.is_on_floor() and now - last_down_ms <= 350:
                for i in range(body.get_slide_collision_count()):
                    var collider := body.get_slide_collision(i).get_collider()
                    if _is_drop_platform(collider):
                        drop_platform = collider as PhysicsBody2D
                        if stage_character_index >= 0:
                            _stage_drop_begin(drop_platform)
                        else:
                            body.add_collision_exception_with(drop_platform)
                        dropping = true
                        body.velocity.y = 30
                        break
            last_down_ms = now
        if not body.is_on_floor():
            body.velocity.y += GRAVITY * delta
        elif _control_just_pressed("qa_jump") and not dropping:
            body.velocity.y = JUMP_SPEED
        body.move_and_slide()
        _update_status()
        return
    if mode != "alive":
        body.velocity.x = 0
        if not body.is_on_floor():
            body.velocity.y += GRAVITY * delta
        body.move_and_slide()
        _update_status()
        return

    var direction := _control_axis("qa_left", "qa_right")
    var grounded := body.is_on_floor()
    if _control_just_pressed("qa_crouch"):
        var now := Time.get_ticks_msec()
        if grounded and now - last_down_ms <= 350:
            for i in range(body.get_slide_collision_count()):
                var collider := body.get_slide_collision(i).get_collider()
                if _is_drop_platform(collider):
                    drop_platform = collider as PhysicsBody2D
                    if stage_character_index >= 0:
                        _stage_drop_begin(drop_platform)
                    else:
                        body.add_collision_exception_with(drop_platform)
                    dropping = true
                    _set_crouch_shape(false)
                    if transition != "skill_whirlwind":
                        transition = ""
                    body.velocity.y = 30
                    grounded = false
                    notice = "QA drop through one-way platform"
                    break
        last_down_ms = now
    if not grounded:
        body.velocity.y += GRAVITY * delta

    if selected == 2 and transition in ["bow_draw", "bow_hold"]:
        body.velocity.x = 0
        if not grounded or not _control_pressed("qa_attack"):
            if grounded and transition == "bow_hold":
                transition = "bow_release"
                current.play("bow_release")
                notice = "Bow release animation only; projectile is phase 2"
            else:
                transition = ""
                notice = "Bow draw canceled before full hold"
        elif transition == "bow_hold":
            var aim := "aim_hold_up" if _control_pressed("qa_jump") else ("aim_hold_down" if _control_pressed("qa_crouch") else "aim_hold_forward")
            _ensure_animation(aim)

    if _control_just_pressed("qa_kick") and selected == 2 and grounded and transition in ["", "bow_draw", "bow_hold"]:
        transition = "kick"
        body.velocity.x = 0
        current.play("kick")
        notice = "Grounded kick animation only"
    elif _attack_requested() and grounded and not crouched and transition == "":
        if selected == 2:
            transition = "bow_draw"
            body.velocity.x = 0
            current.play("bow_draw")
            notice = "Hold J through draw; W/S changes aim pose"
        else:
            _start_attack(direction, grounded)
    elif _attack_requested() and not grounded and transition in ["", "jump"] and selected != 2:
        _start_attack(direction, grounded)

    if _dash_requested() and grounded and transition in ["", "attack"]:
        _begin_dash()

    if transition == "dash":
        body.velocity.x = facing * DASH_SPEED * minf(delta, dash_left) / delta if dash_left > 0 and delta > 0 else 0.0
        dash_left = maxf(0, dash_left - delta)
    elif transition in ["bow_draw", "bow_hold", "bow_release", "kick", "sneak", "sneak_reverse", "crouched", "stand_up", "stand_reverse"]:
        body.velocity.x = 0
    else:
        body.velocity.x = direction * _get_move_speed()
        if transition == "attack":
            _update_attack_variant(direction, grounded)
        elif direction != 0:
            facing = 1 if direction > 0 else -1
            current.flip_h = facing < 0

    if transition == "" and grounded and _control_pressed("qa_crouch"):
        transition = "sneak"
        body.velocity.x = 0
        _set_crouch_shape(true)
        current.play("sneak", CROUCH_ANIMATION_SPEED)
    elif transition == "sneak" and not _control_pressed("qa_crouch") and _can_stand():
        _set_crouch_shape(false)
        transition = "sneak_reverse"
        current.play("sneak", -CROUCH_ANIMATION_SPEED, true)
    elif transition == "sneak_reverse" and _control_pressed("qa_crouch"):
        _set_crouch_shape(true)
        transition = "sneak"
        current.play("sneak", CROUCH_ANIMATION_SPEED)
    elif transition == "stand_up" and _control_pressed("qa_crouch"):
        _set_crouch_shape(true)
        transition = "stand_reverse"
        current.play("stand_up", -CROUCH_ANIMATION_SPEED, true)
    elif transition == "stand_reverse" and not _control_pressed("qa_crouch") and _can_stand():
        _set_crouch_shape(false)
        transition = "stand_up"
        current.play("stand_up", CROUCH_ANIMATION_SPEED)
    elif transition == "crouched" and not _control_pressed("qa_crouch"):
        if _can_stand():
            _set_crouch_shape(false)
            transition = "stand_up"
            current.play("stand_up", CROUCH_ANIMATION_SPEED)
        else:
            notice = "Cannot stand: overhead clearance blocked"
    if transition == "" and grounded and (_control_just_pressed("qa_jump") or _control_pressed("qa_jump")):
        body.velocity.y = JUMP_SPEED
        transition = "jump"
        current.play("jump")

    body.move_and_slide()
    if transition == "dash" and dash_left <= 0.0:
        transition = ""
    if transition == "" or transition == "jump":
        if not body.is_on_floor():
            if body.velocity.y >= 0:
                transition = ""
                _ensure_animation("fall")
            elif current.animation != &"jump":
                _ensure_animation("jump")
        elif transition == "jump":
            transition = ""
            _ensure_animation("move" if absf(direction) > 0.1 else "idle")
        else:
            _ensure_animation("move" if absf(direction) > 0.1 else "idle")
    _update_status()

func _begin_dash() -> void:
    if dash_pointer_direction != 0.0:
        facing = int(signf(dash_pointer_direction))
        current.flip_h = facing < 0
    transition = "dash"
    dash_left = DASH_MOVE_SECONDS
    dash_cooldown_timer.start(DASH_COOLDOWN_SECONDS)
    current.play("dash", DASH_ANIMATION_SPEED)

func _start_attack(direction: float, grounded: bool) -> void:
    attack_facing = facing
    var action := _attack_variant(direction, grounded)
    if not current.sprite_frames.has_animation(action):
        notice = "Unavailable QA animation: " + action
        return
    transition = "attack"
    current.play(action)
    notice = "Basic attack body only; no hit or projectile"

func _attack_variant(direction: float, grounded: bool) -> String:
    if not grounded:
        return "attack_airborne"
    if absf(direction) < 0.1:
        return "attack"
    return "attack_move_forward" if signf(direction) == attack_facing else "attack_move_backward"

func _update_attack_variant(direction: float, grounded: bool) -> void:
    var target := _attack_variant(direction, grounded)
    if not current.sprite_frames.has_animation(target):
        notice = "Unavailable QA animation: " + target
        transition = ""
        return
    if target != current.animation:
        var old_count := current.sprite_frames.get_frame_count(current.animation)
        var progress := (float(current.frame) + current.frame_progress) / float(old_count)
        current.play(target)
        var new_count := current.sprite_frames.get_frame_count(target)
        var new_phase := minf(progress * new_count, float(new_count) - 0.001)
        current.frame = int(new_phase)
        current.frame_progress = fposmod(new_phase, 1.0)

func _animation_looped(sprite: AnimatedSprite2D) -> void:
    if sprite == current and not previewing and transition == "attack" and not _control_pressed("qa_attack"):
        transition = ""

func _ensure_animation(action: String) -> void:
    if current.animation != action and current.sprite_frames.has_animation(action):
        current.play(action)

func _animation_finished(sprite: AnimatedSprite2D) -> void:
    if sprite != current or previewing:
        return
    match transition:
        "down":
            mode = "downed"
            transition = ""
            current.play("downed_loop")
        "revived":
            mode = "alive"
            if crouched:
                # Let the next physics tick check clearance before restoring
                # the standing collision shape after a crouched down event.
                transition = "crouched"
                current.play("sneak")
                current.frame = current.sprite_frames.get_frame_count("sneak") - 1
                current.pause()
            else:
                transition = ""
                current.play("idle")
        "sneak":
            transition = "crouched"
        "stand_reverse":
            transition = "crouched"
        "sneak_reverse":
            transition = ""
            current.play("idle")
        "bow_draw":
            if _control_pressed("qa_attack") and body.is_on_floor():
                transition = "bow_hold"
                current.play("aim_hold_forward")
            else:
                transition = ""
        "attack":
            if _control_pressed("qa_attack") and mode == "alive":
                current.stop()
                _start_attack(_control_axis("qa_left", "qa_right"), body.is_on_floor())
            else:
                transition = ""
        "kick":
            if _control_pressed("qa_kick") and mode == "alive" and body.is_on_floor() and not crouched:
                current.stop()
                current.play("kick")
            else:
                transition = ""
        "stand_up", "bow_release":
            transition = ""
        "jump":
            transition = ""

func _update_status() -> void:
    if status == null or selected < 0:
        return
    var class_name_text: String = catalog[NAMES[selected]].class
    var action: String = current.animation
    var action_record: Dictionary = catalog[NAMES[selected]].actions.get(action, {})
    var review := " [REVIEW]" if String(action_record.get("status", "")).contains("review") else " [QA]"
    status.text = "Selected: " + class_name_text + " | " + mode + " | " + action + review + " | " + notice
