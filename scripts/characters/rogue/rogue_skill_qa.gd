extends "res://scripts/characters/shared/character_action_qa.gd"

signal skill_progress_started(icon_path: String, hold_action: String)
signal skill_progress_changed(progress: float)
signal skill_progress_finished(progress: float, completed: bool)

const SKILL_ACTIONS := ["qa_skill_weapon", "qa_skill_1", "qa_skill_2", "qa_skill_3"]
const POWDER_THROW_SPEED := 520.0
const ROGUE_COOLDOWNS := [3.0, 12.0, 7.0, 12.0]
const MUTILATE_ANIMATION_RATE := 1.7
const DAGGER_TRAVEL_DISTANCE := 8.0 * TERRAIN_TILE_SIZE
const TARGET_RANGE := 240.0
const SWIPE_SPEED := 520.0
const SWIPE_DURATION := 0.25
const ROGUE_PROJECTILE := preload("res://scripts/rogue_test_projectile.gd")
var skill_assets: Dictionary = {}
var skill_icons: Dictionary = {}
var target_ranges: Array[float] = [0.0, 0.0, TARGET_RANGE, TARGET_RANGE]
var revive_progress := 0.0
var original_bindings: Dictionary = {}
var attack_pointer_aim := Vector2.ZERO
var skill_aim: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var skill_world: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var skill_note := "Rogue QA: temporary skill values"
var basic_elapsed := 0.0
var basic_released := false
var mutilate_immunity_left := 0.0
var dagger_launches := 0
var qa_poison_chance := 0.4
var poison_gate: Dictionary = {}
var active_slot := -1
var skill_time := 0.0
var skill_duration := 0.0
var skill_event_delivered := false
var skill_target: Node2D
var swipe_direction := 1
var swipe_elapsed := 0.0
var swipe_hits: Dictionary = {}
var revive_holding := false
var aiming_slots := [false, false, false, false]
var suppressed_slots := [false, false, false, false]
var pending_skill: Dictionary = {}
var press_order := [0, 0, 0, 0]
var press_serial := 0
var streak_left := 0.0
var aim_pointer: Node2D
var powder_guide: Node2D
var target_cursor: Node2D
var area_preview: Node2D
var range_preview: Node2D
var powder_direction := Vector2.RIGHT
const POWDER_STUN_RADIUS := 120.0
const MUTILATE_HIT_RADIUS := 100.0
const MUTILATE_HIT_TIME := 0.3 / MUTILATE_ANIMATION_RATE
const MUTILATE_DASH_SPEED := 650.0
const SHADOWSTEP_OFFSET := 70.0
# Largest alpha>=128 width in the approved burst's 64-pixel native frames.
const POWDER_PEAK_WIDTH := 43.0
var hovered_targets: Array = [null, null, null, null]
var last_aim_direction: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var last_aim_point: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var keyboard_cursor: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var keyboard_cursor_active := [false, false, false, false]
var target_selector_moved := [false, false, false, false]
var highlighted_target: CanvasItem
var highlight_material: ShaderMaterial
var highlighted_materials: Dictionary = {}
var class_audio: Node
var class_motion_sampled := false

func _audio_class() -> String:
	var path: String = get_script().resource_path
	if path == "res://scripts/characters/rogue/rogue_skill_qa.gd":
		return "rogue"
	if path == "res://scripts/characters/archer/archer_skill_qa.gd":
		return "archer"
	if path == "res://scripts/characters/paladin/paladin_skill_qa.gd":
		return "paladin"
	if path == "res://scripts/characters/priest/priest_skill_qa.gd":
		return "priest"
	if path == "res://scripts/characters/fire_mage/fire_mage_skill_qa.gd":
		return "fire-mage"
	if path == "res://scripts/characters/frost_mage/frost_mage_skill_qa.gd":
		return "frost-mage"
	if path == "res://scripts/characters/arcane_mage/arcane_mage_skill_qa.gd":
		return "arcane-mage"
	return ""

func _class_cue(cue: String, world_position: Variant = null) -> void:
	if is_instance_valid(class_audio):
		class_audio.play_cue(cue, world_position)

func _class_frame_changed() -> void:
	if is_instance_valid(class_audio) and mode == "alive" and not previewing and body.is_on_floor() and absf(body.velocity.x) > 5.0 and current.animation == &"move" and current.frame in [1, 5]:
		_class_cue("footstep")

func _class_motion_audio(grounded_before: bool, transition_before: String) -> void:
	if not is_instance_valid(class_audio) or mode != "alive" or previewing:
		return
	if grounded_before and body.velocity.y < -100.0:
		_class_cue("jump")
	elif class_motion_sampled and not grounded_before and body.is_on_floor():
		_class_cue("land")
	class_motion_sampled = true
	if transition_before != "dash" and transition == "dash":
		_class_cue("dash")

