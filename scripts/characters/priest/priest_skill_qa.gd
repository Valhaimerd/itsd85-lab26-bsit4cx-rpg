extends "res://scripts/characters/rogue/rogue_skill_qa.gd"

const CAST_TIME := 0.8
const RECOVERY_TIME := 0.8
const CAST_RANGE := 500.0
const CIRCLE_RADIUS := 180.0
const BARRIER_RADIUS := 180.0
const BARRIER_DURATION := 8.0
const BOLT_SPEED := 600.0
const BOLT_TRAVEL_DISTANCE := 8.0 * TERRAIN_TILE_SIZE
const BOLT_LIFETIME := BOLT_TRAVEL_DISTANCE / BOLT_SPEED
const PENANCE_BOLT := preload("res://scripts/priest_penance_bolt.gd")
# Preserve 75% of the original circular area (rather than 75% of its radius).
const BOLT_RADIUS := 100.0 * 0.8660254037844386
const BOLT_INTERVAL := 0.4
const CHANNEL_LIMIT := 3.2
const ICON_NAMES := ["Radiant Burst", "Penance", "Circle of Healing", "Barrier"]
const PREFIXES := ["radiant", "penance", "circle", "barrier"]
const STAFF_REACH := 80.0
const STAFF_STREAK_LENGTH := 13.0
const STAFF_STREAK_TIP := Vector2(5.0, 2.5)
# Native shaft-tip x and y, followed by the shaft slope, for body frames 2–4.
const STAFF_STRIKE_POSES := {
    &"attack": [Vector3(54, 38.5, -0.2), Vector3(58, 40.5, 0), Vector3(59, 41, 0)],
    &"attack_move_forward": [Vector3(55, 39.5, 0), Vector3(59, 39.5, 0), Vector3(56, 39.5, 0)],
    &"attack_move_backward": [Vector3(53, 35.5, -0.262), Vector3(59, 40, 0), Vector3(61, 40, 0)],
}
const CAST_CROSS_TOP := Vector2(17.0, -17.0)
const CAST_FORMATION_GAP := Vector2(0.0, -4.0)
# Visible bottom-center, relative to the cell center. Shared by formation and hold.
const CAST_FORMATION_PIVOTS := [
    Vector2(0.0, 6.0), Vector2(-0.5, 2.0), Vector2(0.0, 8.0), Vector2(0.0, 3.0),
]
const BARRIER_PHASES := ["barrier_appearance", "barrier_hold", "barrier_disappearance"]
const BARRIER_MIRROR_EDGE := 88
const BARRIER_ART_CROWN := 42
const BARRIER_ART_HALF_WIDTH := 50.0

var living_allies: Array[Node2D] = []
var recipient_state := {}
var locked_recipient: Node2D
var queued_slot := -1
var queued_order := -1
var cast_fx: AnimatedSprite2D
var staff_motion: AnimatedSprite2D
var channel_elapsed := 0.0
var bolt_wait := 0.0
var cast_delivered := false
var barrier_center := Vector2.ZERO
var barrier_left := 0.0
var barrier_visuals: Array[AnimatedSprite2D] = []
var barrier_body: StaticBody2D
var healing_focus_stacks := 0
var healing_focus_left := 0.0
var penance_release_played := false

func _ready() -> void:
    super._ready()
    var data: Dictionary = CLASS_CATALOG.skill_manifest(&"priest")
    skill_assets = data.assets
    skill_icons = data.icons
    select_character(4)
    body.position = Vector2(410, 560)
    for i in range(NAMES.size()):
        if sprites[i] != null:
            sprites[i].visible = i == 4
    if stage_character_index < 0 or stage_character_index == 4:
        for action in ["cast_enter", "cast_hold", "cast_release"]:
            _add_skill_animation(current.sprite_frames, action)
        if _audio_class() == "priest":
            current.frame_changed.connect(_sync_priest_attachments)
    for pos in ([Vector2(620, 560), Vector2(1080, 560)] if stage_character_index < 0 else []):
        var ally := preload("res://scripts/priest_test_ally.gd").new()
        ally.position = pos
        add_child(ally)
        living_allies.append(ally)
    skill_note = "Priest QA: values provisional"

func _make_effect(action: String) -> AnimatedSprite2D:
    var effect := super._make_effect(action)
    if action in ["penance_impact", "radiant_damage_burst", "radiant_healing_burst", "circle_healing_pulse"]:
        effect.speed_scale = 1.4
    return effect

