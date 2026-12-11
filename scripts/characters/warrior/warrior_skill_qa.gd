extends "res://scripts/characters/shared/character_action_qa.gd"

signal skill_progress_started(icon_path: String, hold_action: String)
signal skill_progress_changed(progress: float)
signal skill_progress_finished(progress: float, completed: bool)

# All numbers below are temporary QA fixtures, not approved combat balance.
const TEST_WHIRL_INTERVAL := 0.35
const WILD_DURATION := 6.0
const BERSERKER_DURATION := 10.0
const BERSERKER_SPEED_DURATION := 2.0
const WHIRLWIND_DURATION := 5.25
const THROW_ANIMATION_RATE := 1.3
const TEST_REVIVE_TIME := 2.0
const TEST_REVIVE_RANGE := 150.0
const WILD_ACTIVATION_SECONDS := 0.3
const BERSERKER_CAST_SECONDS := 1.5
const HIT_HEAL_INTERVAL := 0.1
const THROW_RELEASE_DELAY := 0.3
const THROW_PROJECTILE := preload("res://scripts/warrior_test_projectile.gd")
const SKILL_ACTIONS := ["qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3"]
const SKILL_BUFFER_WINDOW := 0.2

var skill_assets: Dictionary = {}
var skill_icons: Dictionary = {}
var throw_aiming := false
var throw_charge := 0.0
var pointer_aim := Vector2.ZERO
var attack_pointer_aim := Vector2.ZERO
var throw_direction := Vector2.RIGHT
var throw_release_left := -1.0
var throw_spawned := false
var throw_power := 0.0
var whirlwind_tick := 0.0
var whirlwind_left := 0.0
var whirlwind_recovery_left := 0.0
var wild_left := 0.0
var berserk_left := 0.0
var channel_left := 0.0
var preparation_elapsed := 0.0
var preparation_total := 1.0
var revive_progress := 0.0
var revive_holding := false
var basic_elapsed := 0.0
var basic_delivered := false
var passive_stacks := 0
var passive_cooldown := 0.0
var hit_heal_cooldown := 0.0
var passive_stack_left := 0.0
var skill_note := "Warrior test values"
var effect_nodes: Dictionary = {}
var aim_pointer: Node2D
var trajectory_guide: Node2D
var original_bindings: Dictionary = {}
var wind_trace_left := 0.0
var pending_skill: Dictionary = {}
var skill_press_order := [0, 0, 0, 0]
var skill_press_serial := 0
var suppressed_skills := [false, false, false, false]
var warrior_audio: Node

func _ready() -> void:
    var data = CLASS_CATALOG.skill_manifest(&"warrior")
    if not data is Dictionary or not data.has("assets"):
        push_error("Warrior phase 2 manifest is missing")
        return
    skill_assets = data.assets
    skill_icons = data.icons
    super._ready()
    # Descendant QA scenes select other classes and must not play Warrior cues.
    if _is_warrior_qa():
        skill_note = "Warrior test values; R resets targets"
        if stage_character_index < 0 and get_script().resource_path == "res://scripts/characters/warrior/warrior_skill_qa.gd":
            var encounter := preload("res://scripts/ui/warrior_encounter_qa.gd").new()
            encounter.name = "EncounterQA"
            add_child(encounter)
            var menu := preload("res://scenes/ui/in_game/InGameOverlay.tscn").instantiate()
            menu.name = "InGameOverlayQA"
            add_child(menu)
            menu.bind_player_hud(get_node("SkillHUD"), encounter)
        warrior_audio = preload("res://scripts/warrior_qa_audio.gd").new()
        warrior_audio.name = "WarriorAudio"
        add_child(warrior_audio)
        current.frame_changed.connect(_warrior_frame_changed)
    body.position = Vector2(410, 560)
    # This scene tests one character at a time; the eight-character lineup
    # remains available in the separate phase 1 scene.
    if _body_class_index() < 0:
        for index in range(NAMES.size()):
            get_node(NAMES[index] + "Label").visible = false
            if index != 0:
                sprites[index].visible = false
    if _body_class_index() in [-1, 0]:
        for action in ["whirlwind", "throw_ground", "throw_air", "wild_activate", "wild_run", "berserk_start", "berserk_loop"]:
            _add_skill_animation(current.sprite_frames, action)
        current.sprite_frames.set_animation_speed("wild_activate", float(current.sprite_frames.get_frame_count("wild_activate")) / WILD_ACTIVATION_SECONDS)
    if stage_character_index < 0:
        $Heading.visible = false
        $ReviewNote.visible = false
        help.visible = false
        status.visible = false
    trajectory_guide = preload("res://scripts/ui/projectile_trajectory_guide.gd").new()
    trajectory_guide.name = "ThrowTrajectoryGuide"
    add_child(trajectory_guide)
    aim_pointer = trajectory_guide