func _register_inputs() -> void:
	super._register_inputs()
	for entry in [["qa_left", KEY_A], ["qa_right", KEY_D], ["qa_jump", KEY_W], ["qa_crouch", KEY_S], ["qa_previous", KEY_BRACKETLEFT], ["qa_next", KEY_BRACKETRIGHT], ["qa_down", KEY_T if _audio_class() != "" else KEY_F9], ["qa_revive", KEY_Y if _audio_class() != "" else KEY_F10], ["qa_ghost", KEY_U if _audio_class() != "" else KEY_F11], ["qa_skill_weapon", KEY_Z], ["qa_skill_1", KEY_X], ["qa_skill_2", KEY_C], ["qa_skill_3", KEY_V], ["qa_cancel_skill", KEY_Q], ["qa_ally_revive", KEY_E], ["qa_aim_left", KEY_LEFT], ["qa_aim_right", KEY_RIGHT], ["qa_aim_up", KEY_UP], ["qa_aim_down", KEY_DOWN]]:
		var action: String = entry[0]
		var existed := InputMap.has_action(action)
		original_bindings[action] = {"existed": existed, "events": InputMap.action_get_events(action).duplicate() if existed else []}
		if not existed:
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.physical_keycode = entry[1]
		InputMap.action_add_event(action, event)

func _exit_tree() -> void:
	_update_target_highlight(null)
	for action in original_bindings:
		_control_release(action)
		if original_bindings[action].existed:
			InputMap.action_erase_events(action)
			for event in original_bindings[action].events:
				InputMap.action_add_event(action, event)
		else:
			InputMap.erase_action(action)

func _ready() -> void:
	highlight_material = ShaderMaterial.new()
	highlight_material.shader = preload("res://scripts/ui/target_silver_highlight.gdshader")
	var data = CLASS_CATALOG.skill_manifest(&"rogue")
	skill_assets = data.assets
	skill_icons = data.icons
	super._ready()
	select_character(1)
	var class_name_audio := _audio_class()
	if class_name_audio != "":
		class_audio = preload("res://scripts/warrior_qa_audio.gd").new()
		class_audio.manifest_path = "res://docs/" + class_name_audio + "-phase3-sound-manifest.json"
		class_audio.name = "ClassAudio"
		add_child(class_audio)
		var character_index := {"rogue": 1, "archer": 2, "paladin": 3, "priest": 4, "fire-mage": 5, "frost-mage": 6, "arcane-mage": 7}[class_name_audio] as int
		sprites[character_index].frame_changed.connect(_class_frame_changed)
	body.position = Vector2(410, 560)
	if _body_class_index() < 0:
		for index in range(NAMES.size()):
			get_node(NAMES[index] + "Label").visible = false
			sprites[index].visible = index == 1
	if _body_class_index() in [-1, 1]:
		for action in ["swipe", "powder_throw", "mutilate_dash", "mutilate_strike"]:
			_add_skill_animation(current.sprite_frames, action)
	if stage_character_index < 0:
		$Heading.visible = false
		$ReviewNote.visible = false
		help.visible = false
		status.visible = false
		$TestEnemy.attach_qa(self)
		var second = preload("res://scripts/rogue_test_enemy.gd").new()
		second.name = "TestEnemy2"
		second.position = Vector2(940, 560)
		second.collision_layer = 4
		second.collision_mask = 0
		add_child(second)
		second.attach_qa(self)
	aim_pointer = preload("res://scripts/ui/directional_aim_pointer.gd").new()
	add_child(aim_pointer)
	aim_pointer.length = SWIPE_SPEED * SWIPE_DURATION
	aim_pointer.queue_redraw()
	powder_guide = preload("res://scripts/ui/projectile_trajectory_guide.gd").new()
	powder_guide.name = "PowderTrajectoryGuide"
	add_child(powder_guide)
	target_cursor = preload("res://scripts/ui/target_aim_cursor.gd").new()
	target_cursor.name = "TargetAimCursor"
	add_child(target_cursor)
	area_preview = preload("res://scripts/ui/area_effect_preview.gd").new()
	area_preview.name = "AreaEffectPreview"
	add_child(area_preview)
	range_preview = preload("res://scripts/ui/area_effect_preview.gd").new()
	range_preview.name = "SkillRangePreview"
	range_preview.ring_color = Color(0.76, 0.80, 0.87, 0.55)
	add_child(range_preview)

func _add_skill_animation(frames: SpriteFrames, action: String) -> void:
	preload("res://scripts/characters/shared/character_frame_loader.gd").add_skill_clip(frames, action, skill_assets[action])

func _is_drop_platform(collider: Object) -> bool:
	return super._is_drop_platform(collider) or (collider != null and collider in [get_node_or_null("PlatformOne"), get_node_or_null("PlatformTwo"), get_node_or_null("PlatformThree")])

func set_pointer_aim(value: Vector2) -> void:
	skill_aim[1] = value

func set_skill_aim(slot: int, value: Vector2, world: Vector2) -> void:
	skill_aim[slot] = value
	skill_world[slot] = world

func set_attack_aim(value: Vector2) -> void:
	attack_pointer_aim = value

func _attack_requested() -> bool:
	var attack_pressed := _control_pressed("qa_attack")
	var committed_tap := _control_just_pressed("qa_attack") and not _cancel_unreleased_basic()
	return (attack_pressed or committed_tap) and not _control_pressed("qa_crouch") and not aiming_slots.has(true) and pending_skill.is_empty()

func _get_move_speed() -> float:
	var speed := super._get_move_speed() * (0.5 if transition == "attack" else 1.0)
	var slow = get_node_or_null("MonsterQASlow")
	return speed * slow.multiplier() if slow and not has_method("_advance_fire_status") else speed