func _input(event: InputEvent) -> void:
    if stage_character_index >= 0:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == (KEY_O if _audio_class() == "priest" else KEY_F4):
            for hostile in [true, false]:
                var probe := preload("res://scripts/priest_barrier_probe.gd").new()
                add_child(probe)
                probe.launch(barrier_center if barrier_left > 0.0 else body.global_position + Vector2(0, -40), hostile)
            return
        if not qa_use_skill_arena_shortcuts and event.physical_keycode == (KEY_L if _audio_class() == "priest" else KEY_F5):
            for ally in living_allies:
                damage_recipient(ally, 20.0)
            return
        if (event.physical_keycode == KEY_R if _audio_class() == "priest" else event.physical_keycode in [KEY_F2, KEY_F8]):
            cancel_skill()
            _end_barrier()
            for ally in living_allies:
                ally.reset_fixture()
            for state in recipient_state.values():
                if is_instance_valid(state.get("fx")):
                    state.fx.queue_free()
            recipient_state.clear()
            healing_focus_stacks = 0
            healing_focus_left = 0.0
            skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
            dash_cooldown_timer.stop()
            if has_node("TestEnemy"): $TestEnemy.reset_fixture()
            if has_node("TestEnemy2"): $TestEnemy2.reset_fixture()
            if has_node("TestAlly"): $TestAlly.reset_fixture()
            test_health = max_health
            return
    super._input(event)

func _physics_process(delta: float) -> void:
    _step_healing_focus(delta)
    _step_recipient_states(delta)
    if barrier_left > 0.0:
        barrier_left = maxf(0.0, barrier_left - delta) if mode == "alive" else 0.0
        if barrier_left <= 0.0:
            skill_cooldowns[3] = 20.0
            _end_barrier()
        else:
            _repel_enemies(delta)
    super._physics_process(delta)

func _cancel_unreleased_basic() -> bool:
    return false

func _attack_aim() -> Vector2:
    return Vector2(attack_facing, 0) if transition == "attack" else super._attack_aim()

func _start_attack(direction: float, grounded: bool) -> void:
    var aim := super._attack_aim()
    if absf(aim.x) > 0.1:
        facing = 1 if aim.x > 0.0 else -1
        attack_facing = facing
    super._start_attack(direction, grounded)

func _release_daggers(_aim: Vector2) -> void:
    _class_cue("staff_swing")
    if _audio_class() == "priest":
        staff_motion = _make_effect("basic_motion")
        body.add_child(staff_motion)
        staff_motion.flip_h = facing < 0
        staff_motion.offset = Vector2(-facing * STAFF_STREAK_TIP.x, -STAFF_STREAK_TIP.y)
        _place_staff_motion()
        staff_motion.animation_finished.connect(staff_motion.queue_free, CONNECT_ONE_SHOT)
        staff_motion.play("basic_motion")
    else:
        _play_effect_at("basic_motion", body.global_position + Vector2(facing * 40, -54))
    for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if preload("res://scripts/class_hit_knockback.gd").overlaps(body, enemy, facing, 20, STAFF_REACH, -60, 0) and _combat_hit(enemy, BASE_STATS.PHYSICAL_DAMAGE[selected]):
            preload("res://scripts/class_hit_knockback.gd").push(enemy, facing, BASE_STATS.STAFF_STRIKE_KNOCKBACK)
            _class_cue("staff_hit", enemy.global_position)
            _play_effect_at("basic_impact", enemy.global_position + Vector2(0, -40))

func _place_staff_motion() -> void:
    var poses: Array = STAFF_STRIKE_POSES.get(current.animation, [])
    var pose: Vector3 = Vector3(58, 40.5, 0) if poses.is_empty() else poses[clampi(current.frame - 2, 0, 2)]
    var side := -1.0 if staff_motion.flip_h else 1.0
    var shaft_tip := current.transform * (Vector2((pose.x - 32.0) * side, pose.y - 32.0) + current.offset)
    var reach := Vector2(side * STAFF_REACH, shaft_tip.y + (STAFF_REACH - shaft_tip.x * side) * pose.z)
    var span := reach - shaft_tip
    staff_motion.position = reach
    staff_motion.rotation = (span * side).angle()
    staff_motion.scale.x = span.length() / STAFF_STREAK_LENGTH

func _sync_priest_attachments() -> void:
    if is_instance_valid(staff_motion) and transition == "attack" and current.frame in [2, 3, 4]:
        _place_staff_motion()
    if is_instance_valid(cast_fx):
        _place_cast_formation()

