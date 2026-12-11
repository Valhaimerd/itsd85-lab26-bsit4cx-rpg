extends "res://scripts/characters/rogue/rogue_skill_qa.gd"

const ARCHER_PROJECTILE := preload("res://scripts/archer_test_projectile.gd")
const BOW_ANIMATION_SPEED := 1.5
const DRAW_SECONDS := 0.8 / BOW_ANIMATION_SPEED
const RELEASE_ANIMATION_SPEED := BOW_ANIMATION_SPEED * 1.5
const RELEASE_SECONDS := 0.8 / RELEASE_ANIMATION_SPEED
const POWER_CHARGE_SECONDS := 1.5 - DRAW_SECONDS
const BARRAGE_PREP_SECONDS := 0.6
const RAIN_PREP_SECONDS := 0.8
const RAIN_RANGE := 720.0
const RAIN_RADIUS := 130.0
const RAIN_ARROWS_PER_BUNDLE := 5
const ARROW_SPEED := 900.0
const ARROW_MIN_SPEED := 600.0
const ARROW_MAX_SPEED := 900.0
const MAX_ARROWS := 16
const AMMO_RECHARGE_SECONDS := 4.0
const POWER_DURATION := 15.0
const POWER_MARK_CAP := 5
const BARRAGE_ARROW_DAMAGE := 12.0
const BASIC_ARROW_KNOCKBACK := 14.0

var arrows := MAX_ARROWS
var ammo_recharge_elapsed := 0.0
var prepared_arrows := 0
var power_remaining := 0.0
var draw_power := false
var bow_aim := Vector2.RIGHT
var bow_release_aim := Vector2.ZERO
var bow_preview_aim := Vector2.ZERO
var bow_suppressed := false
var stand_for_kick := false
var charge_time := 0.0
var skill_direction := Vector2.RIGHT
var skill_origin := Vector2.ZERO
var rain_target := Vector2.ZERO
var rain_valid := false
var rain_surface: CollisionObject2D
var shot_count := 0
var projectile_count := 0
var rain_jobs: Array[Dictionary] = []
var rain_spawned := 0
var marked: Dictionary = {}
var rhythm_stacks := 0
var rhythm_left := 0.0
var active_fx: AnimatedSprite2D
var keyboard_rain := Vector2.ZERO
var keyboard_rain_active := false
var queued_slot := -1
var queued_order := 0
var queued_released := false
var queued_direction := Vector2.ZERO
var kick_delivered := false
var kick_motion_played := false

func _ready() -> void:
    var indicator_material := CanvasItemMaterial.new()
    indicator_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = indicator_material
    super._ready()
    var manifest: Dictionary = CLASS_CATALOG.skill_manifest(&"archer")
    skill_assets = manifest.assets
    skill_icons = manifest.icons
    select_character(2)
    body.position = Vector2(410, 560)
    for index in range(NAMES.size()):
        if sprites[index] != null:
            sprites[index].visible = index == 2
    for action in ["rain_draw", "rain_hold", "rain_fire"]:
        _add_skill_animation(current.sprite_frames, action)
    skill_note = "Archer QA: temporary skill values"

func target_range_for_skill(slot: int) -> float:
    return RAIN_RANGE if slot == 3 else super.target_range_for_skill(slot)

func _get_move_speed() -> float:
    var slow = get_node_or_null("MonsterQASlow")
    return MOVE_SPEED * movement_speed_multiplier() * (slow.multiplier() if slow else 1.0)

func _attack_requested() -> bool:
    return arrows > 0 and not bow_suppressed and _control_pressed("qa_attack") and not _control_pressed("qa_crouch") and active_slot < 0

func _rhythm_time_scale() -> float:
    return 1.0 - 0.1 * rhythm_stacks