func _attack_aim() -> Vector2:
	var keyboard := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
	var value := keyboard if keyboard.length() > 0.2 else attack_pointer_aim
	return value.normalized() if value.length() > 0.2 else Vector2(facing, 0)

func _cancel_unreleased_basic() -> bool:
	return not _control_pressed("qa_attack") or _control_pressed("qa_crouch")

func _start_attack(direction: float, grounded: bool) -> void:
	var aim := _attack_aim()
	if absf(aim.x) > 0.1:
		facing = 1 if aim.x > 0 else -1
		current.flip_h = facing < 0
	basic_elapsed = 0.0
	basic_released = false
	super._start_attack(direction, grounded)

func _physics_process(delta: float) -> void:
	if current == null:
		return
	_set_animation_rate(action_speed_multiplier())
	untargetable_left = maxf(0.0, untargetable_left - delta)
	mutilate_immunity_left = maxf(0.0, mutilate_immunity_left - delta)
	var grounded_before := body.is_on_floor()
	var transition_before := transition
	_advance_skill_cooldowns(delta)
	if mode == "alive" and not previewing:
		if _dash_requested():
			cancel_skill()
			_finish_action_cooldown()
			_begin_dash()
		else:
			if _control_just_pressed("qa_cancel_skill"):
				cancel_skill()
				_finish_action_cooldown()
			_handle_skill_input(delta)
			_handle_revive(delta)
	else:
		pending_skill.clear()
		for i in range(SKILL_ACTIONS.size()):
			if _control_pressed(SKILL_ACTIONS[i]):
				suppressed_slots[i] = true
	if transition.begins_with("rogue_"):
		if stage_character_index < 0 and _control_just_pressed("qa_down"):
			cancel_skill()
			super._physics_process(delta)
		else:
			_step_skill(delta)
		if not transition.begins_with("rogue_"):
			_finish_action_cooldown()
		_class_motion_audio(grounded_before, transition_before)
		_update_camera_and_pointer(delta)
		return
	if transition == "attack" and mode == "alive":
		if body.is_on_floor() and not crouched and _control_pressed("qa_jump") and not _control_pressed("qa_crouch"):
			body.velocity.y = JUMP_SPEED
		var aim := _attack_aim()
		if absf(aim.x) > 0.1:
			facing = 1 if aim.x > 0 else -1
			attack_facing = facing
			current.flip_h = facing < 0
		if not basic_released and _cancel_unreleased_basic():
			transition = ""
			current.play("idle")
		elif not basic_released and not _dash_requested():
			basic_elapsed += delta * animation_rate
			if basic_elapsed >= 0.3 / BASIC_ATTACK_RATE:
				basic_released = true
				_release_daggers(aim)
	super._physics_process(delta)
	_class_motion_audio(grounded_before, transition_before)
	_update_camera_and_pointer(delta)

func _update_camera_and_pointer(delta: float) -> void:
	if not _uses_local_aim():
		return
	var camera_target := Vector2(clampf(body.global_position.x, _camera_min_x(), _camera_max_x()), _camera_base_y())
	var target_slot := -1
	# A LAN replica displays the aim state received from the authoritative actor.
	if lan_replica or body.is_on_floor():
		for slot in [2, 3]:
			if aiming_slots[slot] and not suppressed_slots[slot] and (target_slot < 0 or press_order[slot] > press_order[target_slot]):
				target_slot = slot
	if target_slot >= 0:
		_style_skill_guides(target_slot, [range_preview, target_cursor])
		range_preview.show_area(body.global_position + Vector2(0, -40), target_range_for_skill(target_slot))
		var pointer_position := _input_point(target_slot)
		if lan_replica and target_selector_moved[target_slot]:
			_select_target(target_slot, pointer_position)
		target_cursor.show_at(pointer_position, target_selector_moved[target_slot] and not is_instance_valid(hovered_targets[target_slot]))
		var lead := pointer_position - body.global_position - Vector2(0, -40)
		camera_target.x = clampf(camera_target.x + lead.x * 0.7, _camera_min_x(), _camera_max_x())
		camera_target.y = clampf(camera_target.y + lead.y * 0.7, (848.0 if stage_character_index >= 0 else 0.0), (1448.0 if stage_character_index >= 0 else 600.0))
		_update_target_highlight(hovered_targets[target_slot] if target_selector_moved[target_slot] else null, target_slot)
	else:
		target_cursor.visible = false
		_update_target_highlight(null)
		range_preview.visible = false
	$Camera2D.global_position = $Camera2D.global_position.lerp(camera_target + (get_meta("stage_camera_pan", Vector2.ZERO) if stage_character_index >= 0 else Vector2.ZERO), 1.0 - exp(-6.0 * delta))
	aim_pointer.visible = aiming_slots[0] and not suppressed_slots[0]
	if aim_pointer.visible:
		_style_skill_guides(0, [aim_pointer])
		var direction := _input_direction(0)
		if direction == Vector2.ZERO:
			direction = Vector2(facing, 0)
		aim_pointer.global_position = body.global_position + Vector2(0, -54)
		aim_pointer.rotation = 0.0 if direction.x >= 0.0 else PI
	var powder_aim := _input_direction(1)
	_style_skill_guides(1, [powder_guide, area_preview])
	powder_guide.visible = aiming_slots[1] and not suppressed_slots[1] and powder_aim.length() > 0.2
	if powder_guide.visible:
		var powder_facing := (1 if powder_aim.x > 0.0 else -1) if absf(powder_aim.x) > 0.1 else facing
		var origin := body.global_position + Vector2(powder_facing * 24, -62)
		powder_guide.update_trajectory(get_world_2d().direct_space_state, origin, powder_aim * POWDER_THROW_SPEED, ROGUE_PROJECTILE.FLIGHT_GRAVITY, ROGUE_PROJECTILE.FLIGHT_LIFETIME, 1.0 / Engine.physics_ticks_per_second)
	if aiming_slots[1] and not suppressed_slots[1]:
		area_preview.show_area(powder_guide.impact_position if powder_guide.visible else body.global_position + Vector2(0, -40), POWDER_STUN_RADIUS)
	else:
		area_preview.visible = false
	queue_redraw()