func target_range_for_skill(_slot: int) -> float:
    return CAST_RANGE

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
            target_selector_moved[slot] = false
            keyboard_cursor_active[slot] = false
            aiming_slots[slot] = true
            if not suppressed_slots[slot] and _eligible(slot):
                if transition == "" and active_slot < 0:
                    _begin_cast(slot)
                elif _priest_remaining() <= 0.2 and press_order[slot] > queued_order:
                    queued_slot = slot
                    queued_order = press_order[slot]
        elif held and active_slot != slot and not suppressed_slots[slot] and _eligible(slot) and _priest_remaining() <= 0.2 and press_order[slot] > queued_order:
            queued_slot = slot
            queued_order = press_order[slot]
        if held and slot == 0 and active_slot == 0:
            var axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
            if skill_aim[slot].length() > 12.0:
                target_selector_moved[slot] = true
            elif axis.length() > 0.2:
                var origin := body.global_position + Vector2(0, -40)
                if not keyboard_cursor_active[slot]:
                    keyboard_cursor[slot] = origin
                    keyboard_cursor_active[slot] = true
                keyboard_cursor[slot] = origin + (keyboard_cursor[slot] + axis.normalized() * 450.0 * delta - origin).limit_length(CAST_RANGE)
                target_selector_moved[slot] = true
        if released:
            aiming_slots[slot] = false
            if queued_slot == slot:
                queued_slot = -1
                queued_order = -1
            if active_slot == slot:
                _release_cast(slot)
            skill_aim[slot] = Vector2.ZERO
            skill_world[slot] = Vector2.ZERO
    if transition == "" and active_slot < 0 and queued_slot >= 0:
        var slot := queued_slot
        queued_slot = -1
        queued_order = -1
        if _eligible(slot) and _control_pressed(SKILL_ACTIONS[slot]):
            _begin_cast(slot)

func _eligible(slot: int) -> bool:
    return (slot != 3 or barrier_left <= 0.0) and super._eligible(slot)

func _priest_recovery_time() -> float:
    return 0.6 if active_slot == 0 else RECOVERY_TIME

func _priest_remaining() -> float:
    if transition == "rogue_priest_recover":
        return maxf(0.0, _priest_recovery_time() - skill_time)
    return _remaining_current()

func _begin_cast(slot: int) -> void:
    _class_cue("formation")
    penance_release_played = false
    active_slot = slot
    transition = "rogue_priest_prepare"
    skill_time = 0.0
    skill_duration = 0.7 if slot == 0 else CAST_TIME
    cast_delivered = false
    locked_recipient = null
    body.velocity.x = 0.0
    current.play("cast_enter")
    skill_progress_started.emit(skill_icons[ICON_NAMES[slot]].path, SKILL_ACTIONS[slot])
    _start_mini(PREFIXES[slot] + "_mini_formation")
    skill_note = "Preparing " + ICON_NAMES[slot]

func _start_mini(action: String) -> void:
    if is_instance_valid(cast_fx):
        cast_fx.queue_free()
    cast_fx = _make_effect(action)
    body.add_child(cast_fx)
    _place_cast_formation()
    cast_fx.play(action)

func _place_cast_formation() -> void:
    var cross_top := Vector2(CAST_CROSS_TOP.x * facing, CAST_CROSS_TOP.y) + current.offset
    var pivot: Vector2 = CAST_FORMATION_PIVOTS[active_slot]
    cast_fx.position = current.transform * cross_top + CAST_FORMATION_GAP
    cast_fx.offset = -Vector2(pivot.x * facing, pivot.y)
    cast_fx.flip_h = facing < 0

func _staff_tip_offset() -> Vector2:
    return Vector2(facing * 33.0, -86.0)

func _formation_projectile_origin(effect: AnimatedSprite2D, fallback: Vector2) -> Vector2:
    if not is_instance_valid(effect):
        return fallback
    var spec: Dictionary = skill_assets.get(effect.animation, {})
    var origins: Array = spec.get("aim_origins_native", [])
    if effect.frame >= origins.size():
        return fallback
    # Measured on each 64 px miniature. Ignore detached glints.
    var point: Array = origins[effect.frame]
    var local := Vector2(float(point[0]), float(point[1])) - Vector2(32, 32)
    if effect.flip_h:
        local.x = -local.x
    return effect.to_global(local + effect.offset)

func _penance_origin() -> Vector2:
    return _formation_projectile_origin(cast_fx, body.global_position + _staff_tip_offset())