func _is_warrior_qa() -> bool:
    return get_script().resource_path in ["res://scripts/characters/warrior/warrior_skill_qa.gd"]

func _register_inputs() -> void:
    super._register_inputs()
    # The phase 2 keyboard layout reserves arrows for aim and X/Q/E for skills.
    for entry in [["qa_left", KEY_A], ["qa_right", KEY_D], ["qa_jump", KEY_W], ["qa_crouch", KEY_S], ["qa_previous", KEY_BRACKETLEFT], ["qa_next", KEY_BRACKETRIGHT], ["qa_down", KEY_T if _is_warrior_qa() else KEY_F9], ["qa_revive", KEY_Y if _is_warrior_qa() else KEY_F10], ["qa_ghost", KEY_U if _is_warrior_qa() else KEY_F11], ["qa_skill_weapon", KEY_Z], ["qa_skill_1", KEY_X], ["qa_skill_2", KEY_C], ["qa_skill_3", KEY_V], ["qa_cancel_skill", KEY_Q], ["qa_ally_revive", KEY_E], ["qa_aim_left", KEY_LEFT], ["qa_aim_right", KEY_RIGHT], ["qa_aim_up", KEY_UP], ["qa_aim_down", KEY_DOWN]]:
        var action: String = entry[0]
        var existed := InputMap.has_action(action)
        original_bindings[action] = {"existed": existed, "events": InputMap.action_get_events(action).duplicate() if existed else []}
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        InputMap.action_erase_events(action)
        var event := InputEventKey.new()
        event.physical_keycode = entry[1]
        InputMap.action_add_event(action, event)

func _exit_tree() -> void:
    for action in original_bindings:
        _control_release(action)
        if original_bindings[action].existed:
            InputMap.action_erase_events(action)
            for event in original_bindings[action].events:
                InputMap.action_add_event(action, event)
        else:
            InputMap.erase_action(action)

func _input(event: InputEvent) -> void:
    if stage_character_index >= 0:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if not qa_class_selection_managed and event.physical_keycode >= KEY_2 and event.physical_keycode <= KEY_8:
            skill_note = "Warrior is the first phase 2 character; other classes remain in phase 1 QA."
            return
        if event.physical_keycode == (KEY_R if _is_warrior_qa() else KEY_F8):
            dash_cooldown_timer.stop()
            if has_node("TestEnemy"): $TestEnemy.reset_fixture()
            if has_node("TestAlly"): $TestAlly.reset_fixture()
            test_health = max_health
            passive_stacks = 0
            passive_cooldown = 0.0
            hit_heal_cooldown = 0.0
            passive_stack_left = 0.0
            skill_note = "QA enemy and ally reset"
            return
        if event.physical_keycode == (KEY_H if _is_warrior_qa() else KEY_F7):
            take_test_damage(20.0)
            return
    super._input(event)

func _add_skill_animation(frames: SpriteFrames, action: String) -> void:
    preload("res://scripts/characters/shared/character_frame_loader.gd").add_skill_clip(frames, action, skill_assets[action])

func _get_move_speed() -> float:
    var speed := MOVE_SPEED * (0.5 if transition == "attack" else 1.0)
    if berserk_left > BERSERKER_DURATION - BERSERKER_SPEED_DURATION:
        speed = MOVE_SPEED * 2.0
    elif wild_left > 0.0:
        speed = 240.0
    speed *= movement_speed_multiplier()
    var slow = get_node_or_null("MonsterQASlow")
    return speed * slow.multiplier() if slow else speed

func _attack_requested() -> bool:
    return not throw_aiming and (_control_just_pressed("qa_attack") or _control_pressed("qa_attack"))

func request_down() -> bool:
    if current != null and not previewing and mode == "alive" and body.is_on_floor():
        cancel_skill()
    var accepted := super.request_down()
    if accepted:
        _warrior_cue("down")
    return accepted

func request_revive() -> bool:
    var accepted := super.request_revive()
    if accepted:
        _warrior_cue("revive")
    return accepted

func _warrior_cue(cue: String, world_position: Variant = null) -> void:
    if is_instance_valid(warrior_audio) and selected == 0:
        warrior_audio.play_cue(cue, world_position)

func _warrior_frame_changed() -> void:
    if is_instance_valid(warrior_audio) and selected == 0 and mode == "alive" and not previewing and body.is_on_floor() and absf(body.velocity.x) > 5.0 and current.animation in [&"move", &"wild_run"] and current.frame in [1, 5]:
        _warrior_cue("footstep")

