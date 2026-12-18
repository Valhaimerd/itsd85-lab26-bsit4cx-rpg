extends "res://scripts/characters/priest/priest_skill_qa.gd"

# Local QA values; balance and final enemy status integration are not settled.
const FROST_PREP := BASE_STATS.FROST_FORMATION_SECONDS
const FROST_CHARGE := BASE_STATS.ICE_LANCE_CHARGE_SECONDS
const FROST_RECOVERY := 0.45
const FROST_RANGE := 650.0
const NOVA_RADIUS := 240.0
const BLIZZARD_RADIUS := 160.0
const BLIZZARD_HEIGHT := 160.0
const BLIZZARD_CLOUD_HEIGHT := (BLIZZARD_HEIGHT + 90.0) * 2.2
const BLIZZARD_TERRAIN := preload("res://scripts/area_projectile_terrain.gd")
const FROZEN_SCALE := 2.8
const FROZEN_BASE_OFFSET := Vector2(0, -8)
const FROST_TINT := Color(0.94, 0.97, 1.0, 1.0)
const ICICLE_SPEED := 650.0
const LANCE_MIN_SPEED := 600.0
const LANCE_MAX_SPEED := 900.0
const WINTER_COOLDOWN := 10.0
const WEAPON_SKILL_SLOT := 0
const BLIZZARD_SLOW_DURATION := 3.0
const FROST_NAMES := ["Icicle", "Frost Nova", "Ice Lance", "Blizzard"]
const FORMATIONS := ["icicle_formation", "nova_mini_formation", "lance_mini_formation", "blizzard_mini_formation"]
const HOLDS := ["icicle_hold", "nova_mini_hold", "lance_charge_hold", "blizzard_mini_hold"]
# Pearl centers in the native Channeling sheet, split into the two casting clips.
const STAFF_HEAD_ENTER := [Vector2(52, 30), Vector2(52, 29)]
const STAFF_HEAD_HOLD := [Vector2(52, 29.5), Vector2(52, 29), Vector2(52, 29.5), Vector2(52, 29.5), Vector2(52, 29.5), Vector2(52, 29.5)]

var frost_fx: AnimatedSprite2D
var frost_target := Vector2.ZERO
var frost_target_valid := false
var frost_queue := -1
var frost_queue_order := -1
var winter_ready := false
var winter_cooldown := 0.0
var frost_states := {}
var delayed_freezes: Array[Dictionary] = []
var storms: Array[Dictionary] = []
var blizzard_active: bool:
    get: return lan_blizzard_active if lan_replica else not storms.is_empty()
    set(value): lan_blizzard_active = value
var lan_blizzard_active := false

func _ready() -> void:
    var indicator_material := CanvasItemMaterial.new()
    indicator_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = indicator_material
    super._ready()
    var data: Dictionary = CLASS_CATALOG.skill_manifest(&"frost_mage")
    skill_assets = data.assets
    skill_icons = data.icons
    select_character(6)
    class_audio.spatial_enabled = true
    body.position = Vector2(410, 560)
    for i in range(NAMES.size()):
        if sprites[i] != null:
            sprites[i].visible = i == 6
    for ally in living_allies:
        ally.queue_free()
    living_allies.clear()
    for action in ["cast_enter", "cast_hold", "cast_release"]:
        var spec: Dictionary = skill_assets[action]
        var texture := load(spec.path) as Texture2D
        var frames := current.sprite_frames
        if frames.has_animation(action):
            frames.remove_animation(action)
        frames.add_animation(action)
        frames.set_animation_speed(action, spec.fps)
        frames.set_animation_loop(action, spec.loop)
        for index in spec.indices:
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(int(index) * 64, 0, 64, 64)
            frames.add_frame(action, atlas)
    current.frame_changed.connect(_position_frost_formation)
    skill_note = "Frost Mage QA: temporary values"

func _physics_process(delta: float) -> void:
    winter_cooldown = maxf(0.0, winter_cooldown - delta)
    _advance_frost_status(delta)
    _advance_storms(delta)
    super._physics_process(delta)