func _release_cast(slot: int) -> void:
    if transition == "rogue_priest_prepare":
        skill_progress_finished.emit(minf(skill_time / skill_duration, 0.99), false)
        _cancel_cast()
        return
    if slot == 1 and transition == "rogue_priest_channel":
        _finish_channel()
        return
    if transition != "rogue_priest_hold":
        return
    skill_progress_finished.emit(1.0, true)
    if slot == 0:
        locked_recipient = _recipient_at(_priest_input_point()) if target_selector_moved[0] else body
        if not _recipient_valid(locked_recipient):
            skill_note = "No valid recipient"
            _cancel_cast()
            return
    _class_cue("release")
    _stop_mini()
    transition = "rogue_priest_recover"
    skill_time = 0.0
    current.play("cast_release", RECOVERY_TIME / _priest_recovery_time())

func _step_skill(delta: float) -> void:
    if transition == "rogue_revive":
        body.velocity.x = 0.0
        if not body.is_on_floor():
            body.velocity.y += GRAVITY * delta
        body.move_and_slide()
        return
    if not body.is_on_floor() and (transition != "rogue_priest_recover" or not cast_delivered):
        if transition in ["rogue_priest_prepare", "rogue_priest_hold"]:
            skill_progress_finished.emit(1.0 if transition == "rogue_priest_hold" else minf(skill_time / skill_duration, 1.0), false)
        elif transition == "rogue_priest_channel":
            skill_progress_finished.emit(1.0, true)
            _queue_action_cooldown(1, 8.0 + 4.0 * clampf(channel_elapsed / CHANNEL_LIMIT, 0.0, 1.0))
        _cancel_cast()
        return
    body.velocity.x = 0.0
    skill_time += delta * animation_rate
    if active_slot in [0, 1] and transition in ["rogue_priest_prepare", "rogue_priest_hold", "rogue_priest_channel"]:
        var direction := _input_direction(active_slot)
        if active_slot == 0 and target_selector_moved[0]:
            direction = _priest_input_point() - body.global_position
        _face_aim_direction(direction)
    if is_instance_valid(cast_fx):
        _place_cast_formation()
    match transition:
        "rogue_priest_prepare":
            skill_progress_changed.emit(minf(skill_time / skill_duration, 1.0))
            if skill_time >= skill_duration:
                current.play("cast_hold")
                _start_mini(PREFIXES[active_slot] + "_mini_hold")
                skill_time = 0.0
                if active_slot == 1:
                    transition = "rogue_priest_channel"
                    channel_elapsed = 0.0
                    bolt_wait = 0.0
                else:
                    transition = "rogue_priest_hold"
        "rogue_priest_channel":
            channel_elapsed += delta
            bolt_wait -= delta
            if bolt_wait <= 0.0:
                bolt_wait += BOLT_INTERVAL
                if not cast_delivered:
                    cast_delivered = true
                    _gain_healing_focus()
                _launch_bolt()
            if channel_elapsed >= CHANNEL_LIMIT:
                _finish_channel()
        "rogue_priest_recover":
            if not cast_delivered and skill_time >= 0.25:
                cast_delivered = true
                _deliver_cast()
            if skill_time >= _priest_recovery_time():
                _cancel_cast()
    body.move_and_slide()

func _launch_bolt() -> Node2D:
    if not penance_release_played:
        penance_release_played = true
        _class_cue("release")
    var direction := _input_direction(1)
    if direction.length() < 0.1:
        direction = Vector2(facing, 0)
    var bolt := PENANCE_BOLT.new()
    add_child(bolt)
    bolt.launch(self, _penance_origin(), direction)
    return bolt

func _finish_channel() -> void:
    skill_progress_finished.emit(1.0, true)
    _queue_action_cooldown(1, 8.0 + 4.0 * clampf(channel_elapsed / CHANNEL_LIMIT, 0.0, 1.0))
    _stop_mini()
    active_slot = -1
    transition = "rogue_priest_recover"
    cast_delivered = true
    skill_time = 0.0
    current.play("cast_release")

