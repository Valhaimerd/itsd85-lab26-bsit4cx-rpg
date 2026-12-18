extends "res://scripts/characters/priest/priest_skill_qa.gd"

# Local QA values, not final balance.
const ARCANE_PREP := 0.8
const ARCANE_RECOVERY := 0.45
const BEAM_RANGE := BASE_STATS.ARCANE_BEAM_RANGE
const BEAM_WIDTH := 14.0 * 1.3
const BEAM_DURATION := 5.0
const MISSILE_COUNT := 12
const MISSILE_INTERVAL := 0.25
const BLINK_DISTANCE := 330.0
# 75% of the former circular area, rather than 75% of its radius.
const BLINK_RADIUS := 100.0 * 0.8660254037844386
const FISSILE_RADIUS := 100.0
const FISSILE_COOLDOWN := 3.0
const ARCANE_NAMES := ["Arcane Blast", "Arcane Missiles", "Arcane Beam", "Burst Blink"]
const MINI_PREFIX := ["blast", "missiles", "beam"]

var fissile_cooldown := 0.0
var arcane_target: Node2D
var arcane_fx: AnimatedSprite2D
var beam_start: AnimatedSprite2D
var beam_line: Line2D
var beam_wall_impact: AnimatedSprite2D
var beam_impacts: Dictionary = {}
var beam_tiles: Array[ImageTexture] = []
var arcane_tick := 0.0
var arcane_channel_time := 0.0
var arcane_missiles_launched := 0
var blink_aiming := false
var arcane_queued := -1
var arcane_queued_order := -1
# QA status hooks; real player crowd-control integration remains a later step.
var arcane_rooted := false
var arcane_slowed := false
var arcane_stunned := false
var arcane_frozen := false

func _ready() -> void:
    var indicator_material := CanvasItemMaterial.new()
    indicator_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = indicator_material
    super._ready()
    var data: Dictionary = CLASS_CATALOG.skill_manifest(&"arcane_mage")
    skill_assets = data.assets
    skill_icons = data.icons
    var beam_image := (load(skill_assets.beam_beam_body.path) as Texture2D).get_image()
    for frame in range(8):
        beam_tiles.append(ImageTexture.create_from_image(beam_image.get_region(Rect2i(frame * 64 + 14, 29, 36, 7))))
    select_character(7)
    body.position = Vector2(410, 560)
    for i in range(NAMES.size()):
        if sprites[i] != null:
            sprites[i].visible = i == 7
    for ally in living_allies:
        ally.queue_free()
    living_allies.clear()
    for action in ["cast_enter", "cast_hold", "cast_release"]:
        var spec: Dictionary = skill_assets[action]
        var frames := current.sprite_frames
        if frames.has_animation(action):
            frames.remove_animation(action)
        frames.add_animation(action)
        frames.set_animation_speed(action, spec.fps)
        frames.set_animation_loop(action, spec.loop)
        var texture := load(spec.path) as Texture2D
        for index in spec.indices:
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(int(index) * 64, 0, 64, 64)
            frames.add_frame(action, atlas)
    skill_note = "Arcane Mage QA: temporary values"

func _physics_process(delta: float) -> void:
    fissile_cooldown = maxf(0.0, fissile_cooldown - delta)
    super._physics_process(delta)

func _input(event: InputEvent) -> void:
    if stage_character_index >= 0:
        return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        cancel_skill()
        skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
        for cue in class_audio.cues:
            class_audio.stop_cue(cue)
        fissile_cooldown = 0.0
        arcane_rooted = false
        arcane_slowed = false
        arcane_stunned = false
        arcane_frozen = false
    super._input(event)

func _eligible(slot: int) -> bool:
    if arcane_stunned or arcane_frozen:
        return false
    if slot == 3:
        return mode == "alive" and not previewing and skill_cooldowns[slot] <= 0.0
    return super._eligible(slot)

func _attack_requested() -> bool:
    return _control_pressed("qa_attack") and not _control_pressed("qa_crouch") and not aiming_slots[0] and not aiming_slots[1] and not aiming_slots[2] and pending_skill.is_empty()