func _input(event: InputEvent) -> void:
    if stage_character_index >= 0:
        return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        cancel_skill()
        skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
        for cue in class_audio.cues:
            class_audio.stop_cue(cue)
        winter_ready = false
        winter_cooldown = 0.0
        delayed_freezes.clear()
        for state in frost_states.values():
            var enemy = state.enemy.get_ref()
            if is_instance_valid(enemy):
                if "patrol" in enemy: enemy.patrol = state.get("patrol", enemy.patrol)
                if "slow_left" in enemy: enemy.slow_left = 0.0
                if state.has("base_self_modulate"):
                    enemy.self_modulate = state.base_self_modulate
            for key in ["freeze_fx", "chill_fx"]:
                if is_instance_valid(state.get(key)):
                    state[key].queue_free()
        frost_states.clear()
        for storm in storms:
            storm.active = false
            if is_instance_valid(storm.cloud):
                storm.cloud.queue_free()
        storms.clear()
        for child in get_children():
            if child.get_script() == preload("res://scripts/frost_projectile.gd") and child.kind == "shard":
                child.queue_free()
    super._input(event)

func _eligible(slot: int) -> bool:
    return (slot != 3 or storms.is_empty()) and super._eligible(slot)

func target_range_for_skill(_slot: int) -> float:
    return FROST_RANGE

func _lance_platform_exclusions() -> Array[RID]:
    return preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(self)

func _frost_skill_delivered(slot: int) -> void:
    if slot > WEAPON_SKILL_SLOT and slot < SKILL_ACTIONS.size() and winter_cooldown <= 0.0:
        winter_ready = true

func _frost_skill_hit(slot: int, enemy: Node2D) -> void:
    if slot != WEAPON_SKILL_SLOT or not winter_ready:
        return
    winter_ready = false
    winter_cooldown = WINTER_COOLDOWN
    _apply_freeze(enemy, 2.0)

func _staff_tip_global() -> Vector2:
    # Frost's registry records x=50, y=24–25 during channeling.
    var tip := Vector2(50, 24 if current.animation == &"cast_hold" and current.frame < 2 else 25)
    var local := tip - Vector2(32, 32) + current.offset
    if current.flip_h:
        local.x = -local.x
    return current.to_global(local)

func _staff_head_global() -> Vector2:
    var head: Vector2 = STAFF_HEAD_ENTER[current.frame] if current.animation == &"cast_enter" else STAFF_HEAD_HOLD[current.frame]
    var local := head - Vector2(32, 32) + current.offset
    if current.flip_h:
        local.x = -local.x
    return current.to_global(local)

func _position_frost_formation() -> void:
    if not is_instance_valid(frost_fx) or current.animation not in [&"cast_enter", &"cast_hold"]:
        return
    var spec: Dictionary = skill_assets[String(frost_fx.animation)]
    frost_fx.scale = Vector2.ONE * 2.0 * float(spec.get("draw_scale", 1.0))
    frost_fx.flip_h = current.flip_h
    var pivot: Array = spec.get("staff_pivot_native", [32, 32])
    var pivot_offset := Vector2(pivot[0], pivot[1]) - Vector2(32, 32)
    if frost_fx.flip_h:
        pivot_offset.x = -pivot_offset.x
    frost_fx.global_position += _staff_head_global() - frost_fx.to_global(pivot_offset)

func _handle_skill_input(delta: float) -> void:
    for slot in range(4):
        var action: String = SKILL_ACTIONS[slot]
        var held := _control_pressed(action)
        var pressed := _control_just_pressed(action)
        var released := _control_just_released(action)
        if not held and not released:
            suppressed_slots[slot] = false
        if pressed:
            press_serial += 1
            press_order[slot] = press_serial
            aiming_slots[slot] = true
            keyboard_cursor_active[slot] = false
            if not suppressed_slots[slot] and _eligible(slot):
                if transition == "" and active_slot < 0:
                    _begin_frost(slot)
                elif _frost_remaining() <= 0.2 and press_order[slot] > frost_queue_order:
                    frost_queue = slot
                    frost_queue_order = press_order[slot]
        elif held and active_slot != slot and not suppressed_slots[slot] and _eligible(slot) and _frost_remaining() <= 0.2 and press_order[slot] > frost_queue_order:
            frost_queue = slot
            frost_queue_order = press_order[slot]
        if held and active_slot == 3:
            _update_frost_target(delta)
        if released:
            aiming_slots[slot] = false
            if frost_queue == slot:
                frost_queue = -1
                frost_queue_order = -1
            if active_slot == slot and transition == "rogue_frost_aim":
                if slot == 3:
                    _update_frost_target(0.0)
                _release_frost(slot)
            skill_aim[slot] = Vector2.ZERO
            skill_world[slot] = Vector2.ZERO
    if transition == "" and active_slot < 0 and frost_queue >= 0:
        var slot := frost_queue
        frost_queue = -1
        frost_queue_order = -1
        if _eligible(slot) and _control_pressed(SKILL_ACTIONS[slot]):
            _begin_frost(slot)