func _is_drop_platform(collider: Object) -> bool:
    return super._is_drop_platform(collider) or (collider != null and collider in [get_node_or_null("PlatformOne"), get_node_or_null("PlatformTwo"), get_node_or_null("PlatformThree")])

func _ensure_animation(action: String) -> void:
    if action == "move" and (wild_left > 0.0 or berserk_left > 0.0):
        action = "wild_run"
    super._ensure_animation(action)

func _physics_process(delta: float) -> void:
    if current == null:
        return
    _set_animation_rate(action_speed_multiplier())
    var was_grounded := body.is_on_floor()
    var previous_transition := transition
    var dash_requested := _dash_requested()
    if dash_requested:
        cancel_skill()
        revive_holding = false
        revive_progress = 0.0
        _begin_dash()
    _update_timers(delta)
    if mode == "alive" and not previewing:
        if _control_pressed("qa_attack"):
            var keyboard_aim := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
            if keyboard_aim.length() > 0.1 and transition in ["", "jump"]:
                _apply_attack_aim(keyboard_aim)
        if not dash_requested:
            _handle_skills(delta)
            _handle_revive(delta)
        if transition in ["attack", "skill_whirlwind"] and body.is_on_floor() and not crouched and not _control_pressed("qa_crouch") and not _dash_requested() and _control_pressed("qa_jump"):
            body.velocity.y = JUMP_SPEED
    else:
        pending_skill.clear()
        for slot in range(SKILL_ACTIONS.size()):
            if _control_pressed(SKILL_ACTIONS[slot]):
                suppressed_skills[slot] = true
    if transition in ["skill_throw", "skill_wild", "skill_berserk_start", "skill_berserk_loop", "skill_revive", "skill_whirl_recovery"]:
        if _dash_requested() or (stage_character_index < 0 and _control_just_pressed("qa_down")):
            cancel_skill()
            revive_holding = false
            revive_progress = 0.0
            transition = ""
            super._physics_process(delta)
        else:
            body.velocity.x = 0.0
            if not body.is_on_floor():
                body.velocity.y += GRAVITY * delta
            body.move_and_slide()
    else:
        super._physics_process(delta)
    if is_instance_valid(warrior_audio) and (transition != "skill_whirlwind" or previewing or mode != "alive"):
        warrior_audio.stop_whirlwind()
    if mode == "alive" and not previewing:
        if was_grounded and body.velocity.y < -100.0:
            _warrior_cue("jump")
        elif not was_grounded and body.is_on_floor():
            _warrior_cue("land")
        if previous_transition != "dash" and transition == "dash":
            _warrior_cue("dash")
    if transition == "attack" and mode == "alive":
        current.speed_scale = 1.4 if berserk_left > 0.0 else 1.0
        basic_elapsed += delta * animation_rate * current.speed_scale
        if basic_elapsed >= 0.3 / BASIC_ATTACK_RATE and not basic_delivered:
            basic_delivered = true
            _deliver_basic_hit()
    else:
        current.speed_scale = 1.5 if transition == "skill_whirlwind" else 1.0
    _update_aim_pointer()
    _update_camera()
    for key in effect_nodes:
        if is_instance_valid(effect_nodes[key]):
            effect_nodes[key].flip_h = current.flip_h
    if wild_left > 0.0 and absf(body.velocity.x) > 5.0 and effect_nodes.has("wind"):
        wind_trace_left -= delta
        if wind_trace_left <= 0.0:
            wind_trace_left = 0.18
            _leave_wind_trace()

func _update_timers(delta: float) -> void:
    for i in range(skill_cooldowns.size()):
        skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - delta)
    passive_cooldown = maxf(0.0, passive_cooldown - delta)
    hit_heal_cooldown = maxf(0.0, hit_heal_cooldown - delta)
    if transition in ["skill_wild", "skill_berserk_start", "skill_berserk_loop"]:
        preparation_elapsed += delta * animation_rate
        skill_progress_changed.emit(minf(preparation_elapsed / preparation_total, 0.99))
    if transition == "skill_whirl_recovery":
        whirlwind_recovery_left -= delta * animation_rate
        if whirlwind_recovery_left <= 0.0:
            transition = ""
    if passive_stack_left > 0.0:
        passive_stack_left = maxf(0.0, passive_stack_left - delta)
        if passive_stack_left == 0.0:
            passive_stacks = 0
    if wild_left > 0.0:
        wild_left = maxf(0.0, wild_left - delta)
        if wild_left == 0.0:
            _stop_effect("wind")
            _play_effect("wind_end", false)
    if berserk_left > 0.0:
        berserk_left = maxf(0.0, berserk_left - delta)
        if berserk_left == 0.0:
            skill_cooldowns[3] = 16.0
            _stop_effect("aura")
            _play_effect("berserk_end", false)
    if transition == "skill_throw" and throw_release_left >= 0.0 and not throw_spawned:
        throw_release_left -= delta * animation_rate
        if throw_release_left <= 0.0:
            _spawn_throw()
    if transition == "skill_berserk_loop":
        channel_left -= delta * animation_rate
        if channel_left <= 0.0:
            skill_progress_finished.emit(1.0, true)
            transition = ""
            berserk_left = BERSERKER_DURATION
            current.play("idle")
            _play_effect("berserk_pulse", false)
            _start_loop_effect("aura", "berserk_aura")
            skill_note = "Berserker active (temporary QA values)"