func target_range_for_skill(slot: int) -> float:
    match slot:
        1: return BASE_STATS.ARCANE_MISSILES_RANGE
        2: return BEAM_RANGE
    return BASE_STATS.ARCANE_BLAST_RANGE

func _staff_tip_offset() -> Vector2:
    # The approved channel sheet's runestone is around (50, 30); its first pose is at (51, 29).
    var gem := Vector2(51, 29) if current.animation == &"cast_enter" and current.frame == 0 else Vector2(50, 30)
    var offset := gem - Vector2(32, 32) + current.offset
    offset.x *= facing
    return current.position + offset * current.scale

func _handle_skill_input(delta: float) -> void:
    if _control_just_pressed(SKILL_ACTIONS[3]) and not suppressed_slots[3] and _eligible(3):
        if transition.begins_with("rogue_"):
            cancel_skill()
        suppressed_slots[3] = false
        aiming_slots[3] = true
        blink_aiming = true
        skill_note = "Aiming Burst Blink"
    if _control_just_released(SKILL_ACTIONS[3]) and blink_aiming:
        var blink_direction := _input_direction(3)
        blink_aiming = false
        aiming_slots[3] = false
        if _eligible(3):
            _perform_blink(blink_direction if blink_direction != Vector2.ZERO else Vector2(facing, 0))
        else:
            skill_note = "Blink unavailable"
        skill_aim[3] = Vector2.ZERO
        skill_world[3] = Vector2.ZERO
    for slot in range(4):
        if slot == 3:
            if not _control_pressed(SKILL_ACTIONS[slot]):
                suppressed_slots[slot] = false
            continue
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
            target_selector_moved[slot] = false
            keyboard_cursor_active[slot] = false
            if not suppressed_slots[slot] and _eligible(slot):
                if transition == "" and active_slot < 0:
                    _begin_arcane(slot)
                elif _arcane_remaining() <= 0.2 and press_order[slot] > arcane_queued_order:
                    arcane_queued = slot
                    arcane_queued_order = press_order[slot]
        elif held and active_slot != slot and not suppressed_slots[slot] and _eligible(slot) and _arcane_remaining() <= 0.2 and press_order[slot] > arcane_queued_order:
            arcane_queued = slot
            arcane_queued_order = press_order[slot]
        if held and active_slot == slot and slot in [0, 1]:
            var axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
            if skill_aim[slot].length() > 12.0:
                target_selector_moved[slot] = true
            elif axis.length() > 0.2:
                var origin := body.global_position + Vector2(0, -40)
                if not keyboard_cursor_active[slot]:
                    keyboard_cursor[slot] = origin
                    keyboard_cursor_active[slot] = true
                keyboard_cursor[slot] = origin + (keyboard_cursor[slot] + axis.normalized() * 450.0 * delta - origin).limit_length(target_range_for_skill(slot))
                target_selector_moved[slot] = true
            if target_selector_moved[slot] and transition != "rogue_arcane_volley":
                arcane_target = _select_target(slot, _arcane_input_point(slot))
        if released:
            aiming_slots[slot] = false
            if arcane_queued == slot:
                arcane_queued = -1
                arcane_queued_order = -1
            if active_slot == slot:
                if slot in [0, 1] and transition != "rogue_arcane_volley" and skill_aim[slot].length() > 12.0:
                    arcane_target = _select_target(slot, skill_world[slot])
                _release_arcane(slot)
            skill_aim[slot] = Vector2.ZERO
            skill_world[slot] = Vector2.ZERO
    if transition == "" and active_slot < 0 and arcane_queued >= 0:
        var slot := arcane_queued
        arcane_queued = -1
        arcane_queued_order = -1
        if _eligible(slot) and _control_pressed(SKILL_ACTIONS[slot]):
            _begin_arcane(slot)