func _frost_remaining() -> float:
    if transition == "rogue_frost_recovery":
        return maxf(0.0, FROST_RECOVERY - skill_time)
    return _remaining_current()

func _begin_frost(slot: int) -> void:
    _class_cue("formation")
    active_slot = slot
    transition = "rogue_frost_aim"
    skill_time = 0.0
    body.velocity.x = 0.0
    current.play("cast_enter")
    frost_fx = _make_effect(FORMATIONS[slot])
    body.add_child(frost_fx)
    frost_fx.play(FORMATIONS[slot])
    _position_frost_formation()
    skill_progress_started.emit(skill_icons[FROST_NAMES[slot]].path, SKILL_ACTIONS[slot])
    if slot == 3:
        _update_frost_target(0.0)
    skill_note = "Preparing " + FROST_NAMES[slot]

func _frost_projectile_origin() -> Vector2:
    return _formation_projectile_origin(frost_fx, _staff_tip_global())

func _release_frost(slot: int) -> void:
    var cast_ready := skill_time >= FROST_PREP
    var progress := clampf((skill_time - FROST_PREP) / FROST_CHARGE, 0.0, 1.0) if slot == 2 and cast_ready else minf(skill_time / FROST_PREP, 1.0)
    skill_progress_finished.emit(progress, cast_ready)
    if not cast_ready or (slot == 3 and not frost_target_valid):
        _cancel_frost()
        return
    var direction := _input_direction(slot)
    if direction.length() < 0.1:
        direction = Vector2(facing, 0)
    _face_aim_direction(direction if slot != 3 else frost_target - body.global_position)
    _class_cue("release")
    var origin := Vector2.ZERO
    if slot in [0, 2]:
        _position_frost_formation()
        origin = _frost_projectile_origin()
    _clear_frost_fx()
    if slot in [0, 2]:
        var projectile := preload("res://scripts/frost_projectile.gd").new()
        add_child(projectile)
        projectile.launch(self, "icicle" if slot == WEAPON_SKILL_SLOT else "lance", slot, origin, direction, progress)
    elif slot == 1:
        _frost_nova(collision.global_position)
    else:
        _start_storm(frost_target)
    _frost_skill_delivered(slot)
    if slot != 3:
        _queue_action_cooldown(slot, 2.0 if slot == 0 else 8.0)
    current.play("cast_release", 0.8 / FROST_RECOVERY)
    transition = "rogue_frost_recovery"
    skill_time = 0.0

func _step_skill(delta: float) -> void:
    if not transition.begins_with("rogue_frost_"):
        super._step_skill(delta)
        return
    if transition == "rogue_frost_aim" and not body.is_on_floor():
        skill_progress_finished.emit(minf(skill_time / FROST_PREP, 1.0), false)
        _cancel_frost()
        return
    skill_time += delta * animation_rate
    body.velocity.x = 0.0
    if not body.is_on_floor():
        body.velocity.y += GRAVITY * delta
    body.move_and_slide()
    if transition == "rogue_frost_recovery":
        if skill_time >= FROST_RECOVERY:
            _cancel_frost()
        return
    if active_slot in [0, 2]:
        _face_aim_direction(_input_direction(active_slot))
    elif active_slot == 3 and frost_target_valid:
        _face_aim_direction(frost_target - body.global_position)
    if skill_time >= 0.25 and current.animation == &"cast_enter":
        current.play("cast_hold")
    var progress := clampf((skill_time - FROST_PREP) / FROST_CHARGE, 0.0, 1.0) if active_slot == 2 and skill_time >= FROST_PREP else minf(skill_time / FROST_PREP, 1.0)
    skill_progress_changed.emit(progress)
    if is_instance_valid(frost_fx):
        if skill_time >= FROST_PREP and frost_fx.animation != HOLDS[active_slot]:
            var hold: String = HOLDS[active_slot]
            var frames := SpriteFrames.new()
            frames.remove_animation("default")
            _add_skill_animation(frames, hold)
            frost_fx.sprite_frames = frames
            frost_fx.play(hold)
            var frame_y_offsets: Array = skill_assets[hold].get("frame_y_offsets", [])
            if not frame_y_offsets.is_empty():
                frost_fx.frame_changed.connect(_align_miniature_frame.bind(frost_fx, frame_y_offsets))
                _align_miniature_frame(frost_fx, frame_y_offsets)
        _position_frost_formation()