func _physics_process(delta: float) -> void:
    if current == null:
        return
    var release_aim := bow_release_aim
    bow_release_aim = Vector2.ZERO
    _advance_ammo(delta)
    _advance_power(delta)
    var previous := transition
    var kick_held := _control_pressed("qa_kick") or _control_pressed("qa_skill_weapon")
    if crouched and (_control_pressed("qa_attack") or kick_held) and _can_stand():
        stand_for_kick = kick_held
        _control_release("qa_crouch")
    if not kick_held:
        stand_for_kick = false
    if not _control_pressed("qa_attack"):
        bow_suppressed = false
    elif transition in ["bow_draw", "bow_hold"] and not body.is_on_floor():
        bow_suppressed = true
    if transition in ["bow_draw", "bow_hold"] and _control_pressed("qa_attack"):
        _set_bow_direction(_attack_aim())
    var bow_released := not _control_pressed("qa_attack") and (not is_instance_valid(lan_match) or _control_just_released("qa_attack"))
    if mode == "alive" and transition == "bow_hold" and bow_released and body.is_on_floor() and not _dash_requested():
        if release_aim != Vector2.ZERO:
            _set_bow_direction(release_aim)
        skill_progress_finished.emit(minf(charge_time / POWER_CHARGE_SECONDS, 1.0), charge_time >= POWER_CHARGE_SECONDS)
        fire_archer_arrow(bow_aim, "power" if draw_power and prepared_arrows > 0 else "basic", charge_time / POWER_CHARGE_SECONDS)
        arrows -= 1
        if draw_power and prepared_arrows > 0:
            prepared_arrows -= 1
            if prepared_arrows == 0:
                _finish_power_shot()
        transition = "bow_release"
        current.speed_scale = 1.0
        current.play("bow_release", RELEASE_ANIMATION_SPEED * BASIC_ATTACK_RATE)
    super._physics_process(delta)
    if stand_for_kick and transition == "" and not crouched and body.is_on_floor() and kick_held:
        stand_for_kick = false
        transition = "kick"
        current.play("kick")
    if previous != "kick" and transition == "kick":
        _begin_kick_effect()
    if transition == "kick" and not kick_motion_played and current.frame >= 3:
        kick_motion_played = true
        _class_cue("kick")
        var kick_motion := _play_effect_at("kick_motion", body.global_position + Vector2(facing * 42, -45))
        kick_motion.scale *= 2.1
    if transition == "kick" and not kick_delivered and current.frame >= 4:
        kick_delivered = true
        for enemy in get_tree().get_nodes_in_group("rogue_test_enemies"):
            var offset: Vector2 = enemy.global_position - body.global_position
            if enemy.alive and preload("res://scripts/class_hit_knockback.gd").overlaps(body, enemy, facing, 35, 100, -50, 0) and _combat_hit(enemy, 6.0):
                preload("res://scripts/class_hit_knockback.gd").push(enemy, facing, 15)
                _class_cue("kick_hit", enemy.global_position)
                var kick_hit := _play_effect_at("kick_hit", enemy.global_position + Vector2(0, -40))
                kick_hit.scale *= 1.5
    if previous != "bow_draw" and transition == "bow_draw":
        _class_cue("bow_draw")
        draw_power = prepared_arrows > 0
        bow_aim = _attack_aim()
        charge_time = 0.0
        skill_progress_started.emit(skill_icons["Bow Arrow"].path, "qa_attack")
    elif previous == "bow_draw" and transition not in ["bow_draw", "bow_hold"]:
        if is_instance_valid(class_audio):
            class_audio.stop_cue("bow_draw")
        current.speed_scale = 1.0
        skill_progress_finished.emit(minf(float(current.frame) / 8.0, 0.99), false)
    if transition == "bow_draw":
        current.speed_scale = BOW_ANIMATION_SPEED * BASIC_ATTACK_RATE * (1.0 + 0.1 * rhythm_stacks)
        skill_progress_changed.emit(minf((float(current.frame) + current.frame_progress) / 8.0, 0.99))
    elif transition == "bow_hold":
        current.speed_scale = 1.0
        charge_time = minf(POWER_CHARGE_SECONDS, charge_time + delta / _rhythm_time_scale())
        skill_progress_changed.emit(charge_time / POWER_CHARGE_SECONDS)
        _show_aim_pose(bow_aim)
    elif previous == "bow_hold" and transition != "bow_release":
        skill_progress_finished.emit(minf(charge_time / POWER_CHARGE_SECONDS, 1.0), false)
    if rhythm_left > 0.0:
        rhythm_left = maxf(0.0, rhythm_left - delta)
        if rhythm_left == 0.0:
            rhythm_stacks = 0
    _advance_marks(delta)
    _advance_rain_jobs(delta)