func _arcane_remaining() -> float:
    if transition == "rogue_arcane_recover":
        return maxf(0.0, ARCANE_RECOVERY - skill_time)
    if transition == "rogue_arcane_volley":
        return maxf(0.0, (MISSILE_COUNT - arcane_missiles_launched) * MISSILE_INTERVAL)
    return _remaining_current()

func _begin_arcane(slot: int) -> void:
    _class_cue("formation")
    active_slot = slot
    skill_time = 0.0
    skill_duration = 0.6 if slot == 0 else ARCANE_PREP
    arcane_target = null
    transition = "rogue_arcane_prepare"
    body.velocity.x = 0.0
    current.play("cast_enter")
    _arcane_mini(MINI_PREFIX[slot] + "_mini_formation")
    skill_progress_started.emit(skill_icons[ARCANE_NAMES[slot]].path, SKILL_ACTIONS[slot])
    skill_note = "Preparing " + ARCANE_NAMES[slot]

func _arcane_mini(action: String) -> void:
    if is_instance_valid(arcane_fx):
        arcane_fx.queue_free()
    arcane_fx = _make_effect(action)
    body.add_child(arcane_fx)
    arcane_fx.position = _staff_tip_offset()
    arcane_fx.flip_h = facing < 0
    arcane_fx.play(action)

func _clear_arcane_fx() -> void:
    for fx in [arcane_fx, beam_start, beam_line]:
        if is_instance_valid(fx):
            fx.queue_free()
    arcane_fx = null
    beam_start = null
    beam_line = null
    for impact in beam_impacts.values():
        if is_instance_valid(impact):
            impact.queue_free()
    beam_impacts.clear()
    if is_instance_valid(beam_wall_impact):
        beam_wall_impact.queue_free()
    beam_wall_impact = null

func _release_arcane(slot: int) -> void:
    if transition not in ["rogue_arcane_prepare", "rogue_arcane_hold", "rogue_arcane_channel"]:
        return
    var cast_ready := transition != "rogue_arcane_prepare"
    if cast_ready and slot in [0, 1] and not _arcane_target_valid(arcane_target):
        skill_progress_finished.emit(1.0, false)
        skill_note = "No valid target"
        _cancel_arcane()
        return
    skill_progress_finished.emit(minf(skill_time / skill_duration, 1.0) if not cast_ready else 1.0, cast_ready)
    if not cast_ready:
        _cancel_arcane()
        return
    if slot != 2:
        _class_cue("release")
    else:
        class_audio.fade_cue("beam", 0.3)
    if slot == 0:
        _class_cue("blast", arcane_target.global_position)
        var pop := _play_effect_at("blast_target_pop", arcane_target.global_position + Vector2(0, -40))
        pop.scale *= 1.5
        pop.reparent(arcane_target, true)
        _arcane_hit(arcane_target, BASE_STATS.ARCANE_BLAST_DAMAGE, signf(arcane_target.global_position.x - body.global_position.x))
    elif slot == 1:
        _clear_arcane_fx()
        arcane_missiles_launched = 0
        arcane_tick = 0.0
        transition = "rogue_arcane_volley"
        current.play("cast_hold")
        skill_note = "Firing Arcane Missiles"
        return
    if slot == 0:
        _queue_action_cooldown(0, 2.0)
    elif slot == 2:
        skill_cooldowns[2] = 12.0
    _clear_arcane_fx()
    active_slot = -1
    transition = "rogue_arcane_recover"
    skill_time = 0.0
    current.play("cast_release", 0.8 / ARCANE_RECOVERY)

func _arcane_target_valid(target: Node2D) -> bool:
    return is_instance_valid(target) and target.alive and body.global_position.distance_to(target.global_position) <= target_range_for_skill(active_slot)

func _arcane_input_point(slot: int) -> Vector2:
    var point := _input_point(slot)
    return point if point != Vector2.ZERO else body.global_position + Vector2(0, -40)