func _align_miniature_frame(sprite: AnimatedSprite2D, frame_y_offsets: Array) -> void:
    sprite.offset.y = float(frame_y_offsets[sprite.frame]) if sprite.frame < frame_y_offsets.size() else 0.0

func _clear_frost_fx() -> void:
    if is_instance_valid(frost_fx):
        frost_fx.queue_free()
    frost_fx = null

func _cancel_frost() -> void:
    _finish_action_cooldown()
    if transition == "rogue_frost_aim":
        class_audio.stop_cue("formation")
    _clear_frost_fx()
    active_slot = -1
    transition = ""
    current.play("idle")
    skill_note = "Frost Mage QA: temporary values"

func cancel_skill() -> void:
    frost_queue = -1
    frost_queue_order = -1
    if transition == "rogue_frost_aim":
        skill_progress_finished.emit(minf(skill_time / FROST_PREP, 0.99), false)
        _cancel_frost()
    super.cancel_skill()

func cancel_skill_gesture(slot: int) -> void:
    if active_slot >= 0 and active_slot != slot:
        if frost_queue == slot:
            frost_queue = -1
            frost_queue_order = -1
        aiming_slots[slot] = false
        suppressed_slots[slot] = true
    else:
        cancel_skill()

func _ensure_animation(action: String) -> void:
    if action == "fall" and current.sprite_frames.has_animation(&"fall_entry"):
        if current.animation == &"fall_entry" and current.is_playing():
            return
        if current.animation == &"jump" and current.frame == current.sprite_frames.get_frame_count(&"jump") - 1:
            current.play(&"fall_entry")
            return
    super._ensure_animation(action)

func _animation_finished(sprite: AnimatedSprite2D) -> void:
    if sprite == current and transition == "attack" and frost_queue >= 0:
        transition = ""
        current.play("idle")
        return
    super._animation_finished(sprite)

func _animation_looped(sprite: AnimatedSprite2D) -> void:
    if sprite == current and transition == "attack" and frost_queue >= 0:
        transition = ""
        current.play("idle")
        return
    super._animation_looped(sprite)

func _release_daggers(_aim: Vector2) -> void:
    _class_cue("staff_swing")
    _play_effect_at("basic_motion", body.global_position + Vector2(facing * 52, -44))
    for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if preload("res://scripts/class_hit_knockback.gd").overlaps(body, enemy, facing, 20, 80, -60, 0) and _combat_hit(enemy, BASE_STATS.PHYSICAL_DAMAGE[selected]):
            preload("res://scripts/class_hit_knockback.gd").push(enemy, facing, BASE_STATS.STAFF_STRIKE_KNOCKBACK)
            _class_cue("staff_hit", enemy.global_position)
            _play_effect_at("basic_impact", enemy.global_position + Vector2(0, -40))

func _frost_projectile_hit(slot: int, kind: String, point: Vector2, collider: Object, charge := 0.0, direction := Vector2.RIGHT, terminal := true) -> void:
    if terminal:
        _class_cue(kind, point)
        var impact := _play_effect_at(kind + "_impact", point)
        if kind == "lance":
            impact.flip_h = false
            impact.rotation = direction.angle()
            impact.speed_scale = 1.5
            if is_instance_valid(collider) and collider is Node2D and collider.is_in_group("rogue_test_enemies"):
                impact.reparent(collider, true)
    if not is_instance_valid(collider) or not collider.is_in_group("rogue_test_enemies") or not collider.alive:
        return
    if _combat_hit(collider, BASE_STATS.ICICLE_DAMAGE if kind == "icicle" else lerpf(14.0, 28.0, charge)):
        preload("res://scripts/class_hit_knockback.gd").skill_push(collider, direction.x if absf(direction.x) > 0.001 else float(facing), 1.0)
        if kind == "lance" and not terminal:
            _class_cue("icicle", point)
        if kind == "icicle":
            _apply_chill(collider, 3.0)
        else:
            delayed_freezes.append({"target": weakref(collider), "left": 0.8})
        _frost_skill_hit(slot, collider)