func _deliver_cast() -> void:
    if active_slot not in [0, 2, 3]:
        return
    if active_slot == 0 and not _recipient_valid(locked_recipient):
        skill_note = "Recipient moved or became unavailable"
        return
    _gain_healing_focus()
    if active_slot == 0:
        if locked_recipient.is_in_group("rogue_test_enemies"):
            if _combat_hit(locked_recipient, BASE_STATS.RADIANT_BURST_DAMAGE):
                preload("res://scripts/class_hit_knockback.gd").skill_push_from(locked_recipient, body.global_position, facing, 1.0)
                _class_cue("radiant", locked_recipient.global_position)
                var burst := _play_effect_at("radiant_damage_burst", locked_recipient.global_position + Vector2(0, -40))
                burst.scale *= 1.5
        else:
            _class_cue("radiant", locked_recipient.global_position)
            heal_recipient(locked_recipient, 10.0)
    elif active_slot == 2:
        _class_cue("circle")
        var pulse := _play_effect_at("circle_healing_pulse", body.global_position + Vector2(0, -40))
        pulse.set_meta("terrain_light_offset", Vector2(0, 32))
        # The largest visible width is 47 pixels; preserve the source aspect ratio.
        pulse.scale = Vector2.ONE * (CIRCLE_RADIUS * 2.0 / 47.0)
        pulse.position.y -= 1.5 * pulse.scale.y
        for recipient in stage_support_recipients(living_allies) + [body]:
            if is_instance_valid(recipient) and body.global_position.distance_to(recipient.global_position) <= CIRCLE_RADIUS:
                heal_recipient(recipient, _recipient_max_health(recipient) * 0.15)
    elif active_slot == 3:
        _start_barrier()
    if active_slot in [0, 2]:
        _queue_action_cooldown(active_slot, 2.0 if active_slot == 0 else 16.0)

func penance_impact(point: Vector2, collider: Object) -> void:
    _class_cue("penance", point)
    var impact := _play_effect_at("penance_impact", point)
    # Its largest visible frame is 23 pixels wide; show 75% of the blast diameter.
    impact.scale = Vector2.ONE * (BOLT_RADIUS * 1.5 / 23.0)
    var contacted_enemy := preload("res://scripts/projectile_enemy_target.gd").enemy_from_collider(collider)
    var allies := stage_support_recipients(living_allies)
    var eligible_contact: bool = (is_instance_valid(contacted_enemy) and contacted_enemy.alive) or (is_instance_valid(collider) and collider in allies and collider.alive)
    for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if enemy.alive and (enemy == contacted_enemy or _combat_target_distance(enemy, point) <= BOLT_RADIUS):
            if _combat_hit(enemy, BASE_STATS.PENANCE_DAMAGE):
                preload("res://scripts/class_hit_knockback.gd").skill_push_from(enemy, point, facing, 1.0)
    var recipients: Array = []
    for ally in allies + [body]:
        if _recipient_alive(ally) and (ally.global_position + Vector2(0, -40)).distance_to(point) <= BOLT_RADIUS:
            recipients.append(ally)
    if eligible_contact and not recipients.has(body):
        recipients.append(body)
    for recipient in recipients:
        grant_absorption(recipient, BASE_STATS.PENANCE_ABSORPTION)

func _recipient_alive(recipient: Node2D) -> bool:
    return is_instance_valid(recipient) and (mode == "alive" if recipient == body else recipient.alive)

func _recipient_valid(recipient: Node2D) -> bool:
    return _recipient_alive(recipient) and body.global_position.distance_to(recipient.global_position) <= CAST_RANGE

func _priest_input_point() -> Vector2:
    if skill_aim[0].length() > 12.0:
        return skill_world[0]
    if keyboard_cursor_active[0]:
        return keyboard_cursor[0]
    return body.global_position + Vector2(0, -40)

func _recipient_at(point: Vector2) -> Node2D:
    var candidates: Array = stage_support_recipients(living_allies) + [body] + get_tree().get_nodes_in_group("rogue_test_enemies")
    var best: Node2D
    var nearest := 85.0
    for candidate in candidates:
        if not _recipient_valid(candidate):
            continue
        var distance := _combat_target_distance(candidate, point)
        if distance < nearest:
            nearest = distance
            best = candidate
    return best

func _state(recipient: Node2D) -> Dictionary:
    var key := recipient.get_instance_id()
    if not recipient_state.has(key):
        recipient_state[key] = {"node": recipient, "shield": 0.0, "stacks": 0, "shield_left": 0.0, "fx": null}
    return recipient_state[key]

func _gain_healing_focus() -> void:
    healing_focus_stacks = mini(healing_focus_stacks + 1, BASE_STATS.HEALING_FOCUS_MAX_STACKS)
    healing_focus_left = BASE_STATS.HEALING_FOCUS_SECONDS

func _step_healing_focus(delta: float) -> void:
    healing_focus_left = maxf(0.0, healing_focus_left - delta)
    if healing_focus_left == 0.0:
        healing_focus_stacks = 0