func _handle_skills(delta: float) -> void:
    if _control_just_pressed("qa_cancel_skill"):
        cancel_skill()
    _update_skill_buffer()
    if transition == "skill_whirlwind":
        whirlwind_left = maxf(0.0, whirlwind_left - delta)
        if _control_just_pressed("qa_skill_weapon") or whirlwind_left <= 0.0:
            _end_whirlwind()
        else:
            whirlwind_tick -= delta
            if whirlwind_tick <= 0.0:
                whirlwind_tick += TEST_WHIRL_INTERVAL
                _hit_enemy(5.0, false, true)
    elif not throw_aiming and _control_just_pressed("qa_skill_weapon") and not suppressed_skills[0] and _skill_eligible(0) and transition == "":
        _begin_skill(0)

    if _control_just_pressed("qa_skill_1") and not suppressed_skills[1] and not throw_aiming and _skill_eligible(1) and transition in ["", "jump"]:
        _begin_skill(1)
    if throw_aiming:
        if _control_pressed("qa_skill_1"):
            throw_charge = minf(1.0, throw_charge + delta)
        skill_progress_changed.emit(throw_charge)
        if _control_just_released("qa_skill_1"):
            _commit_throw()
    if not throw_aiming and _control_just_pressed("qa_skill_2") and not suppressed_skills[2] and _skill_eligible(2) and transition == "":
        _begin_skill(2)
    if not throw_aiming and _control_just_pressed("qa_skill_3") and not suppressed_skills[3] and _skill_eligible(3) and transition == "":
        _begin_skill(3)

func _skill_eligible(slot: int) -> bool:
    return mode == "alive" and not previewing and not crouched and not _control_pressed("qa_crouch") and skill_cooldowns[slot] <= 0.0 and (slot != 3 or berserk_left <= 0.0) and (slot == 1 or body.is_on_floor())

func _begin_skill(slot: int, preserve_aim := false) -> void:
    match slot:
        0:
            transition = "skill_whirlwind"
            if is_instance_valid(warrior_audio) and selected == 0:
                warrior_audio.start_whirlwind()
            whirlwind_tick = 0.0
            whirlwind_left = WHIRLWIND_DURATION
            current.play("whirlwind")
            _start_loop_effect("whirl", "whirlwind_fx")
            skill_note = "Whirlwind: tap again to stop"
        1:
            throw_aiming = true
            throw_charge = 0.0
            if not preserve_aim:
                pointer_aim = Vector2.ZERO
            skill_progress_started.emit(skill_icons["throw"].path, "qa_skill_1")
            skill_note = "Throw Weapon: aim and release"
        2:
            transition = "skill_wild"
            _warrior_cue("wild_charge")
            current.play("wild_activate")
            _start_preparation("wild_activate", "wild", 0.0, "qa_skill_2")
            _queue_action_cooldown(2, 12.0)
            skill_note = "Wild Charge activation"
        3:
            transition = "skill_berserk_start"
            _warrior_cue("berserker")
            current.play("berserk_start")
            var start_duration := float(current.sprite_frames.get_frame_count("berserk_start")) / current.sprite_frames.get_animation_speed("berserk_start") * animation_rate
            _start_preparation("berserk_start", "berserk", maxf(0.0, BERSERKER_CAST_SECONDS - start_duration), "qa_skill_3")
            skill_note = "Berserker channel"

func _skill_remaining() -> float:
    if transition == "skill_whirlwind":
        return whirlwind_left + 0.15
    if transition == "skill_berserk_loop":
        return channel_left
    if transition == "skill_whirl_recovery":
        return whirlwind_recovery_left
    if transition in ["skill_throw", "skill_wild"] and current.is_playing():
        var frames := current.sprite_frames.get_frame_count(current.animation)
        var fps := current.sprite_frames.get_animation_speed(current.animation) * absf(current.get_playing_speed())
        if fps > 0.0:
            return (frames - current.frame - current.frame_progress) / fps
    return INF