func _step_skill(delta: float) -> void:
    if transition == "rogue_revive":
        super._step_skill(delta)
        return
    if not transition.begins_with("rogue_arcane_"):
        super._step_skill(delta)
        return
    if transition != "rogue_arcane_recover" and (not body.is_on_floor() or arcane_stunned or arcane_frozen):
        skill_progress_finished.emit(minf(skill_time / skill_duration, 1.0), false)
        _cancel_arcane()
        return
    body.velocity.x = 0.0
    body.move_and_slide()
    skill_time += delta * animation_rate
    if transition == "rogue_arcane_recover":
        if skill_time >= ARCANE_RECOVERY:
            _cancel_arcane()
        return
    var direction := _input_direction(active_slot)
    if active_slot in [0, 1] and is_instance_valid(arcane_target):
        direction = arcane_target.global_position - body.global_position
    _face_aim_direction(direction)
    if is_instance_valid(arcane_fx):
        arcane_fx.position = _staff_tip_offset()
        arcane_fx.flip_h = facing < 0
    if transition == "rogue_arcane_prepare":
        skill_progress_changed.emit(minf(skill_time / skill_duration, 1.0))
        if skill_time >= skill_duration:
            current.play("cast_hold")
            _arcane_mini(MINI_PREFIX[active_slot] + "_mini_hold")
            transition = "rogue_arcane_hold" if active_slot in [0, 1] else "rogue_arcane_channel"
            if active_slot == 2:
                _class_cue("release")
                _class_cue("beam", body)
                skill_note = "Arcane Beam active"
            arcane_tick = 0.0
            arcane_channel_time = 0.0
    elif transition == "rogue_arcane_channel":
        arcane_channel_time += delta
        arcane_tick -= delta
        if active_slot == 2:
            _update_beam_visual()
            if arcane_tick <= 0.0:
                arcane_tick += 0.25
                _beam_tick()
            if arcane_channel_time >= BEAM_DURATION:
                aiming_slots[2] = false
                suppressed_slots[2] = _control_pressed(SKILL_ACTIONS[2])
                _release_arcane(2)
    elif transition == "rogue_arcane_volley":
        if not is_instance_valid(arcane_target) or not arcane_target.alive:
            _finish_missile_volley()
            return
        arcane_tick -= delta
        while arcane_tick <= 0.0 and arcane_missiles_launched < MISSILE_COUNT:
            arcane_tick += MISSILE_INTERVAL
            _launch_arcane_missile()
            arcane_missiles_launched += 1
        if arcane_missiles_launched >= MISSILE_COUNT:
            _finish_missile_volley()

func _finish_missile_volley() -> void:
    skill_cooldowns[1] = 8.0
    skill_note = "Arcane Missiles complete"
    active_slot = -1
    transition = "rogue_arcane_recover"
    skill_time = 0.0
    current.play("cast_release", 0.8 / ARCANE_RECOVERY)

func _launch_arcane_missile() -> void:
    var origin: Vector2 = body.global_position + _staff_tip_offset()
    var angles := [-0.44, 0.44, -0.32, 0.32, -0.20, 0.20]
    var direction: Vector2 = (arcane_target.global_position + Vector2(0, -40) - origin).normalized().rotated(angles[arcane_missiles_launched % angles.size()])
    var missile := preload("res://scripts/arcane_missile.gd").new()
    add_child(missile)
    missile.launch(self, origin, arcane_target, direction)

func _missile_impact_sound(at: Vector2) -> void:
    var active := 0
    for player in class_audio.get_children():
        if player is AudioStreamPlayer and player.get_meta("cue", "") == "missile" and player.playing and not player.is_queued_for_deletion():
            active += 1
    if active < 2:
        _class_cue("missile", at)

func _beam_endpoint(origin: Vector2, direction: Vector2, trace: Dictionary) -> Vector2:
    return trace.position if not trace.is_empty() else origin + direction.normalized() * BEAM_RANGE

func _beam_trace(origin: Vector2, direction: Vector2) -> Dictionary:
    var end := origin + direction.normalized() * BEAM_RANGE
    var excluded: Array[RID] = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(self)
    var ray := PhysicsRayQueryParameters2D.create(origin, end, 1, excluded)
    return get_world_2d().direct_space_state.intersect_ray(ray)