func _animation_finished(sprite: AnimatedSprite2D) -> void:
    var prior := transition
    super._animation_finished(sprite)
    if sprite == current and prior == "bow_draw" and transition == "bow_hold":
        current.speed_scale = 1.0
        skill_progress_finished.emit(1.0, true)
        skill_progress_started.emit(skill_icons["Bow Arrow"].path, "qa_attack")
    elif sprite == current and prior == "kick" and transition == "kick":
        _begin_kick_effect()

func _begin_kick_effect() -> void:
    kick_delivered = false
    kick_motion_played = false

func _advance_ammo(delta: float) -> void:
    if arrows >= MAX_ARROWS:
        ammo_recharge_elapsed = 0.0
        return
    ammo_recharge_elapsed += delta
    while ammo_recharge_elapsed >= AMMO_RECHARGE_SECONDS and arrows < MAX_ARROWS:
        ammo_recharge_elapsed -= AMMO_RECHARGE_SECONDS
        arrows += 1
    if arrows >= MAX_ARROWS:
        ammo_recharge_elapsed = 0.0

func _activate_power_shot() -> void:
    _class_cue("power")
    prepared_arrows = 5
    power_remaining = POWER_DURATION
    if not is_instance_valid(active_fx):
        _start_power_fx()
    skill_cooldowns[1] = 10.0
    skill_note = "Power Shot prepared: next draw"

func _advance_power(delta: float) -> void:
    if power_remaining > 0.0:
        power_remaining = maxf(0.0, power_remaining - delta)
        if power_remaining == 0.0:
            _finish_power_shot()

func _finish_power_shot() -> void:
    prepared_arrows = 0
    power_remaining = 0.0
    _finish_power_fx()

func _show_aim_pose(direction: Vector2) -> void:
    if absf(direction.x) > 0.1:
        facing = 1 if direction.x > 0.0 else -1
        current.flip_h = facing < 0
    var action := "aim_hold_up" if direction.y < -0.38 else ("aim_hold_down" if direction.y > 0.38 else "aim_hold_forward")
    _ensure_animation(action)

func arrow_speed_for_charge(charge: float) -> float:
    return lerpf(ARROW_MIN_SPEED, ARROW_MAX_SPEED, clampf(charge, 0.0, 1.0))

func _bow_origin(direction: Vector2) -> Vector2:
    var aim_facing := (1 if direction.x > 0.0 else -1) if absf(direction.x) > 0.1 else facing
    return body.global_position + Vector2(aim_facing * 12, -48)

func arrow_collision_exclusions() -> Array[RID]:
    return preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(self)

func fire_archer_arrow(direction: Vector2, kind: String, charge: float = 1.0) -> void:
    if kind in ["basic", "power"]:
        if is_instance_valid(class_audio):
            class_audio.stop_cue("bow_draw")
        _class_cue("bow_release")
    var projectile = ARCHER_PROJECTILE.new()
    add_child(projectile)
    var aim := direction.normalized() if direction.length() > 0.1 else Vector2(facing, 0)
    var amount := clampf(charge, 0.0, 1.0)
    projectile.damage_scale = lerpf(BASE_STATS.ARCHER_MIN_DRAW_MULTIPLIER, BASE_STATS.ARCHER_FULL_DRAW_MULTIPLIER, amount) if kind in ["basic", "power"] else 1.0
    var speed := arrow_speed_for_charge(amount) if kind in ["basic", "power"] else ARROW_SPEED
    projectile.launch(self, _bow_origin(aim), aim * speed, kind)
    projectile_count += 1

func archer_impact_sound(at: Vector2) -> void:
    _class_cue("arrow_impact", at)

func archer_arrow_hit(target: Node2D, kind: String, damage_scale: float = 1.0, travel_x: float = 0.0) -> void:
    var id := target.get_instance_id()
    var stacks := int(marked.get(id, {}).get("stacks", 0))
    var base_damage := BARRAGE_ARROW_DAMAGE if kind == "barrage" else BASE_STATS.ARCHER_ARROW_DAMAGE
    var damage := base_damage * (1.0 + 0.05 * stacks) * damage_scale
    if not _combat_hit(target, damage):
        return
    var from_basic := kind in ["basic", "power"]
    if from_basic or kind in ["barrage", "rain"]:
        var knockback := BASIC_ARROW_KNOCKBACK if from_basic else 2.0
        preload("res://scripts/class_hit_knockback.gd").push(target, signf(travel_x) if travel_x != 0.0 else facing, knockback)
    if from_basic:
        rhythm_stacks = mini(3, rhythm_stacks + 1)
        rhythm_left = 5.0
    if kind == "power" and target.alive:
        if not marked.has(id) or not is_instance_valid(marked[id].effect):
            var effect := _make_effect("power_mark")
            target.add_child(effect)
            effect.position = Vector2(0, -110)
            effect.play("power_mark")
            marked[id] = {"time": 5.0, "effect": effect, "stacks": mini(POWER_MARK_CAP, stacks + 1)}
        else:
            marked[id].time = 5.0
            marked[id].stacks = mini(POWER_MARK_CAP, stacks + 1)