func _update_skill_buffer() -> void:
    var available := _skill_remaining() <= SKILL_BUFFER_WINDOW
    for slot in range(SKILL_ACTIONS.size()):
        var action: String = SKILL_ACTIONS[slot]
        var pressed := _control_pressed(action)
        var just_pressed := _control_just_pressed(action)
        if just_pressed:
            skill_press_serial += 1
            skill_press_order[slot] = skill_press_serial
        if not pressed:
            suppressed_skills[slot] = false
        if not pending_skill.is_empty() and pending_skill.slot == slot:
            if slot == 1 and (pressed or _control_just_released(action)):
                pending_skill.direction = _get_throw_direction()
            if not pressed:
                pending_skill.released = true
        # A new press on the transition boundary can replace the existing request.
        if (available or (not pending_skill.is_empty() and transition == "" and just_pressed)) and not suppressed_skills[slot] and (pressed or just_pressed) and _skill_eligible(slot):
            if skill_press_order[slot] > int(pending_skill.get("order", -1)):
                pending_skill = {"slot": slot, "order": skill_press_order[slot], "released": not pressed, "direction": _get_throw_direction()}
    if transition == "" and not throw_aiming and not pending_skill.is_empty():
        var request := pending_skill.duplicate()
        pending_skill.clear()
        var slot: int = request.slot
        if _skill_eligible(slot):
            _begin_skill(slot, slot == 1)
            if slot == 1 and request.released:
                _commit_throw(request.direction)

func _commit_throw(direction_override := Vector2.ZERO) -> void:
    skill_progress_finished.emit(throw_charge, throw_charge >= 1.0)
    throw_aiming = false
    throw_power = throw_charge
    throw_direction = direction_override if direction_override != Vector2.ZERO else _get_throw_direction()
    if absf(throw_direction.x) > 0.1:
        facing = 1 if throw_direction.x > 0 else -1
        current.flip_h = facing < 0
    transition = "skill_throw"
    throw_spawned = false
    throw_release_left = THROW_RELEASE_DELAY / THROW_ANIMATION_RATE
    _queue_action_cooldown(1, 2.0)
    current.play("throw_ground" if body.is_on_floor() else "throw_air", THROW_ANIMATION_RATE)
    skill_note = "Throw Weapon committed; charge and damage are QA values"

func _spawn_throw() -> void:
    throw_spawned = true
    _warrior_cue("throw_release")
    var projectile = THROW_PROJECTILE.new()
    add_child(projectile)
    projectile.impacted.connect(func(at: Vector2): _warrior_cue("throw_impact", at))
    var speed := lerpf(300.0, 520.0, throw_power)
    projectile.launch(self, body.global_position + Vector2(facing * 42, -54), throw_direction * speed, throw_power)

func _end_whirlwind(recover := true) -> void:
    if is_instance_valid(warrior_audio):
        warrior_audio.stop_whirlwind()
    _stop_effect("whirl")
    whirlwind_left = 0.0
    skill_cooldowns[0] = 6.0
    whirlwind_recovery_left = 0.15 if recover else 0.0
    transition = "skill_whirl_recovery" if recover else ""
    current.play("idle")
    skill_note = "Whirlwind stopped"

func can_cancel_skill() -> bool:
    return throw_aiming or transition in ["skill_whirlwind", "skill_whirl_recovery", "skill_throw", "skill_wild", "skill_berserk_start", "skill_berserk_loop"]

func cancel_skill() -> void:
    if is_instance_valid(warrior_audio):
        if transition == "skill_wild":
            warrior_audio.stop_cue("wild_charge")
        elif transition in ["skill_berserk_start", "skill_berserk_loop"]:
            warrior_audio.stop_cue("berserker")
    pending_skill.clear()
    for slot in range(SKILL_ACTIONS.size()):
        if _control_pressed(SKILL_ACTIONS[slot]):
            suppressed_skills[slot] = true
    if throw_aiming:
        skill_progress_finished.emit(throw_charge, false)
    elif transition in ["skill_wild", "skill_berserk_start", "skill_berserk_loop"]:
        skill_progress_finished.emit(minf(preparation_elapsed / preparation_total, 0.99), false)
    throw_aiming = false
    if is_instance_valid(aim_pointer):
        aim_pointer.visible = false
    if transition == "skill_whirlwind":
        _end_whirlwind(false)
    elif transition in ["skill_whirl_recovery", "skill_throw", "skill_wild", "skill_berserk_start", "skill_berserk_loop"]:
        transition = ""
        _finish_action_cooldown()
        current.play("idle")
        skill_note = "Skill canceled; released projectiles remain independent"