func _beam_direction() -> Vector2:
    var direction := _input_direction(2)
    return direction if direction != Vector2.ZERO else Vector2(facing, 0)

func _update_beam_visual() -> void:
    var origin: Vector2 = body.global_position + _staff_tip_offset()
    var direction := _beam_direction()
    var trace := _beam_trace(origin, direction)
    var endpoint := _beam_endpoint(origin, direction, trace)
    if not is_instance_valid(beam_start):
        beam_start = _make_effect("beam_beam_start")
        beam_start.scale *= 1.3
        add_child(beam_start)
        beam_start.play("beam_beam_start")
        beam_line = Line2D.new()
        beam_line.width = BEAM_WIDTH
        beam_line.texture_mode = Line2D.LINE_TEXTURE_TILE
        beam_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
        beam_line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        add_child(beam_line)
    # The source glow is centered ten native pixels left of its sprite origin.
    beam_start.global_position = origin + direction.normalized() * (10.0 * beam_start.scale.x)
    beam_start.rotation = direction.angle()
    var tile := int(arcane_channel_time * 10.0) % beam_tiles.size()
    beam_line.texture = beam_tiles[tile]
    if is_instance_valid(lan_match):
        beam_line.set_meta("lan_beam_tile", tile)
    beam_line.clear_points()
    beam_line.add_point(to_local(origin))
    beam_line.add_point(to_local(endpoint))
    _update_beam_impacts(origin, endpoint, trace)

func _update_beam_impacts(origin: Vector2, endpoint: Vector2, trace: Dictionary) -> void:
    var present: Dictionary = {}
    for enemy in _beam_enemies(origin, endpoint):
        var id: int = enemy.get_instance_id()
        present[id] = true
        if not is_instance_valid(beam_impacts.get(id)):
            var impact := _make_effect("beam_impact")
            add_child(impact)
            impact.play("beam_impact")
            beam_impacts[id] = impact
        var center: Vector2 = enemy.global_position
        for child in enemy.get_children():
            if child is CollisionShape2D and not child.disabled:
                center = child.global_position
                break
        beam_impacts[id].global_position = Geometry2D.get_closest_point_to_segment(center, origin, endpoint)
    for id in beam_impacts.keys():
        if not present.has(id):
            if is_instance_valid(beam_impacts[id]):
                beam_impacts[id].queue_free()
            beam_impacts.erase(id)
    if not trace.is_empty():
        if not is_instance_valid(beam_wall_impact):
            beam_wall_impact = _make_effect("beam_impact")
            add_child(beam_wall_impact)
            beam_wall_impact.play("beam_impact")
        beam_wall_impact.global_position = endpoint
    elif is_instance_valid(beam_wall_impact):
        beam_wall_impact.queue_free()
        beam_wall_impact = null

func _beam_tick() -> void:
    var origin: Vector2 = body.global_position + _staff_tip_offset()
    var direction := _beam_direction().normalized()
    var endpoint := _beam_endpoint(origin, direction, _beam_trace(origin, direction))
    for enemy in _beam_enemies(origin, endpoint):
        _arcane_hit(enemy, 2.0, direction.x)

func _beam_enemies(origin: Vector2, endpoint: Vector2) -> Array:
    var distance := origin.distance_to(endpoint)
    if distance <= 0.0:
        return []
    var direction := (endpoint - origin).normalized()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(distance, BEAM_WIDTH)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = Transform2D(direction.angle(), (origin + endpoint) * 0.5)
    query.collision_mask = 4
    query.collide_with_areas = true
    query.collide_with_bodies = false
    var hit_ids: Dictionary = {}
    var enemies: Array = []
    for hit in get_world_2d().direct_space_state.intersect_shape(query, 256):
        var enemy = preload("res://scripts/projectile_enemy_target.gd").enemy_from_collider(hit.collider)
        if enemy and enemy.alive and not hit_ids.has(enemy.get_instance_id()):
            hit_ids[enemy.get_instance_id()] = true
            enemies.append(enemy)
    return enemies