func _frost_nova(center: Vector2) -> void:
    _class_cue("nova")
    var effect := _play_effect_at("nova_burst_and_fade", center)
    effect.scale = Vector2.ONE * (NOVA_RADIUS * 2.0 / 54.0)
    for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if enemy.alive and _combat_target_distance(enemy, center, Vector2.ZERO) <= NOVA_RADIUS and _combat_hit(enemy, BASE_STATS.FROST_NOVA_DAMAGE):
            preload("res://scripts/class_hit_knockback.gd").skill_push_from(enemy, center, facing, 1.0)
            _apply_freeze(enemy, 2.0)

func _apply_chill(enemy: Node2D, duration: float) -> void:
    if enemy.has_method("apply_slow") and "statuses" in enemy and is_instance_valid(enemy.statuses):
        enemy.apply_slow(duration, 0.5)
        if not is_instance_valid(enemy.statuses.visuals.get("slow")):
            var shared_fx := _make_effect("chilling")
            enemy.add_child(shared_fx)
            shared_fx.position = Vector2(0, -40)
            shared_fx.play("chilling")
            enemy.statuses.visuals["slow"] = shared_fx
        return
    var state: Dictionary = frost_states.get(enemy.get_instance_id(), {"enemy": weakref(enemy), "chill": 0.0, "freeze": 0.0, "gate": 0.0})
    if not state.has("base_self_modulate"):
        state.base_self_modulate = enemy.self_modulate
    state.chill = maxf(state.chill, duration)
    enemy.self_modulate = state.base_self_modulate * FROST_TINT
    if enemy.has_method("apply_slow"): enemy.apply_slow(duration, 0.5)
    if "slow_left" in enemy: enemy.slow_left = maxf(enemy.slow_left, duration)
    if not is_instance_valid(state.get("chill_fx")):
        var fx := _make_effect("chilling")
        enemy.add_child(fx)
        fx.position = Vector2(0, -40)
        fx.play("chilling")
        state.chill_fx = fx
    frost_states[enemy.get_instance_id()] = state

func _apply_freeze(enemy: Node2D, duration: float) -> void:
    if not is_instance_valid(enemy) or not enemy.alive:
        return
    if enemy.has_method("is_freeze_immune") and enemy.is_freeze_immune():
        return
    if enemy.has_method("apply_freeze") and "statuses" in enemy and is_instance_valid(enemy.statuses):
        enemy.apply_freeze(duration)
        if enemy.statuses.has_status("freeze") and not is_instance_valid(enemy.statuses.visuals.get("freeze")):
            var shared_fx := _start_frozen_appearance(enemy)
            enemy.statuses.set_status_visual("freeze", shared_fx, _play_frozen_crumble.bind(enemy))
        return
    var state: Dictionary = frost_states.get(enemy.get_instance_id(), {"enemy": weakref(enemy), "chill": 0.0, "freeze": 0.0, "gate": 0.0})
    if not state.has("base_self_modulate"):
        state.base_self_modulate = enemy.self_modulate
    enemy.self_modulate = state.base_self_modulate * FROST_TINT
    if state.freeze <= 0.0:
        if "patrol" in enemy:
            state.patrol = enemy.patrol
            enemy.patrol = false
        state.freeze_fx = _start_frozen_appearance(enemy)
    state.freeze = maxf(state.freeze, duration)
    frost_states[enemy.get_instance_id()] = state

func _start_frozen_appearance(enemy: Node2D) -> AnimatedSprite2D:
    var fx := _make_effect("frozen_appearance")
    fx.scale = Vector2.ONE * FROZEN_SCALE
    fx.offset = FROZEN_BASE_OFFSET
    enemy.add_child(fx)
    fx.play("frozen_appearance")
    return fx

func _play_frozen_crumble(enemy: Node2D) -> void:
    if not is_instance_valid(enemy) or not enemy.alive:
        return
    var fx := _make_effect("frozen_crumble")
    # The 43-pixel opening is half a pixel left of the held 42-pixel spike cluster.
    fx.scale = Vector2(42.0 / 43.0, 1.0) * FROZEN_SCALE
    fx.offset = FROZEN_BASE_OFFSET + Vector2(0.5, 0)
    add_child(fx)
    fx.global_position = enemy.global_position
    fx.animation_finished.connect(fx.queue_free)
    fx.play("frozen_crumble")