func cancel_skill_gesture(slot: int) -> void:
    var active := -1
    if throw_aiming or transition == "skill_throw":
        active = 1
    elif transition == "skill_wild":
        active = 2
    elif transition in ["skill_berserk_start", "skill_berserk_loop"]:
        active = 3
    elif transition in ["skill_whirlwind", "skill_whirl_recovery"]:
        active = 0
    if active >= 0 and slot != active:
        if not pending_skill.is_empty() and pending_skill.slot == slot:
            pending_skill.clear()
        suppressed_skills[slot] = true
    else:
        cancel_skill()

func _animation_finished(sprite: AnimatedSprite2D) -> void:
    if sprite != current or previewing:
        super._animation_finished(sprite)
        return
    match transition:
        "skill_throw":
            transition = ""
            _finish_action_cooldown()
        "skill_wild":
            skill_progress_finished.emit(1.0, true)
            transition = ""
            _finish_action_cooldown()
            wild_left = WILD_DURATION
            _play_effect("wind_appear", true, "wind", "wind_loop")
            skill_note = "Wild Charge active (temporary QA values)"
        "skill_berserk_start":
            transition = "skill_berserk_loop"
            channel_left = maxf(0.0, preparation_total - preparation_elapsed)
            current.play("berserk_loop")
        _:
            super._animation_finished(sprite)

func _start_preparation(action: String, icon: String, extra_seconds: float, hold_action: String) -> void:
    preparation_elapsed = 0.0
    var frames := current.sprite_frames.get_frame_count(action)
    var fps := current.sprite_frames.get_animation_speed(action)
    preparation_total = maxf(0.001, float(frames) * animation_rate / fps + extra_seconds)
    skill_progress_started.emit(skill_icons[icon].path, hold_action)

func _start_attack(direction: float, grounded: bool) -> void:
    var keyboard_aim := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
    _apply_attack_aim(keyboard_aim if absf(keyboard_aim.x) > 0.25 else attack_pointer_aim)
    basic_elapsed = 0.0
    basic_delivered = false
    super._start_attack(direction, grounded)

func _deliver_basic_hit() -> void:
    _warrior_cue("axe_swing")
    _play_effect("basic_motion", false)
    _hit_enemy(BASE_STATS.WARRIOR_AXE_DAMAGE, false, false)

func _hit_enemy(amount: float, slow: bool, circular: bool) -> void:
    var test_enemy = get_node_or_null("TestEnemy")
    var enemies: Array = [test_enemy] if is_instance_valid(test_enemy) else []
    for candidate in get_tree().get_nodes_in_group("rogue_test_enemies"):
        if candidate != test_enemy and candidate not in enemies: enemies.append(candidate)
    var encounter := get_node_or_null("EncounterQA")
    if encounter and encounter.boss_mode:
        if encounter.boss not in enemies and not encounter.external_mode: enemies.append(encounter.boss)
    var melee_multiplier := (1.5 if berserk_left > 0.0 else 1.0) * (1.0 + passive_stacks * 0.05)
    var landed := false
    for enemy in enemies:
        if _hit_one_enemy(enemy, amount * melee_multiplier, slow, circular):
            landed = true
    if landed:
        _trigger_killing_spree()

func _hit_one_enemy(enemy: Node2D, damage: float, slow: bool, circular: bool) -> bool:
    var hitbox = preload("res://scripts/class_hit_knockback.gd")
    var axe_hit: bool = hitbox.overlaps(body, enemy, facing, 10, 90, -70, -10)
    var in_range := axe_hit
    if circular:
        in_range = axe_hit or hitbox.overlaps(body, enemy, -facing, 10, 90, -70, -10)
        in_range = in_range or hitbox.overlaps(body, enemy, 1, -20, 20, -collision.shape.size.y, 0)
    var accepted := false
    var test_enemy = get_node_or_null("TestEnemy")
    if in_range and (enemy.is_in_group("rogue_test_enemies") or (enemy == test_enemy and enemy.process_mode != Node.PROCESS_MODE_DISABLED)):
        if enemy == test_enemy or enemy is Area2D:
            accepted = enemy.receive_test_hit(_oath_damage(damage), slow)
        else:
            accepted = _combat_hit(enemy, damage)
    if accepted:
        if not circular: preload("res://scripts/class_hit_knockback.gd").push(enemy, facing, 6)
        _warrior_cue("whirlwind_hit" if circular else "axe_hit", enemy.global_position)
        _play_world_effect("basic_impact", enemy.global_position + Vector2(0, -48))
    return accepted