func _input(event: InputEvent) -> void:
    if stage_character_index >= 0:
        return
    super._input(event)
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        arrows = MAX_ARROWS
        ammo_recharge_elapsed = 0.0
        _finish_power_shot()
        rhythm_stacks = 0
        rhythm_left = 0.0
        for id in marked.keys():
            if is_instance_valid(marked[id].effect):
                marked[id].effect.queue_free()
        marked.clear()

func _advance_marks(delta: float) -> void:
    for id in marked.keys():
        marked[id].time -= delta
        var target := instance_from_id(id)
        if marked[id].time <= 0.0 or target == null or not target.alive:
            if is_instance_valid(marked[id].effect):
                marked[id].effect.queue_free()
            marked.erase(id)

func _handle_skill_input(delta: float) -> void:
    if _control_just_pressed("qa_skill_weapon"):
        _control_press("qa_kick")
    if _control_just_released("qa_skill_weapon"):
        _control_release("qa_kick")
    for slot in [1, 2, 3]:
        if _control_just_pressed(SKILL_ACTIONS[slot]):
            press_serial += 1
            press_order[slot] = press_serial
    if _control_just_pressed("qa_skill_1") and skill_cooldowns[1] <= 0.0 and mode == "alive":
        if transition in ["", "bow_draw", "bow_hold"]:
            _activate_power_shot()
        elif _archer_remaining() <= 0.2:
            _queue_skill(1)
    for slot in [2, 3]:
        var action: String = SKILL_ACTIONS[slot]
        if _control_just_pressed(action) and _eligible(slot):
            if transition == "" and active_slot < 0:
                _begin_aim(slot)
            elif _archer_remaining() <= 0.2:
                _queue_skill(slot)
        if queued_slot == slot and _control_just_released(action):
            queued_slot = -1
        if active_slot == slot and transition in ["rogue_archer_barrage_aim", "rogue_archer_rain_aim"]:
            if slot == 3:
                _update_rain_target(delta)
            if _control_just_released(action):
                if skill_time < skill_duration or (slot == 3 and not rain_valid):
                    cancel_skill()
                    skill_note = "Canceled: preparation or target incomplete"
                else:
                    _commit_volley(slot)
    if _archer_remaining() <= 0.2:
        for slot in [1, 2, 3]:
            if slot != active_slot and _control_pressed(SKILL_ACTIONS[slot]) and skill_cooldowns[slot] <= 0.0 and press_order[slot] > queued_order and _eligible(slot):
                _queue_skill(slot)
    if queued_slot >= 0 and transition == "" and active_slot < 0:
        var next := queued_slot
        queued_slot = -1
        if _eligible(next):
            if next == 1:
                _activate_power_shot()
            elif _control_pressed(SKILL_ACTIONS[next]):
                _begin_aim(next)

func _archer_remaining() -> float:
    if transition in ["rogue_archer_barrage_fire", "rogue_archer_rain_fire"]:
        var cadence := 0.25 if active_slot == 2 else 0.35
        var recovery := RELEASE_SECONDS if active_slot == 2 else 0.8
        var until_last_shot := maxf(0.0, 2.0 * cadence - skill_time)
        var recovery_elapsed := maxf(0.0, skill_time - 2.0 * cadence)
        return (until_last_shot + maxf(0.0, recovery - recovery_elapsed) * _rhythm_time_scale()) / animation_rate
    if transition in ["kick", "bow_release"] and current.is_playing():
        var fps := current.sprite_frames.get_animation_speed(current.animation) * absf(current.get_playing_speed())
        if fps > 0.0:
            return (current.sprite_frames.get_frame_count(current.animation) - current.frame - current.frame_progress) / fps
    return INF