func _advance_frost_status(delta: float) -> void:
    for job in delayed_freezes.duplicate():
        job.left -= delta
        if job.left <= 0.0:
            var target = job.target.get_ref()
            if is_instance_valid(target) and target.alive:
                _apply_freeze(target, 2.0)
            delayed_freezes.erase(job)
    for key in frost_states.keys():
        var state: Dictionary = frost_states[key]
        var enemy = state.enemy.get_ref()
        if not is_instance_valid(enemy) or not enemy.alive:
            if is_instance_valid(enemy) and state.has("base_self_modulate"):
                enemy.self_modulate = state.base_self_modulate
            for fx_key in ["freeze_fx", "chill_fx"]:
                if is_instance_valid(state.get(fx_key)):
                    state[fx_key].queue_free()
            frost_states.erase(key)
            continue
        state.gate = maxf(0.0, state.gate - delta)
        state.chill = maxf(0.0, state.chill - delta)
        if state.chill == 0.0 and is_instance_valid(state.get("chill_fx")):
            state.chill_fx.queue_free()
            state.chill_fx = null
        if state.freeze > 0.0:
            state.freeze = maxf(0.0, state.freeze - delta)
            if state.freeze == 0.0:
                if "patrol" in enemy: enemy.patrol = state.get("patrol", false)
                if is_instance_valid(state.get("freeze_fx")):
                    state.freeze_fx.queue_free()
                _play_frozen_crumble(enemy)
        if state.chill <= 0.0 and state.freeze <= 0.0 and state.has("base_self_modulate"):
            enemy.self_modulate = state.base_self_modulate
            state.erase("base_self_modulate")

func _update_frost_target(delta: float) -> void:
    var origin := body.global_position + Vector2(0, -40)
    var axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
    var point := skill_world[3]
    if skill_aim[3].length() <= 12.0:
        if axis.length() > 0.2:
            if not keyboard_cursor_active[3]:
                keyboard_cursor[3] = origin
                keyboard_cursor_active[3] = true
            keyboard_cursor[3] = origin + (keyboard_cursor[3] + axis.normalized() * 450.0 * delta - origin).limit_length(FROST_RANGE)
        point = keyboard_cursor[3] if keyboard_cursor_active[3] else origin
    point = origin + (point - origin).limit_length(FROST_RANGE)
    var hit := BLIZZARD_TERRAIN.landing_surface(get_world_2d().direct_space_state, point)
    frost_target_valid = not hit.is_empty() and origin.distance_to(hit.position) <= FROST_RANGE
    frost_target = hit.position if frost_target_valid else point

func _storm_area(at: Vector2) -> Rect2:
    return Rect2(at + Vector2(-BLIZZARD_RADIUS, -BLIZZARD_HEIGHT), Vector2(BLIZZARD_RADIUS * 2.0, BLIZZARD_HEIGHT))

func _start_storm(at: Vector2) -> void:
    var sound: AudioStreamPlayer = class_audio.play_cue("blizzard", at)
    var cloud := _make_effect("blizzard_cloud_creation")
    add_child(cloud)
    cloud.global_position = at + Vector2(0, -BLIZZARD_CLOUD_HEIGHT)
    # The approved cloud's creation endpoint has a 53-pixel visible width.
    cloud.scale = Vector2.ONE * (BLIZZARD_RADIUS * 2.0 / 53.0)
    cloud.play("blizzard_cloud_creation")
    cloud.animation_finished.connect(func():
        if is_instance_valid(cloud) and cloud.animation == &"blizzard_cloud_creation":
            var frames := SpriteFrames.new()
            frames.remove_animation("default")
            _add_skill_animation(frames, "blizzard_cloud_loop")
            cloud.sprite_frames = frames
            cloud.play("blizzard_cloud_loop"))
    storms.append({"position": at, "left": 18.0, "emit": 0.0, "pending_shards": [], "cloud": cloud, "sound": sound, "variant": 0, "active": true})