func _trigger_killing_spree() -> void:
    if mode != "alive" or test_health <= 0.0:
        return
    if passive_cooldown <= 0.0:
        passive_stacks = mini(5, passive_stacks + 1)
        passive_cooldown = 0.5
        passive_stack_left = 5.0
    if is_zero_approx(hit_heal_cooldown):
        hit_heal_cooldown = HIT_HEAL_INTERVAL
        test_health = minf(max_health, test_health + (2.0 if berserk_left > 0.0 else 1.0))

func projectile_hit(enemy: Node, power: float) -> void:
    var encounter := get_node_or_null("EncounterQA")
    var damage := lerpf(8.0, 16.0, power)
    var accepted := false
    if enemy == get_node_or_null("TestEnemy") or (encounter and encounter.boss_mode and enemy == encounter.boss):
        accepted = enemy.receive_test_hit(_oath_damage(damage), true)
    elif enemy.is_in_group("rogue_test_enemies"):
        accepted = _combat_hit(enemy, damage)
    if accepted:
        _trigger_killing_spree()

func take_test_damage(amount: float) -> void:
    # No enemy combat system exists yet; this exposes temporary buff drawbacks.
    var modifier := (0.75 if wild_left > 0.0 else 1.0) * (1.3 if berserk_left > 0.0 else 1.0) * (0.9 if transition == "skill_whirlwind" else 1.0)
    if amount > 0.0 and test_health > 0.0: _flash_personal_damage()
    test_health = maxf(0.0, test_health - amount * modifier)
    skill_note = "QA damage applied; Wild Charge / Berserker modifiers are temporary"

func can_revive_ally() -> bool:
    if is_instance_valid(lan_match):
        return lan_match.can_revive(self)
    var ally = get_node_or_null("TestAlly")
    return mode == "alive" and ally != null and ally.downed and body.global_position.distance_to(ally.global_position) <= TEST_REVIVE_RANGE

func _handle_revive(delta: float) -> void:
    if is_instance_valid(lan_match):
        return
    if _control_just_pressed("qa_ally_revive") and can_revive_ally() and transition == "":
        revive_holding = true
        revive_progress = 0.0
        transition = "skill_revive"
    if revive_holding:
        if not _control_pressed("qa_ally_revive") or not can_revive_ally() or _control_pressed("qa_attack") or _control_pressed("qa_jump") or absf(_control_axis("qa_left", "qa_right")) > 0.1:
            revive_holding = false
            revive_progress = 0.0
            if transition == "skill_revive":
                transition = ""
            skill_note = "Revive interrupted"
        else:
            revive_progress = minf(1.0, revive_progress + delta / TEST_REVIVE_TIME)
            if revive_progress >= 1.0:
                $TestAlly.revive_fixture()
                revive_holding = false
                revive_progress = 0.0
                transition = ""
                skill_note = "Test ally revived"

func set_pointer_aim(value: Vector2) -> void:
    pointer_aim = value

func set_attack_aim(value: Vector2) -> void:
    attack_pointer_aim = value
    if transition in ["", "jump"]:
        _apply_attack_aim(value)

func _apply_attack_aim(value: Vector2) -> void:
    if absf(value.x) > 0.25:
        facing = 1 if value.x > 0.0 else -1
        current.flip_h = facing < 0

func _get_throw_direction() -> Vector2:
    var keyboard_aim := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
    var aim := pointer_aim if pointer_aim.length() > 8.0 else keyboard_aim
    if aim.length() < 0.2:
        var move_direction := _control_axis("qa_left", "qa_right")
        aim = Vector2(signf(move_direction) if absf(move_direction) > 0.1 else facing, 0)
    return aim.normalized()

func _predict_throw_origin(direction: Vector2) -> Vector2:
    var position := body.global_position
    if not body.is_on_floor():
        var dt := 1.0 / Engine.physics_ticks_per_second
        var vertical_speed := body.velocity.y
        var collision := KinematicCollision2D.new()
        for _step in range(ceili(THROW_RELEASE_DELAY / dt)):
            vertical_speed += GRAVITY * dt
            var motion := Vector2(0, vertical_speed * dt)
            if body.test_move(Transform2D(0.0, position), motion, collision):
                position += collision.get_travel()
                if collision.get_normal().y < -0.5:
                    break
                vertical_speed = 0.0
            else:
                position += motion
    var throw_facing := (1 if direction.x > 0 else -1) if absf(direction.x) > 0.1 else facing
    return position + Vector2(throw_facing * 42, -54)