func _queue_skill(slot: int) -> void:
    queued_slot = slot
    queued_order = press_order[slot]

func _begin_aim(slot: int) -> void:
    _class_cue("bow_draw")
    active_slot = slot
    skill_time = 0.0
    skill_duration = BARRAGE_PREP_SECONDS if slot == 2 else RAIN_PREP_SECONDS
    shot_count = 0
    aiming_slots[slot] = true
    skill_event_delivered = false
    keyboard_rain_active = false
    rain_valid = false
    body.velocity.x = 0.0
    transition = "rogue_archer_barrage_aim" if slot == 2 else "rogue_archer_rain_aim"
    current.speed_scale = 1.0 / _rhythm_time_scale()
    current.play("bow_draw" if slot == 2 else "rain_draw", 0.8 / BARRAGE_PREP_SECONDS if slot == 2 else 1.0)
    skill_progress_started.emit(skill_icons["Barrage" if slot == 2 else "Rain of Arrows"].path, SKILL_ACTIONS[slot])
    skill_note = "Barrage preparation" if slot == 2 else "Rain of Arrows preparation"

func _start_power_fx() -> void:
    active_fx = _make_effect("barrage_appearance")
    _add_skill_animation(active_fx.sprite_frames, "barrage_loop")
    body.add_child(active_fx)
    active_fx.position = Vector2(0, -52)
    active_fx.play("barrage_appearance")
    var appearance := active_fx
    appearance.animation_finished.connect(func():
        if is_instance_valid(appearance) and active_fx == appearance and power_remaining > 0.0 and prepared_arrows > 0:
            appearance.play("barrage_loop")
    )

func _finish_power_fx() -> void:
    if is_instance_valid(active_fx):
        var previous := active_fx
        active_fx = null
        previous.queue_free()
        var fading := _make_effect("barrage_disappearance")
        body.add_child(fading)
        fading.position = Vector2(0, -52)
        fading.animation_finished.connect(fading.queue_free)
        fading.play("barrage_disappearance")

func _commit_volley(slot: int) -> void:
    if is_instance_valid(class_audio):
        class_audio.stop_cue("bow_draw")
    _class_cue("barrage" if slot == 2 else "rain")
    skill_progress_finished.emit(1.0, true)
    skill_direction = _input_direction(slot)
    if skill_direction == Vector2.ZERO:
        skill_direction = Vector2(facing, 0)
    if absf(skill_direction.x) > 0.1:
        facing = 1 if skill_direction.x > 0 else -1
        current.flip_h = facing < 0
    if slot == 3:
        facing = 1 if rain_target.x >= body.global_position.x else -1
        current.flip_h = facing < 0
    aiming_slots[slot] = false
    skill_aim[slot] = Vector2.ZERO
    skill_world[slot] = Vector2.ZERO
    _queue_action_cooldown(slot, 8.0 if slot == 2 else 20.0)
    skill_time = 0.0
    shot_count = 0
    transition = "rogue_archer_barrage_fire" if slot == 2 else "rogue_archer_rain_fire"
    skill_note = "Barrage volley" if slot == 2 else "Rain of Arrows volley"