func _arcane_hit(enemy: Node2D, damage: float, push_direction: float = 0.0) -> void:
    if not is_instance_valid(enemy) or not enemy.alive or not _combat_hit(enemy, damage):
        return
    preload("res://scripts/class_hit_knockback.gd").skill_push(enemy, push_direction if absf(push_direction) > 0.001 else float(facing), 1.0)
    if fissile_cooldown > 0.0:
        return
    fissile_cooldown = FISSILE_COOLDOWN
    var center := enemy.global_position + Vector2(0, -40)
    _class_cue("fissile", center)
    var effect := _play_effect_at("fissile_secondary_explosion", center)
    # Largest visible alpha>=128 source frame is 18 native pixels wide.
    effect.scale = Vector2.ONE * (FISSILE_RADIUS * 2.0 / 18.0)
    for victim in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if victim.alive and _combat_target_distance(victim, center) <= FISSILE_RADIUS:
            _combat_hit(victim, 8.0)

func _blink_clear(point: Vector2) -> bool:
    var query := PhysicsShapeQueryParameters2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(38, 84)
    query.shape = shape
    query.transform = Transform2D(0, point + Vector2(0, -45))
    query.collision_mask = 1
    return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _blink_destination(direction: Vector2) -> Vector2:
    var origin: Vector2 = body.global_position
    var result := origin
    for i in range(1, 29):
        var candidate := origin + direction.normalized() * BLINK_DISTANCE * float(i) / 28.0
        if not _blink_clear(candidate):
            break
        result = candidate
    return result

func _perform_blink(direction: Vector2) -> void:
    if arcane_stunned or arcane_frozen:
        return
    var origin: Vector2 = body.global_position
    var destination := _blink_destination(direction)
    if destination.distance_to(origin) < 8.0:
        skill_note = "Blink blocked"
        return
    _class_cue("blink", origin)
    body.global_position = destination
    skill_note = "Burst Blink"
    var departure := _play_effect_at("blink_departure", origin + Vector2(0, -40))
    var arrival := _play_effect_at("blink_arrival", destination + Vector2(0, -40))
    # Largest visible native widths are 33 and 26 pixels, respectively.
    departure.scale = Vector2.ONE * (BLINK_RADIUS * 2.0 / 33.0)
    arrival.scale = Vector2.ONE * (BLINK_RADIUS * 2.0 / 26.0)
    for center in [origin + Vector2(0, -40), destination + Vector2(0, -40)]:
        for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
            if enemy.alive and _combat_target_distance(enemy, center) <= BLINK_RADIUS:
                _arcane_hit(enemy, 12.0, signf(enemy.global_position.x - center.x))
    skill_cooldowns[3] = 5.0

func _cancel_arcane() -> void:
    _finish_action_cooldown()
    if transition == "rogue_arcane_volley":
        skill_cooldowns[1] = 8.0
    elif transition == "rogue_arcane_channel":
        skill_cooldowns[2] = 12.0
    elif transition in ["rogue_arcane_prepare", "rogue_arcane_hold"]:
        class_audio.stop_cue("formation")
    class_audio.fade_cue("beam", 0.3)
    _clear_arcane_fx()
    active_slot = -1
    transition = ""
    current.play("idle")
    arcane_target = null

func cancel_skill() -> void:
    if blink_aiming:
        skill_note = "Blink canceled"
    blink_aiming = false
    arcane_queued = -1
    arcane_queued_order = -1
    if transition.begins_with("rogue_arcane_"):
        if transition == "rogue_arcane_volley":
            skill_note = "Arcane Missiles canceled"
        if transition in ["rogue_arcane_prepare", "rogue_arcane_hold", "rogue_arcane_channel"]:
            skill_progress_finished.emit(minf(skill_time / skill_duration, 1.0) if transition == "rogue_arcane_prepare" else 1.0, false)
        _cancel_arcane()
    super.cancel_skill()

func can_cancel_skill() -> bool:
    return blink_aiming or super.can_cancel_skill()