func _update_target_highlight(target: CanvasItem, slot := -1) -> void:
	if is_instance_valid(target):
		highlight_material.set_shader_parameter("cancel_hovered", _skill_cancel_hovered(slot))
	if highlighted_target == target and is_instance_valid(target):
		return
	for item in highlighted_materials:
		if is_instance_valid(item):
			item.material = highlighted_materials[item]
	highlighted_materials.clear()
	highlighted_target = target
	if is_instance_valid(target):
		_highlight_canvas_tree(target)

func _highlight_canvas_tree(node: Node) -> void:
	if node is CanvasItem:
		highlighted_materials[node] = node.material
		node.material = highlight_material
	for child in node.get_children():
		_highlight_canvas_tree(child)

func _release_daggers(aim: Vector2) -> void:
	_class_cue("dagger_release")
	for spread in [-0.08, 0.08]:
		var projectile = ROGUE_PROJECTILE.new()
		add_child(projectile)
		projectile.impacted.connect(func(at: Vector2): _class_cue("dagger_impact", at))
		var origin := body.global_position + Vector2(facing * 28, -60 + spread * facing * 90.0)
		projectile.launch(self, origin, aim.rotated(spread) * 550.0, "dagger")
		dagger_launches += 1
	_play_effect_at("dagger_release", body.global_position + Vector2(facing * 28, -60))

func _make_effect(action: String) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	_tag_lan_effect(sprite)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add_skill_animation(frames, action)
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * 2.0
	preload("res://scripts/projectile_perception.gd").register_action(sprite, self, action)
	if _uses_actor_skill_lights() and not (_audio_class() == "priest" and action.begins_with("barrier_")):
		preload("res://scripts/terrain_skill_light.gd").attach(sprite, action, _audio_class(), self)
	return sprite

func _play_effect_at(action: String, at: Vector2) -> AnimatedSprite2D:
	var fx := _make_effect(action)
	add_child(fx)
	fx.global_position = at
	fx.flip_h = facing < 0
	fx.animation_finished.connect(fx.queue_free)
	fx.play(action)
	return fx

func dagger_hit(target: Node, at: Vector2, travel_x: float = 0.0) -> void:
	if target.is_in_group("rogue_test_enemies") and _combat_hit(target, BASE_STATS.ROGUE_DAGGER_DAMAGE):
		preload("res://scripts/class_hit_knockback.gd").push(target, signf(travel_x) if travel_x != 0.0 else float(facing), 2)
		_play_effect_at("dagger_impact", at)
		_try_poison(target)

func _input(event: InputEvent) -> void:
	if stage_character_index >= 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_8:
			return
		if event.physical_keycode == (KEY_R if _audio_class() != "" else KEY_F8):
			dash_cooldown_timer.stop()
			if has_node("TestEnemy"): $TestEnemy.reset_fixture()
			if has_node("TestEnemy2"): $TestEnemy2.reset_fixture()
			if has_node("TestAlly"): $TestAlly.reset_fixture()
			test_health = max_health
			mutilate_immunity_left = 0.0
			untargetable_left = 0.0
			return
		if event.physical_keycode == (KEY_H if _audio_class() != "" else KEY_F7):
			take_test_damage(20.0)
			return
		if event.physical_keycode == (KEY_I if _audio_class() != "" else KEY_F6):
			var dummy = get_node_or_null("TestEnemy")
			var second_dummy = get_node_or_null("TestEnemy2")
			if dummy:
				dummy.patrol = not dummy.patrol
				if second_dummy: second_dummy.patrol = dummy.patrol
				skill_note = "Dummy movement " + ("on" if dummy.patrol else "off")
			return
	super._input(event)

func request_down() -> bool:
	if current != null and not previewing and mode == "alive" and body.is_on_floor():
		cancel_skill()
	var accepted := super.request_down()
	if accepted:
		_class_cue("down")
	return accepted

func request_revive() -> bool:
	var accepted := super.request_revive()
	if accepted:
		_class_cue("revive")
	return accepted

func can_cancel_skill() -> bool:
	return active_slot >= 0 or aiming_slots.has(true) or not pending_skill.is_empty()