func _step_skill(delta: float) -> void:
    var aiming := transition in ["rogue_archer_barrage_aim", "rogue_archer_rain_aim"]
    var firing := transition in ["rogue_archer_barrage_fire", "rogue_archer_rain_fire"]
    var recovering := firing and shot_count == 3
    var rhythm_scale := _rhythm_time_scale()
    if aiming or firing:
        current.speed_scale = 1.0 / rhythm_scale
    skill_time += delta * animation_rate / (rhythm_scale if aiming or recovering else 1.0)
    if not body.is_on_floor():
        body.velocity.y += GRAVITY * delta
        if aiming or firing:
            cancel_skill()
            body.move_and_slide()
            return
    body.velocity.x = 0.0
    body.move_and_slide()
    if aiming:
        skill_progress_changed.emit(minf(skill_time / skill_duration, 1.0))
        if skill_time >= skill_duration:
            if active_slot == 2:
                _show_aim_pose(_input_direction(2) if _input_direction(2) != Vector2.ZERO else Vector2(facing, 0))
            elif current.animation != "rain_hold":
                current.play("rain_hold")
    elif firing:
        var barrage := active_slot == 2
        var cadence := 0.25 if barrage else 0.35
        while shot_count < 3 and skill_time >= shot_count * cadence:
            _class_cue("bow_release")
            if barrage:
                fire_archer_arrow(skill_direction, "barrage")
                current.stop()
                current.play("bow_release", RELEASE_ANIMATION_SPEED)
            else:
                var bundle = ARCHER_PROJECTILE.new()
                add_child(bundle)
                bundle.launch(self, body.global_position + Vector2(facing * 22, -70), Vector2(facing * 0.22, -1).normalized() * 2800.0, "bundle")
                current.stop()
                current.play("rain_fire")
                var rain_direction := signf(rain_target.x - body.global_position.x)
                rain_jobs.append({"elapsed": 0.0, "delay": maxf(0.3, 1.0 - shot_count * 0.35), "count": 0, "target": rain_target, "surface": rain_surface, "direction": rain_direction})
            shot_count += 1
        var recovery := RELEASE_SECONDS if barrage else 0.8
        if shot_count == 3:
            var last_shot_time := 2.0 * cadence
            if not recovering:
                # Launch spacing uses normal action time. Rhythm only scales the recovery tail.
                skill_time = last_shot_time + (skill_time - last_shot_time) / rhythm_scale
            if skill_time >= last_shot_time + recovery:
                current.speed_scale = 1.0
                _end_skill()

func _rain_landing(center: Vector2, surface: CollisionObject2D, offset: float) -> Dictionary:
    var start := center + Vector2(offset, -0.05)
    var query := PhysicsRayQueryParameters2D.create(start, start + Vector2(0, RAIN_RADIUS), 1)
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.normal.y < -0.1 and center.distance_to(hit.position) <= RAIN_RADIUS:
        return hit
    return {"position": center, "collider": surface}

func _advance_rain_jobs(delta: float) -> void:
    for job in rain_jobs.duplicate():
        job.elapsed += delta
        while job.count < RAIN_ARROWS_PER_BUNDLE and job.elapsed >= job.delay + job.count * 0.18:
            var landing := _rain_landing(job.target, job.surface, randf_range(-RAIN_RADIUS * 0.8, RAIN_RADIUS * 0.8))
            var target: Vector2 = landing.position
            var camera: Camera2D = $Camera2D
            var top := minf(target.y - 300.0, camera.get_screen_center_position().y - 430.0)
            var slope: float = job.direction * 0.25
            var origin := Vector2(target.x - (target.y - top) * slope, top)
            var arrow = ARCHER_PROJECTILE.new()
            add_child(arrow)
            arrow.configure_rain(job.target, RAIN_RADIUS, landing.collider)
            arrow.launch(self, origin, Vector2(slope, 1).normalized() * ARROW_MAX_SPEED, "rain")
            rain_spawned += 1
            job.count += 1
        if job.count == RAIN_ARROWS_PER_BUNDLE:
            rain_jobs.erase(job)

func _update_rain_target(delta: float) -> void:
    var origin := body.global_position + Vector2(0, -40)
    var axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
    var point: Vector2 = skill_world[3]
    if skill_aim[3].length() <= 12.0 and axis.length() > 0.2:
        if not keyboard_rain_active:
            keyboard_rain = origin
            keyboard_rain_active = true
        keyboard_rain = origin + (keyboard_rain + axis.normalized() * 450.0 * delta - origin).limit_length(RAIN_RANGE)
        point = keyboard_rain
    elif skill_aim[3].length() <= 12.0:
        point = keyboard_rain if keyboard_rain_active else origin
    var query := PhysicsRayQueryParameters2D.create(point, point + Vector2(0, 600), 1)
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    rain_valid = not hit.is_empty() and origin.distance_to(hit.position) <= RAIN_RANGE
    rain_target = hit.position if rain_valid else point
    rain_surface = hit.collider as CollisionObject2D if rain_valid else null
    if rain_valid and absf(rain_target.x - body.global_position.x) > 0.1:
        facing = 1 if rain_target.x > body.global_position.x else -1
        current.flip_h = facing < 0