func _healing_focus_multiplier() -> float:
    return 1.0 + BASE_STATS.HEALING_FOCUS_BONUS_PER_STACK * healing_focus_stacks

func _recipient_max_health(recipient: Node2D) -> float:
    if recipient == body:
        return max_health
    return recipient.max_health if "max_health" in recipient else 100.0

func heal_recipient(recipient: Node2D, amount: float) -> float:
    if not _recipient_alive(recipient):
        return 0.0
    var current_health: float = test_health if recipient == body else recipient.health
    var healed := minf(_recipient_max_health(recipient) - current_health, amount * _healing_focus_multiplier())
    if healed <= 0.0:
        return 0.0
    if recipient == body:
        test_health += healed
    else:
        recipient.health += healed
    _play_effect_at("radiant_healing_burst", recipient.global_position + Vector2(0, -40))
    return healed

func grant_absorption(recipient: Node2D, amount: float) -> void:
    if not _recipient_alive(recipient):
        return
    var state := _state(recipient)
    if state.stacks < BASE_STATS.PENANCE_MAX_STACKS:
        state.stacks += 1
        state.shield = minf(BASE_STATS.PENANCE_MAX_ABSORPTION, state.shield + amount * _healing_focus_multiplier())
    state.shield_left = BASE_STATS.PENANCE_ABSORPTION_SECONDS
    if state.shield > 0.0 and not is_instance_valid(state.fx):
        state.fx = _make_effect("penance_absorption_glint")
        recipient.add_child(state.fx)
        state.fx.position = Vector2(0, -48)
        state.fx.scale *= 1.8
        state.fx.play("penance_absorption_glint")

func damage_recipient(recipient: Node2D, amount: float) -> void:
    if not _recipient_alive(recipient) or amount <= 0.0:
        return
    if recipient == body:
        take_test_damage(amount)
        return
    recipient.health = maxf(0.0, recipient.health - _absorb_recipient_damage(recipient, amount))
    recipient.alive = recipient.health > 0.0

func _personal_damage_multiplier(_source_direction: int) -> float:
    return 1.0

func _absorb_personal_damage(amount: float) -> float:
    return _absorb_recipient_damage(body, amount) if _recipient_alive(body) else 0.0

func _absorb_recipient_damage(recipient: Node2D, amount: float) -> float:
    if amount <= 0.0 or (barrier_left > 0.0 and (recipient.global_position + Vector2(0, -40)).distance_to(barrier_center) <= BARRIER_RADIUS):
        return 0.0
    var state := _state(recipient)
    var absorbed := minf(state.shield, amount)
    state.shield -= absorbed
    if state.shield <= 0.0 and is_instance_valid(state.fx):
        state.fx.queue_free()
        state.fx = null
    return amount - absorbed

func _step_recipient_states(delta: float) -> void:
    for state in recipient_state.values():
        if not is_instance_valid(state.node):
            continue
        state.shield_left = maxf(0.0, state.shield_left - delta)
        if state.shield_left == 0.0:
            state.shield = 0.0
            state.stacks = 0
            if is_instance_valid(state.fx):
                state.fx.queue_free()
                state.fx = null
        if state.node != body:
            state.node.shield_hp = state.shield
            state.node.queue_redraw()

func _start_barrier() -> void:
    _class_cue("barrier")
    _end_barrier()
    barrier_center = body.global_position + Vector2(0, -40)
    barrier_left = BARRIER_DURATION
    barrier_body = StaticBody2D.new()
    barrier_body.collision_layer = 8
    barrier_body.collision_mask = 0
    add_child(barrier_body)
    barrier_body.global_position = barrier_center
    var shape := CollisionShape2D.new()
    var circle := CircleShape2D.new()
    circle.radius = BARRIER_RADIUS
    shape.shape = circle
    barrier_body.add_child(shape)
    if _uses_actor_skill_lights() and _audio_class() == "priest":
        var light_anchor := Node2D.new()
        preload("res://scripts/terrain_skill_light.gd").attach(light_anchor, "barrier_field", _audio_class(), self)
        barrier_body.add_child(light_anchor)
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    for action in BARRIER_PHASES:
        var spec: Dictionary = skill_assets[action].duplicate()
        spec.cell = [spec.cell, BARRIER_MIRROR_EDGE]
        spec.filter_clip = true
        preload("res://scripts/characters/shared/character_frame_loader.gd").add_skill_clip(frames, action, spec)
    var visual_scale := Vector2(BARRIER_RADIUS / BARRIER_ART_HALF_WIDTH, BARRIER_RADIUS / (BARRIER_MIRROR_EDGE - BARRIER_ART_CROWN))
    for vertical in [1.0, -1.0]:
        var fx := AnimatedSprite2D.new()
        _tag_lan_effect(fx)
        fx.sprite_frames = frames
        fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        fx.centered = false
        fx.scale = Vector2(visual_scale.x, vertical * visual_scale.y)
        fx.modulate.a = 0.45
        add_child(fx)
        fx.global_position = barrier_center
        barrier_visuals.append(fx)
    var upper := barrier_visuals[0]
    var lower := barrier_visuals[1]
    upper.frame_changed.connect(func(): lower.frame = upper.frame)
    upper.animation_finished.connect(_barrier_hold, CONNECT_ONE_SHOT)
    _play_barrier_phase("barrier_appearance")