func cancel_skill_gesture(slot: int) -> void:
    if active_slot >= 0 and active_slot != slot:
        if arcane_queued == slot:
            arcane_queued = -1
            arcane_queued_order = -1
        if slot == 3:
            blink_aiming = false
            skill_aim[slot] = Vector2.ZERO
            skill_world[slot] = Vector2.ZERO
        aiming_slots[slot] = false
        suppressed_slots[slot] = true
    else:
        cancel_skill()

func _animation_finished(sprite: AnimatedSprite2D) -> void:
    if sprite == current and transition == "attack" and arcane_queued >= 0:
        transition = ""
        current.play("idle")
        return
    super._animation_finished(sprite)

func _animation_looped(sprite: AnimatedSprite2D) -> void:
    if sprite == current and transition == "attack" and arcane_queued >= 0:
        transition = ""
        current.play("idle")
        return
    super._animation_looped(sprite)

func _update_camera_and_pointer(delta: float) -> void:
    if not _uses_local_aim():
        return
    var desired := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
    range_preview.visible = false
    area_preview.visible = false
    target_cursor.visible = false
    powder_guide.visible = false
    aim_pointer.visible = false
    var selected_target: CanvasItem
    if active_slot in [0, 1] and transition in ["rogue_arcane_prepare", "rogue_arcane_hold"]:
        _style_skill_guides(active_slot, [range_preview, target_cursor])
        var point := _arcane_input_point(active_slot)
        range_preview.show_area(body.global_position + Vector2(0, -40), target_range_for_skill(active_slot))
        selected_target = _select_target(active_slot, point) if lan_replica and target_selector_moved[active_slot] else arcane_target
        target_cursor.show_at(point, target_selector_moved[active_slot] and not is_instance_valid(selected_target))
        var lead := point - body.global_position - Vector2(0, -40)
        desired.x = clampf(desired.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
        desired.y = clampf(desired.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
    elif active_slot == 2 and transition in ["rogue_arcane_prepare", "rogue_arcane_channel"]:
        _style_skill_guides(2, [powder_guide])
        var origin: Vector2 = body.global_position + _staff_tip_offset()
        var direction := _beam_direction()
        var trace := _beam_trace(origin, direction)
        powder_guide.show_segment(origin, _beam_endpoint(origin, direction, trace), not trace.is_empty())
    elif blink_aiming:
        _style_skill_guides(3, [target_cursor, area_preview])
        var direction := _input_direction(3)
        if direction == Vector2.ZERO:
            direction = Vector2(facing, 0)
        var destination := _blink_destination(direction)
        var effect_center := destination + Vector2(0, -40)
        target_cursor.show_at(effect_center, destination.distance_to(body.global_position) < 8.0)
        area_preview.show_area(effect_center, BLINK_RADIUS)
    _update_target_highlight(selected_target, active_slot)
    $Camera2D.global_position = $Camera2D.global_position.lerp(desired + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))
    queue_redraw()

func _draw() -> void:
    if not _uses_local_aim():
        return
    if blink_aiming:
        var direction := _input_direction(3)
        if direction == Vector2.ZERO:
            direction = Vector2(facing, 0)
        var origin: Vector2 = body.global_position + Vector2(0, -40)
        var destination := _blink_destination(direction) + Vector2(0, -40)
        draw_line(to_local(origin), to_local(destination), _skill_indicator_color(3, Color("e9b86d")), 2.0, true)
        draw_arc(to_local(origin), BLINK_RADIUS, 0, TAU, 64, _skill_indicator_color(3, Color(0.95, 0.76, 0.43, 0.75)), 2.0, true)

func get_qa_status() -> String:
    return "ARCANE MAGE AUDIO QA | WASD move • J attack • Shift dash • Z/X/C/V skills • Q cancel • E revive ally\nH damage • R reset • T down • Y revive • U ghost • I patrol\n%s | HP %.0f | Fissile %.1fs" % [skill_note, test_health, fissile_cooldown]