func cancel_skill() -> void:
    bow_release_aim = Vector2.ZERO
    bow_preview_aim = Vector2.ZERO
    if is_instance_valid(class_audio) and transition in ["bow_draw", "bow_hold", "rogue_archer_barrage_aim", "rogue_archer_rain_aim"]:
        class_audio.stop_cue("bow_draw")
    queued_slot = -1
    if transition in ["bow_draw", "bow_hold"]:
        bow_suppressed = _control_pressed("qa_attack")
        var progress := (float(current.frame) + current.frame_progress) / 8.0 if transition == "bow_draw" else charge_time / POWER_CHARGE_SECONDS
        skill_progress_finished.emit(minf(progress, 0.99), false)
        current.speed_scale = 1.0
        transition = ""
        current.play("idle")
    if active_slot in [2, 3]:
        current.speed_scale = 1.0
        if transition in ["rogue_archer_barrage_aim", "rogue_archer_rain_aim"]:
            skill_progress_finished.emit(minf(skill_time / skill_duration, 0.99), false)
    for slot in [2, 3]:
        skill_aim[slot] = Vector2.ZERO
        skill_world[slot] = Vector2.ZERO
    super.cancel_skill()

func cancel_skill_gesture(slot: int) -> void:
    if active_slot >= 0 and active_slot != slot:
        if queued_slot == slot:
            queued_slot = -1
        skill_aim[slot] = Vector2.ZERO
        skill_world[slot] = Vector2.ZERO
        aiming_slots[slot] = false
    else:
        cancel_skill()

func can_cancel_skill() -> bool:
    return transition in ["bow_draw", "bow_hold"] or super.can_cancel_skill()

func _set_bow_direction(direction: Vector2) -> void:
    bow_aim = direction
    if absf(bow_aim.x) > 0.1:
        facing = 1 if bow_aim.x > 0.0 else -1
        current.flip_h = facing < 0

func _bow_guide_aim() -> Vector2:
    if is_instance_valid(lan_match) and not lan_match.host and Input.is_action_pressed("qa_attack"):
        return _attack_aim()
    return bow_aim

func _update_camera_and_pointer(delta: float) -> void:
    if not _uses_local_aim():
        return
    var desired := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
    if active_slot == 3 and transition == "rogue_archer_rain_aim":
        var lead := rain_target - body.global_position
        desired.x = clampf(desired.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
        desired.y = clampf(desired.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
        target_cursor.show_at(rain_target, not rain_valid)
    else:
        target_cursor.visible = false
    $Camera2D.global_position = $Camera2D.global_position.lerp(desired + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))
    aim_pointer.visible = false
    var aiming_bow := transition in ["bow_draw", "bow_hold"]
    bow_preview_aim = _bow_guide_aim() if aiming_bow else Vector2.ZERO
    powder_guide.visible = aiming_bow or transition == "rogue_archer_barrage_aim"
    if powder_guide.visible:
        var direction := bow_preview_aim if aiming_bow else _input_direction(2)
        if direction == Vector2.ZERO:
            direction = Vector2(facing, 0)
        var origin := _bow_origin(direction)
        var speed := ARROW_SPEED if transition == "rogue_archer_barrage_aim" else arrow_speed_for_charge(charge_time / POWER_CHARGE_SECONDS if transition == "bow_hold" else 0.0)
        powder_guide.update_trajectory(get_world_2d().direct_space_state, origin, direction.normalized() * speed, ARCHER_PROJECTILE.ARROW_GRAVITY, ARCHER_PROJECTILE.FLIGHT_LIFETIME, 1.0 / Engine.physics_ticks_per_second, arrow_collision_exclusions())
    queue_redraw()

func _draw() -> void:
    if not _uses_local_aim():
        return
    if current == null:
        return
    if transition == "rogue_archer_rain_aim":
        var color := Color("f4c275") if rain_valid else Color("d35d54")
        draw_arc(to_local(body.global_position + Vector2(0, -40)), RAIN_RANGE, 0, TAU, 96, Color(0.91, 0.72, 0.43, 0.35), 2.0, true)
        draw_arc(to_local(rain_target), RAIN_RADIUS, 0, TAU, 64, color, 2.0, true)

func get_qa_status() -> String:
    return "ARCHER QA | WASD move • J draw • Shift dash • Z kick • X/C/V skills • Q cancel • E ally revive\nH damage • R reset • T down • Y revive • U ghost • I dummy movement • [ / ] clips • P preview\n%s | arrows %d | power %d (%.1fs) | Rhythm %d" % [skill_note, arrows, prepared_arrows, power_remaining, rhythm_stacks]