func _barrier_hold() -> void:
    _play_barrier_phase("barrier_hold")

func _play_barrier_phase(action: String) -> void:
    # Join in the continuous fill, above the artwork's transparent lower edge.
    var width := float(skill_assets[action].cell)
    var x := -width * 0.5 + (0.5 if action == "barrier_disappearance" else 0.0)
    for fx in barrier_visuals:
        fx.offset = Vector2(x, -BARRIER_MIRROR_EDGE)
    # The lower half samples the upper half's frame so the join stays synchronized.
    barrier_visuals[1].animation = action
    barrier_visuals[0].play(action)

func _end_barrier() -> void:
    barrier_left = 0.0
    if is_instance_valid(barrier_body):
        barrier_body.collision_layer = 0
        barrier_body.queue_free()
        barrier_body = null
    if not barrier_visuals.is_empty():
        var upper := barrier_visuals[0]
        if upper.animation_finished.is_connected(_barrier_hold):
            upper.animation_finished.disconnect(_barrier_hold)
        for fx in barrier_visuals:
            upper.animation_finished.connect(fx.queue_free, CONNECT_ONE_SHOT)
        _play_barrier_phase("barrier_disappearance")
    barrier_visuals.clear()

func _repel_enemies(delta: float) -> void:
    for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if not preload("res://scripts/class_hit_knockback.gd").can_displace(enemy): continue
        var displacement: Vector2 = enemy.global_position + Vector2(0, -40) - barrier_center
        if enemy.alive and displacement.length() < BARRIER_RADIUS:
            var direction := displacement.normalized() if displacement.length() > 0.01 else Vector2.RIGHT
            var displacement_step: Vector2 = direction * minf(BARRIER_RADIUS - displacement.length(), 180.0 * delta)
            var actual := _barrier_safe_enemy_motion(enemy, displacement_step)
            enemy.global_position += actual
            if displacement_step.y > 0.0 and actual.y + 0.01 < displacement_step.y:
                # Slide along the support instead of pushing through it.
                var side := -1.0 if displacement.x < 0.0 else 1.0
                var horizontal_distance := sqrt(maxf(0.0, BARRIER_RADIUS * BARRIER_RADIUS - displacement.y * displacement.y)) - absf(displacement.x)
                var remaining_step := maxf(0.0, displacement_step.length() - actual.length())
                var slide := Vector2(side * minf(maxf(0.0, horizontal_distance), remaining_step), 0.0)
                enemy.global_position += _barrier_safe_enemy_motion(enemy, slide)

func _barrier_safe_enemy_motion(enemy: CollisionObject2D, motion: Vector2) -> Vector2:
    if motion.length_squared() < 0.000001:
        return Vector2.ZERO
    var collider: CollisionShape2D
    for child in enemy.get_children():
        if child is CollisionShape2D and not child.disabled:
            collider = child
            break
    if collider == null or not collider.shape is RectangleShape2D:
        return Vector2.ZERO
    # Sweep the enemy's footprint against terrain.
    # A tiny inset avoids starting the query overlapping a supporting surface.
    var shape := RectangleShape2D.new()
    shape.size = (collider.shape as RectangleShape2D).size - Vector2(0.02, 0.02)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.transform = collider.global_transform
    query.collision_mask = 1
    query.margin = 0.0
    var length := motion.length()
    query.motion = motion.normalized() * (length + 0.25)
    var safe_fraction := get_world_2d().direct_space_state.cast_motion(query)[0]
    var safe_distance := maxf(0.0, safe_fraction * (length + 0.25) - 0.25)
    return motion.normalized() * minf(length, safe_distance)

func _stop_mini() -> void:
    if is_instance_valid(cast_fx):
        cast_fx.queue_free()
    cast_fx = null