func _advance_storms(delta: float) -> void:
    for storm in storms.duplicate():
        storm.left -= delta
        if storm.left <= 0.0:
            storm.active = false
            if is_instance_valid(storm.sound):
                class_audio.fade_player(storm.sound, 0.3)
            if is_instance_valid(storm.cloud):
                var frames := SpriteFrames.new()
                frames.remove_animation("default")
                _add_skill_animation(frames, "blizzard_cloud_disappearance")
                storm.cloud.sprite_frames = frames
                storm.cloud.play("blizzard_cloud_disappearance")
                storm.cloud.animation_finished.connect(storm.cloud.queue_free, CONNECT_ONE_SHOT)
            storms.erase(storm)
            if storms.is_empty():
                skill_cooldowns[3] = 12.0
            continue
        for i in range(storm.pending_shards.size()):
            storm.pending_shards[i] -= delta
        storm.emit -= delta
        while storm.emit <= 0.0:
            _emit_blizzard_shard(storm)
            storm.pending_shards.append(storm.emit + 0.1)
            storm.emit += randf_range(0.20, 0.30)
        for delay in storm.pending_shards.duplicate():
            if delay <= 0.0:
                _emit_blizzard_shard(storm)
                storm.pending_shards.erase(delay)

func _blizzard_shard_hit(enemy: Node2D, direction := Vector2.DOWN) -> void:
    if not enemy.alive or not _combat_hit(enemy, 4.0):
        return
    preload("res://scripts/class_hit_knockback.gd").skill_push(enemy, direction.x if absf(direction.x) > 0.001 else float(facing), 1.0)
    _apply_chill(enemy, BLIZZARD_SLOW_DURATION)

func _emit_blizzard_shard(storm: Dictionary) -> void:
    var center: Vector2 = storm.position
    var column := center + Vector2(randf_range(-BLIZZARD_RADIUS, BLIZZARD_RADIUS), 0)
    var landing := BLIZZARD_TERRAIN.landing_surface(get_world_2d().direct_space_state, column)
    if landing.is_empty():
        return
    var variant: int = int(storm.variant) % 4 + 1
    storm.variant += 1
    var area := _storm_area(Vector2(center.x, landing.position.y))
    var shard := preload("res://scripts/frost_projectile.gd").new()
    add_child(shard)
    shard.launch_shard(self, Vector2(column.x, center.y - BLIZZARD_CLOUD_HEIGHT + 60.0), area, storm, variant)

func _shard_sound(at: Vector2) -> void:
    var active := 0
    for player in class_audio.get_children():
        if player is AudioStreamPlayer and player.get_meta("cue", "") == "falling_ice" and player.playing and not player.is_queued_for_deletion():
            active += 1
    if active < 2:
        _class_cue("falling_ice", at)

func _update_camera_and_pointer(delta: float) -> void:
    if not _uses_local_aim():
        return
    var desired := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
    target_cursor.visible = false
    range_preview.visible = false
    area_preview.visible = false
    powder_guide.visible = false
    aim_pointer.visible = false
    if transition == "rogue_frost_aim":
        _style_skill_guides(active_slot, [target_cursor, range_preview, area_preview, powder_guide])
        if active_slot == 1:
            area_preview.show_area(collision.global_position, NOVA_RADIUS)
        elif active_slot == 3:
            target_cursor.show_at(frost_target, not frost_target_valid)
            if frost_target_valid:
                area_preview.show_landing_span(frost_target, BLIZZARD_RADIUS)
            var lead := frost_target - body.global_position
            desired.x = clampf(desired.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
            desired.y = clampf(desired.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
        else:
            var direction := _input_direction(active_slot)
            if direction == Vector2.ZERO:
                direction = Vector2(facing, 0)
            var power := clampf((skill_time - FROST_PREP) / FROST_CHARGE, 0.0, 1.0)
            var speed := ICICLE_SPEED if active_slot == 0 else lerpf(LANCE_MIN_SPEED, LANCE_MAX_SPEED, power)
            powder_guide.visible = true
            var excluded: Array[RID] = []
            if active_slot in [0, 2]:
                excluded = _lance_platform_exclusions()
            powder_guide.update_trajectory(get_world_2d().direct_space_state, _frost_projectile_origin(), direction * speed, 0.0, 2.0, 1.0 / Engine.physics_ticks_per_second, excluded, 1 | 4, 3 if active_slot == 2 else 1)
    $Camera2D.global_position = $Camera2D.global_position.lerp(desired + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))

func get_qa_status() -> String:
    var winter_status := "%.1fs" % winter_cooldown if winter_cooldown > 0.0 else ("READY" if winter_ready else "—")
    return "FROST MAGE AUDIO QA | WASD move • J attack • Shift dash • Z/X/C/V skills • Q cancel • E revive ally\nH damage • R reset • T down • Y revive • U ghost • I patrol\n%s | HP %.0f | Winter's Chill: %s" % [skill_note, test_health, winter_status]