func _update_aim_pointer() -> void:
    if not _uses_local_aim():
        return
    trajectory_guide.visible = throw_aiming
    if throw_aiming:
        var direction := _get_throw_direction()
        var origin := _predict_throw_origin(direction)
        var speed := lerpf(300.0, 520.0, throw_charge)
        var excluded: Array[RID] = preload("res://scripts/area_projectile_terrain.gd").one_way_exclusions(self)
        trajectory_guide.update_trajectory(get_world_2d().direct_space_state, origin, direction * speed, THROW_PROJECTILE.FLIGHT_GRAVITY, THROW_PROJECTILE.FLIGHT_LIFETIME, 1.0 / Engine.physics_ticks_per_second, excluded, 1 | 4, 1, Callable(), THROW_PROJECTILE.travel_range(throw_charge))

func _update_camera() -> void:
    if not _uses_local_aim():
        return
    var limits := Vector2(640.0, 7552.0) if stage_character_index >= 0 else qa_camera_x_limits
    $Camera2D.global_position.x = clampf(body.global_position.x, limits.x, limits.y)
    $Camera2D.global_position.y = _camera_base_y()
    if stage_character_index >= 0:
        $Camera2D.global_position += get_meta("stage_camera_pan", Vector2.ZERO)

func get_qa_status() -> String:
    if get_script().resource_path == "res://scripts/characters/warrior/warrior_skill_qa.gd":
        return "A/D move • W jump • S crouch/drop • J attack • Shift dash\nZ spin • X throw • C charge • V berserk • Q cancel • E revive\nH damage • R reset • T down • Y revive • U ghost • [/] clips • P preview\nB boss/wave • M next wave • G defeat • N boss damage • L stun\n%s | HP %.0f • stacks %d" % [skill_note, test_health, passive_stacks]
    return "WARRIOR QA | A/D move • W jump • S crouch (double S: drop) • J attack • Shift dash\nZ Toggle Whirlwind • X Throw • C Wild Charge • V Berserker • Arrows aim • Q cancel • E ally revive\nH damage • R reset • T down • Y revive Warrior • U ghost • [ / ] clips • P preview\n" + skill_note + " | HP %.0f • passive stacks %d • buffs %.1f / %.1f" % [test_health, passive_stacks, wild_left, berserk_left]

func _make_effect(action: String) -> AnimatedSprite2D:
    var spec: Dictionary = skill_assets[action]
    var sprite := AnimatedSprite2D.new()
    _tag_lan_effect(sprite)
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    _add_skill_animation(frames, action)
    sprite.sprite_frames = frames
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.scale = Vector2.ONE * (2.4 if action.begins_with("berserk_") else 2.0)
    preload("res://scripts/projectile_perception.gd").register_action(sprite, self, action)
    if _uses_actor_skill_lights():
        preload("res://scripts/terrain_skill_light.gd").attach(sprite, action, "warrior", self)
    return sprite

func _play_effect(action: String, chain := false, key := "", next_action := "") -> void:
    var fx := _make_effect(action)
    body.add_child(fx)
    # Provisional reach placement; exact per-frame axe attachment needs review.
    fx.position = Vector2(facing * 42 if action == "basic_motion" else 0, -52)
    fx.flip_h = facing < 0
    fx.z_index = -1 if action.begins_with("wind") or action.begins_with("berserk") else 1
    fx.animation_finished.connect(func():
        if chain and wild_left > 0.0:
            _start_loop_effect(key, next_action)
        fx.queue_free()
    )
    fx.play(action)

func _start_loop_effect(key: String, action: String) -> void:
    _stop_effect(key)
    var fx := _make_effect(action)
    body.add_child(fx)
    fx.position = Vector2(0, -52)
    if key == "whirl":
        fx.scale *= 1.3
        fx.speed_scale = 1.5
    fx.z_index = -1 if key in ["wind", "aura"] else 1
    fx.play(action)
    effect_nodes[key] = fx

func _stop_effect(key: String) -> void:
    if effect_nodes.has(key) and is_instance_valid(effect_nodes[key]):
        effect_nodes[key].queue_free()
    effect_nodes.erase(key)

func _play_world_effect(action: String, position_at: Vector2) -> void:
    var fx := _make_effect(action)
    add_child(fx)
    fx.global_position = position_at
    fx.animation_finished.connect(fx.queue_free)
    fx.play(action)

func _leave_wind_trace() -> void:
    var active: AnimatedSprite2D = effect_nodes.get("wind")
    if not is_instance_valid(active):
        return
    var trace := Sprite2D.new()
    trace.texture = active.sprite_frames.get_frame_texture("wind_loop", active.frame)
    trace.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    trace.scale = active.scale
    trace.flip_h = active.flip_h
    trace.modulate.a = 0.35
    trace.z_index = -1
    add_child(trace)
    trace.global_position = active.global_position
    var tween := create_tween()
    tween.tween_property(trace, "modulate:a", 0.0, 0.35)
    tween.tween_callback(trace.queue_free)