func _cancel_cast() -> void:
    _finish_action_cooldown()
    if is_instance_valid(class_audio) and transition in ["rogue_priest_prepare", "rogue_priest_hold"]:
        class_audio.stop_cue("formation")
    _stop_mini()
    active_slot = -1
    transition = ""
    body.velocity.x = 0.0
    current.play("idle")

func cancel_skill() -> void:
    if is_instance_valid(class_audio) and transition in ["rogue_priest_prepare", "rogue_priest_hold"]:
        class_audio.stop_cue("formation")
    if transition == "rogue_priest_channel":
        _finish_channel()
    elif transition in ["rogue_priest_prepare", "rogue_priest_hold"]:
        skill_progress_finished.emit(minf(skill_time / skill_duration, 1.0), false)
    _stop_mini()
    queued_slot = -1
    queued_order = -1
    super.cancel_skill()
    if transition.begins_with("rogue_priest_"):
        _cancel_cast()

func _animation_looped(sprite: AnimatedSprite2D) -> void:
    if sprite == current and not previewing and transition == "attack" and _control_pressed("qa_attack"):
        if queued_slot >= 0:
            transition = ""
            current.play("idle")
            return
        var aim := super._attack_aim()
        if absf(aim.x) > 0.1:
            facing = 1 if aim.x > 0.0 else -1
            attack_facing = facing
            current.flip_h = facing < 0
        basic_elapsed = 0.0
        basic_released = false
        var movement := _control_axis("qa_left", "qa_right")
        _update_attack_variant(movement, body.is_on_floor())
        return
    super._animation_looped(sprite)

func _animation_finished(sprite: AnimatedSprite2D) -> void:
    if sprite == current and transition == "attack" and queued_slot >= 0:
        transition = ""
        current.play("idle")
        return
    super._animation_finished(sprite)

func _update_camera_and_pointer(delta: float) -> void:
    if not _uses_local_aim():
        return
    var desired := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
    range_preview.visible = false
    area_preview.visible = false
    target_cursor.visible = false
    powder_guide.visible = false
    aim_pointer.visible = false
    _style_skill_guides(active_slot, [range_preview, area_preview, target_cursor, powder_guide])
    var selected_target: CanvasItem
    if active_slot == 0 and transition in ["rogue_priest_prepare", "rogue_priest_hold"]:
        range_preview.show_area(body.global_position + Vector2(0, -40), CAST_RANGE)
        var point := _priest_input_point()
        selected_target = _recipient_at(point) if target_selector_moved[0] else body
        target_cursor.show_at(point, target_selector_moved[0] and not is_instance_valid(selected_target))
        var lead := point - body.global_position - Vector2(0, -40)
        desired.x = clampf(desired.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
        desired.y = clampf(desired.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
    elif active_slot == 1 and transition in ["rogue_priest_prepare", "rogue_priest_channel"]:
        var direction := _input_direction(1)
        if direction.length() < 0.1:
            direction = Vector2(facing, 0)
        powder_guide.visible = true
        var excluded := PENANCE_BOLT.collision_exclusions(self)
        powder_guide.update_trajectory(get_world_2d().direct_space_state, _penance_origin(), direction * BOLT_SPEED, 0.0, BOLT_LIFETIME, 1.0 / Engine.physics_ticks_per_second, excluded, PENANCE_BOLT.MASK, 1, PENANCE_BOLT.trace, BOLT_TRAVEL_DISTANCE)
        if powder_guide.impact_found:
            area_preview.show_area(powder_guide.impact_position, BOLT_RADIUS)
    elif active_slot in [2, 3] and transition in ["rogue_priest_prepare", "rogue_priest_hold"]:
        area_preview.show_area(body.global_position + Vector2(0, -40), CIRCLE_RADIUS if active_slot == 2 else BARRIER_RADIUS)
    _update_target_highlight(selected_target, active_slot)
    $Camera2D.global_position = $Camera2D.global_position.lerp(desired + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))
    queue_redraw()

func get_qa_status() -> String:
    var shield := float(_state(body).shield)
    var ally_key := "" if qa_use_skill_arena_shortcuts else " • L damage allies"
    return "PRIEST QA | WASD move • J attack • Shift dash • Z/X/C/V skills • Q cancel • E ally revive\nO projectiles%s • H self damage • R reset • T down • Y revive • U ghost\nI dummy movement%s\n%s | HP %.0f | shield %.0f | Barrier %.1f" % [ally_key, _qa_clip_hint(), skill_note, test_health, shield, barrier_left]