func cancel_skill() -> void:
	pending_skill.clear()
	for i in range(SKILL_ACTIONS.size()):
		if _control_pressed(SKILL_ACTIONS[i]):
			suppressed_slots[i] = true
		aiming_slots[i] = false
		hovered_targets[i] = null
		target_selector_moved[i] = false
	if revive_holding:
		revive_holding = false
		revive_progress = 0.0
		if transition == "rogue_revive":
			transition = ""
	if active_slot >= 0:
		if transition == "rogue_mutilate_dash":
			body.velocity.y = 0.0
		if transition == "rogue_mutilate_strike" and skill_event_delivered:
			mutilate_immunity_left = 0.2
		if transition == "rogue_powder":
			skill_progress_finished.emit(minf(skill_time / skill_duration, 0.99), false)
		active_slot = -1
		transition = ""
		_finish_action_cooldown()
		body.velocity.x = 0.0
		current.play("idle")

func cancel_skill_gesture(slot: int) -> void:
	if active_slot >= 0 and active_slot != slot:
		if not pending_skill.is_empty() and pending_skill.slot == slot:
			pending_skill.clear()
		aiming_slots[slot] = false
		suppressed_slots[slot] = true
	else:
		cancel_skill()

func can_revive_ally() -> bool:
	if is_instance_valid(lan_match):
		return lan_match.can_revive(self)
	var ally = get_node_or_null("TestAlly")
	return mode == "alive" and ally != null and ally.downed and body.global_position.distance_to(ally.global_position) <= 150.0

func get_qa_status() -> String:
	return "ROGUE QA | WASD move • J attack • Shift dash • Z/X/C/V skills • Q cancel • E ally revive\nH damage • R reset • T down • Y revive • U ghost • I dummy movement%s\n%s | HP %.0f" % [_qa_clip_hint(), skill_note, test_health]

func _skill_ready(slot: int) -> bool:
	return mode == "alive" and not previewing and not crouched and not _control_pressed("qa_crouch") and skill_cooldowns[slot] <= 0.0

func _eligible(slot: int) -> bool:
	return body.is_on_floor() and _skill_ready(slot)

func target_range_for_skill(slot: int) -> float:
	return target_ranges[slot] if slot in [2, 3] else TARGET_RANGE

func _target_at(point: Vector2, slot: int = 2) -> Node2D:
	var best: Node2D
	var best_distance := 85.0
	for target in get_tree().get_nodes_in_group("rogue_test_enemies"):
		if not target.alive or body.global_position.distance_to(target.global_position) > target_range_for_skill(slot):
			continue
		var distance := _combat_target_distance(target, point)
		if distance < best_distance:
			best = target
			best_distance = distance
	return best

func _select_target(slot: int, point: Vector2) -> Node2D:
	var candidate := _target_at(point, slot) if point != Vector2.ZERO else null
	var previous: Node2D = hovered_targets[slot] if is_instance_valid(hovered_targets[slot]) else null
	if previous != null and previous.alive and body.global_position.distance_to(previous.global_position) <= target_range_for_skill(slot):
		var old_distance := _combat_target_distance(previous, point)
		if old_distance < 85.0 and (candidate == null or _combat_target_distance(candidate, point) + 12.0 >= old_distance):
			candidate = previous
	hovered_targets[slot] = candidate
	return candidate

func _shadowstep_clear(point: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision.shape
	query.transform = collision.global_transform.translated(point - body.global_position + Vector2.UP * body.safe_margin)
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _shadowstep_destination(target_point: Vector2, target_facing: float) -> Vector2:
	var behind := target_point + Vector2(-signf(target_facing) * SHADOWSTEP_OFFSET, 0.0)
	if _shadowstep_clear(behind):
		return behind
	# Search only the rise a slope can gain over the rear offset and the body's half width.
	var collider_width := (collision.shape as RectangleShape2D).size.x * collision.global_scale.abs().x
	var lift := (SHADOWSTEP_OFFSET + collider_width * 0.5) * tan(body.floor_max_angle) + 4.0
	var above := behind + Vector2.UP * lift
	var landing := KinematicCollision2D.new()
	if _shadowstep_clear(above) and body.test_move(body.global_transform.translated(above - body.global_position), Vector2.DOWN * lift, landing):
		var normal := landing.get_normal()
		if absf(normal.x) > 0.01 and normal.dot(body.up_direction) >= cos(body.floor_max_angle) - 0.001:
			var surface := above + landing.get_travel()
			if _shadowstep_clear(surface):
				return surface
	return target_point if _shadowstep_clear(target_point) else Vector2.INF

func _mutilate_can_strike(target: Node2D) -> bool:
	if not is_instance_valid(target) or not target.alive or target.global_position.distance_to(body.global_position) > MUTILATE_HIT_RADIUS:
		return false
	var offset := Vector2(0, -40)
	var from: Vector2 = body.global_position + offset
	var to := target.global_position + offset
	if from.is_equal_approx(to):
		return true
	var ray := PhysicsRayQueryParameters2D.create(from, to, body.collision_mask, [body.get_rid()])
	ray.hit_from_inside = true
	var space := get_world_2d().direct_space_state
	var hit := space.intersect_ray(ray)
	while not hit.is_empty() and _is_drop_platform(hit.collider):
		ray.exclude = ray.exclude + [hit.rid]
		hit = space.intersect_ray(ray)
	return hit.is_empty()

func _start_mutilate_strike() -> void:
	transition = "rogue_mutilate_strike"
	skill_time = 0.0
	skill_duration = 0.8 / MUTILATE_ANIMATION_RATE
	body.velocity = Vector2.ZERO
	_face_aim_direction(skill_target.global_position - body.global_position)
	current.play("mutilate_strike", MUTILATE_ANIMATION_RATE)

func _commit_skill(slot: int, direction: Vector2, point: Vector2, locked_target: Node2D = null) -> bool:
	if not _eligible(slot) or transition != "" or active_slot >= 0:
		return false
	var target: Node2D
	var destination := Vector2.INF
	var target_facing := 0.0
	if slot in [2, 3]:
		target = locked_target if is_instance_valid(locked_target) else _target_at(point, slot)
		if locked_target != null and not is_instance_valid(locked_target):
			skill_note = "Target no longer available"
			return false
		if not is_instance_valid(target) or not target.alive or body.global_position.distance_to(target.global_position) > target_range_for_skill(slot):
			skill_note = "No valid target"
			return false
		if slot == 2:
			target_facing = float(target.facing_direction) if "facing_direction" in target else (float(target.facing) if "facing" in target else 0.0)
			if is_zero_approx(target_facing):
				skill_note = "Target facing unavailable"
				return false
			destination = _shadowstep_destination(target.global_position, target_facing)
			if not destination.is_finite():
				skill_note = "Target position blocked"
				return false
		skill_target = target
	_queue_action_cooldown(slot, ROGUE_COOLDOWNS[slot])
	active_slot = slot
	skill_time = 0.0
	skill_event_delivered = false
	match slot:
		0:
			_class_cue("swipe")
			swipe_direction = (1 if direction.x > 0.0 else -1) if absf(direction.x) > 0.2 else facing
			facing = swipe_direction
			current.flip_h = facing < 0
			swipe_hits.clear()
			swipe_elapsed = 0.0
			skill_duration = SWIPE_DURATION
			transition = "rogue_swipe"
			current.play("swipe", 3.2)
			var effect := _make_effect("swipe_fx")
			effect.scale *= 1.5
			body.add_child(effect)
			effect.position = Vector2(0, -52)
			effect.flip_h = current.flip_h
			effect.speed_scale = 3.2
			effect.animation_finished.connect(effect.queue_free)
			effect.play("swipe_fx")
			skill_note = "Swipe: dodging incoming attacks"
		1:
			powder_direction = direction.normalized() if direction.length() >= 0.2 else Vector2.ZERO
			if absf(powder_direction.x) > 0.1:
				facing = 1 if powder_direction.x > 0.0 else -1
				current.flip_h = facing < 0
			skill_duration = 0.8
			transition = "rogue_powder"
			current.play("powder_throw")
			skill_progress_started.emit(skill_icons["Shock Powder"].path, SKILL_ACTIONS[1])
			skill_note = "Shock Powder throw" if powder_direction != Vector2.ZERO else "Shock Powder pickup"
		2:
			_class_cue("shadowstep")
			_play_effect_at("shadow_departure", body.global_position + Vector2(0, -50))
			body.global_position = destination
			pose_discontinuity += 1
			body.reset_physics_interpolation()
			untargetable_left = 0.3
			_finish_action_cooldown()
			body.velocity = Vector2.ZERO
			facing = 1 if target_facing > 0.0 else -1
			current.flip_h = facing < 0
			_play_effect_at("shadow_arrival", body.global_position + Vector2(0, -50))
			if target.has_method("apply_root"):
				target.apply_root(2.0)
			else:
				skill_note = "Shadowstep: target cannot yet receive root"
				active_slot = -1
				return true
			active_slot = -1
			skill_note = "Shadowstep: target rooted"
		3:
			_class_cue("mutilate")
			skill_duration = 1.0
			transition = "rogue_mutilate_dash"
			_face_aim_direction(target.global_position - body.global_position)
			current.play("mutilate_dash")
			streak_left = 0.0
			skill_note = "Mutilate approach"
	return true

func _step_skill(delta: float) -> void:
	var action_delta := delta * animation_rate
	skill_time += action_delta
	if not body.is_on_floor():
		body.velocity.y += GRAVITY * delta
	if transition == "rogue_swipe":
		# Battle Banner speeds up the motion, while the dodge uses elapsed physics time.
		swipe_elapsed += delta
		var old_pos := body.global_position
		body.velocity.x = swipe_direction * SWIPE_SPEED * minf(action_delta, maxf(0.0, skill_duration - (skill_time - action_delta))) / delta
		body.move_and_slide()
		for target in get_tree().get_nodes_in_group("rogue_test_enemies"):
			if target.alive and not swipe_hits.has(target.get_instance_id()) and preload("res://scripts/combat_hurtbox.gd").distance_to_segment(target, old_pos, body.global_position, target.global_position) < 70.0:
				swipe_hits[target.get_instance_id()] = true
				if _combat_hit(target, 14.0):
					_class_cue("swipe_hit", target.global_position)
					_try_poison(target)
		if skill_time >= skill_duration or body.is_on_wall():
			_end_skill()
	elif transition == "rogue_powder":
		body.velocity.x = 0.0
		body.move_and_slide()
		skill_progress_changed.emit(minf(skill_time / skill_duration, 0.99))
		if skill_time >= 0.5 and not skill_event_delivered:
			skill_event_delivered = true
			if powder_direction == Vector2.ZERO:
				powder_impact(body.global_position + Vector2(0, -40))
			else:
				var projectile = ROGUE_PROJECTILE.new()
				add_child(projectile)
				var origin := body.global_position + Vector2(facing * 24, -62)
				projectile.launch(self, origin, powder_direction * POWDER_THROW_SPEED, "sack")
		if skill_time >= skill_duration:
			skill_progress_finished.emit(1.0, true)
			_end_skill()
	elif transition == "rogue_mutilate_dash":
		if not is_instance_valid(skill_target) or not skill_target.alive or skill_time > skill_duration:
			body.velocity.y = 0.0
			_end_skill()
			return
		# Allow for gravity during the airborne strike windup before committing to it.
		var strike_position: Vector2 = body.global_position
		if not body.is_on_floor():
			var windup := MUTILATE_HIT_TIME / animation_rate
			strike_position.y += GRAVITY * (windup + delta) * (windup + delta) * 0.5
		if strike_position.distance_to(skill_target.global_position) <= MUTILATE_HIT_RADIUS and _mutilate_can_strike(skill_target):
			_start_mutilate_strike()
			return
		var approach: Vector2 = skill_target.global_position - body.global_position
		_face_aim_direction(approach)
		streak_left -= delta
		if streak_left <= 0.0:
			streak_left = 0.15
			_play_effect_at("mutilate_streaks", body.global_position + Vector2(0, -52))
		body.velocity = approach.limit_length(MUTILATE_DASH_SPEED * delta) / delta
		body.move_and_slide()
		if body.is_on_wall() or body.is_on_ceiling():
			body.velocity.y = 0.0
			_end_skill()
	elif transition == "rogue_mutilate_strike":
		body.velocity.x = 0.0
		body.move_and_slide()
		if skill_time >= MUTILATE_HIT_TIME and not skill_event_delivered:
			skill_event_delivered = true
			var target := skill_target
			if _mutilate_can_strike(target) and _combat_hit(target, 18.0):
				_class_cue("mutilate_hit", target.global_position)
				if target.alive:
					_try_poison(target)
				var cross := _play_effect_at("mutilate_x", target.global_position + Vector2(0, -40))
				cross.scale *= 1.3
				test_health = minf(max_health, test_health + (4.0 if target.alive else 8.0))
				_play_effect_at("heal", body.global_position + Vector2(0, -60))
		if skill_time >= skill_duration:
			mutilate_immunity_left = 0.2
			_end_skill()

func _end_skill() -> void:
	_finish_action_cooldown()
	active_slot = -1
	transition = ""
	body.velocity.x = 0.0
	current.play("idle")

func powder_impact(at: Vector2, surface_normal := Vector2.ZERO) -> void:
	_class_cue("powder_explosion", at)
	var burst := _play_effect_at("powder_burst", at)
	burst.set_meta("terrain_light_offset", surface_normal * 8.0)
	burst.scale = Vector2.ONE * (POWDER_STUN_RADIUS * 2.0 / POWDER_PEAK_WIDTH)
	for target in get_tree().get_nodes_in_group("rogue_test_enemies"):
		if target.alive and target.has_method("apply_stun") and _combat_target_distance(target, at) <= POWDER_STUN_RADIUS:
			target.apply_stun(2.0)

func _try_poison(target: Node) -> void:
	var key := target.get_instance_id()
	var now := Time.get_ticks_msec()
	if now - int(poison_gate.get(key, -10000)) >= 500:
		poison_gate[key] = now
		if target.has_method("apply_poison") and randf() < qa_poison_chance:
			target.apply_poison(3.0)

func is_dodging() -> bool:
	if transition == "rogue_swipe":
		return mode == "alive" and swipe_elapsed < BASE_STATS.SWIPE_DODGE_SECONDS
	return super.is_dodging()

func _personal_damage_multiplier(_source_direction: int) -> float:
	if mutilate_immunity_left > 0.0:
		skill_note = "Rogue avoided incoming damage"
		return 0.0
	skill_note = "Hit received"
	return 1.0

func _input_point(slot: int) -> Vector2:
	if skill_aim[slot].length() > 12.0:
		return skill_world[slot]
	if keyboard_cursor_active[slot]:
		return keyboard_cursor[slot]
	return body.global_position + Vector2(0, -40) if slot in [2, 3] and aiming_slots[slot] else Vector2.ZERO

func _face_aim_direction(direction: Vector2) -> void:
	if absf(direction.x) > 0.1:
		facing = 1 if direction.x > 0.0 else -1
		current.flip_h = facing < 0

func _input_direction(slot: int) -> Vector2:
	if skill_aim[slot].length() > 12.0:
		return skill_aim[slot].normalized()
	var keyboard := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
	if slot == 1 and keyboard_cursor_active[slot]:
		return (keyboard_cursor[slot] - body.global_position - Vector2(0, -40)).normalized()
	return keyboard.normalized() if keyboard.length() > 0.2 else Vector2.ZERO

func _candidate_valid(slot: int, point: Vector2) -> bool:
	if not _eligible(slot):
		return false
	if slot in [2, 3]:
		return point != Vector2.ZERO and is_instance_valid(_target_at(point, slot))
	return true

func _remaining_current() -> float:
	if transition in ["rogue_swipe", "rogue_powder", "rogue_mutilate_strike"]:
		return maxf(0.0, skill_duration - skill_time)
	if transition == "attack" and current.is_playing():
		var fps := current.sprite_frames.get_animation_speed(current.animation) * absf(current.speed_scale)
		if fps > 0.0:
			return (current.sprite_frames.get_frame_count(current.animation) - current.frame - current.frame_progress) / fps
	return INF

func _handle_skill_input(delta: float) -> void:
	var window_open := _remaining_current() <= 0.2
	var grounded := body.is_on_floor()
	for slot in range(SKILL_ACTIONS.size()):
		var targeted := slot in [2, 3]
		var action: String = SKILL_ACTIONS[slot]
		var held := _control_pressed(action)
		var pressed := _control_just_pressed(action)
		var released := _control_just_released(action)
		if targeted and not grounded:
			_clear_skill_aim(slot)
			suppressed_slots[slot] = held
			if not pending_skill.is_empty() and pending_skill.slot == slot:
				pending_skill.clear()
			continue
		if pressed:
			press_serial += 1
			press_order[slot] = press_serial
			aiming_slots[slot] = true
			last_aim_direction[slot] = Vector2.ZERO
			last_aim_point[slot] = Vector2.ZERO
			keyboard_cursor_active[slot] = false
			target_selector_moved[slot] = false
		if not held and not released:
			suppressed_slots[slot] = false
		var keyboard_axis := Vector2(_control_axis("qa_aim_left", "qa_aim_right"), _control_axis("qa_aim_up", "qa_aim_down"))
		if slot > 0 and held and skill_aim[slot].length() <= 12.0 and keyboard_axis.length() > 0.2:
			var origin := body.global_position + Vector2(0, -40)
			if not keyboard_cursor_active[slot]:
				keyboard_cursor[slot] = origin + keyboard_axis.normalized() * 450.0 * delta
				keyboard_cursor_active[slot] = true
			else:
				keyboard_cursor[slot] = origin + (keyboard_cursor[slot] + keyboard_axis.normalized() * 450.0 * delta - origin).limit_length(target_range_for_skill(slot))
		if targeted and (skill_aim[slot].length() > 12.0 or keyboard_cursor_active[slot]):
			target_selector_moved[slot] = true
		var direction := _input_direction(slot)
		var point := _input_point(slot)
		var keyboard_released := _control_just_released("qa_aim_left") or _control_just_released("qa_aim_right") or _control_just_released("qa_aim_up") or _control_just_released("qa_aim_down")
		if released and direction == Vector2.ZERO and keyboard_released:
			direction = last_aim_direction[slot]
			point = last_aim_point[slot]
		elif held:
			last_aim_direction[slot] = direction
			last_aim_point[slot] = point
		var selected_target := _select_target(slot, point) if targeted and target_selector_moved[slot] and (held or released) else null
		if not pending_skill.is_empty() and pending_skill.slot == slot and not pending_skill.released:
			pending_skill.direction = direction
			pending_skill.point = point
			pending_skill.target = selected_target
			if released:
				pending_skill.released = true
		var has_target_aim: bool = not targeted or (aiming_slots[slot] and target_selector_moved[slot])
		if window_open and not suppressed_slots[slot] and (held or pressed) and has_target_aim and _candidate_valid(slot, point):
			if press_order[slot] > int(pending_skill.get("order", -1)):
				pending_skill = {"slot": slot, "order": press_order[slot], "direction": direction, "point": point, "target": selected_target, "released": false}
		if released:
			if not suppressed_slots[slot] and pending_skill.is_empty() and transition == "" and has_target_aim:
				_commit_skill(slot, direction, point, selected_target)
			_clear_skill_aim(slot)
			if targeted and not held:
				suppressed_slots[slot] = false
	if transition == "" and active_slot < 0 and not pending_skill.is_empty() and pending_skill.released:
		var request := pending_skill.duplicate()
		pending_skill.clear()
		if request.slot in [2, 3] and not is_instance_valid(request.target):
			skill_note = "Queued target no longer available"
		else:
			_commit_skill(request.slot, request.direction, request.point, request.target)

func _clear_skill_aim(slot: int) -> void:
	aiming_slots[slot] = false
	skill_aim[slot] = Vector2.ZERO
	skill_world[slot] = Vector2.ZERO
	hovered_targets[slot] = null
	keyboard_cursor_active[slot] = false
	target_selector_moved[slot] = false

func _animation_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == current and transition == "attack" and not pending_skill.is_empty():
		transition = ""
		current.play("idle")
		return
	super._animation_finished(sprite)

func _handle_revive(delta: float) -> void:
	if is_instance_valid(lan_match):
		return
	if _control_just_pressed("qa_ally_revive") and can_revive_ally() and transition == "":
		revive_holding = true
		revive_progress = 0.0
		transition = "rogue_revive"
	if revive_holding:
		if not _control_pressed("qa_ally_revive") or not can_revive_ally() or _control_pressed("qa_attack") or _control_pressed("qa_jump") or absf(_control_axis("qa_left", "qa_right")) > 0.1:
			revive_holding = false
			revive_progress = 0.0
			transition = ""
		else:
			revive_progress = minf(1.0, revive_progress + delta / 2.0)
			if revive_progress >= 1.0:
				$TestAlly.revive_fixture()
				revive_holding = false
				revive_progress = 0.0
				transition = ""


func _camera_min_x() -> float:
	if stage_character_index >= 0: return 640.0
	return qa_camera_x_limits.x

func _camera_max_x() -> float:
	if stage_character_index >= 0: return 7552.0
	return qa_camera_x_limits.y
