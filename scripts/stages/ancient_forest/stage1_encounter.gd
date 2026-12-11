extends Node2D

signal finished(cleared: bool, error: String)
signal monster_spawned(manager: Node2D, species: int)
signal cinematic_changed(shot: String)
signal wave_cue(wave_index: int, cue: int)

const MONSTER_CATALOG = preload("res://scripts/forest_monster_catalog.gd")
const Monsters = preload("res://scripts/game_terrain_monsters.gd")
const Routes = preload("res://scripts/stages/ancient_forest/stage1_monster_routes.gd")
const CINEMATIC = preload("res://scripts/stages/ancient_forest/stage1_cinematic.gd")
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const SUMMIT := Vector2i(41, 8)
const TARGETING := preload("res://scripts/monster_targeting.gd")
const ACTIVE_WAVE_SECONDS := 30.0
const PURSUIT_REFRESH_SECONDS := 10.0
const REGULAR_WAVE_SECONDS := 240.0
const BOSS_WAVE_SECONDS := 960.0
const WAVE_CLEAR_HEAL_FRACTION := 0.10
const WAVE_EXPIRED := "Time expired."
enum State { OPENING, ACTIVE, BREAK, FINISHED }
enum WaveCue { STARTED, CLEARED, PURSUIT }
var state := State.OPENING
var stage: Node2D
var player: Node2D
var lan_match: Node
var scenario: Dictionary
var waves: Array
var panel: CanvasLayer
var cinematic: CanvasLayer
var boss: Node2D
var routes: RefCounted
var boss_routes: RefCounted
var navigation_map: RefCounted
var preparing_navigation := true
var defer_start := false
var generated_species: Dictionary = {}
var boss_navigation_ready := false
var boss_defeated := false
var death_shot_done := false
var wave := 0
var time_left := 10.0
var wave_time_left := 0.0
var active_wave_time_left := ACTIVE_WAVE_SECONDS
var pursuit_active := false
var pursuit_refresh_left := 0.0
var pursuit_samples: Dictionary = {}
# Monster controllers share this array. Update it in place as the wave advances.
var pursuit_points: Array[Vector2] = []
var spawn_wait := 0.0
var previous_point := -1
var pending: Array = []
var undefeated: Dictionary = {}
var managers: Array[Node2D] = []
var held_modes: Dictionary = {}
var paused_for_death := false
var authored_points: Array[int] = []
var supported_points: Array[int] = []
var species_points: Dictionary = {}

func _ready() -> void:
	process_physics_priority = -50
	scenario = stage.get_scenario()
	waves = scenario.waves.duplicate(true)
	panel = player.get_node("EncounterQA")
	panel.visible = true
	routes = Routes.build(stage, 140.0)
	boss_routes = Routes.build(stage, 260.0)
	var route_start := _surface(Vector2i(7, 10))
	for i in range(Routes.CELLS.size()):
		var cell: Vector2i = Routes.CELLS[i]
		var at := _surface(cell)
		if stage.GRID[cell.y][cell.x] not in ["=", "#"]: continue
		authored_points.append(i)
		if not routes.find_route(at, route_start).is_empty() and not routes.find_route(route_start, at).is_empty():
			supported_points.append(i)
	navigation_map = preload("res://scripts/monster_navigation_map.gd").new()
	var debug := preload("res://scripts/monster_navigation_debug.gd").new()
	debug.navigation = navigation_map
	add_child(debug)
	navigation_map.set_terrain(stage.get_node("Terrain"))
	cinematic = CINEMATIC.new()
	cinematic.stage = stage
	cinematic.player = player
	cinematic.defer_ambience = defer_start
	cinematic.lan_match = lan_match
	add_child(cinematic)
	var hints := preload("res://scripts/stages/ancient_forest/stage1_enemy_hints.gd").new()
	hints.name = "EnemyHints"
	hints.encounter = self
	add_child(hints)
	boss = _manager(boss_routes, true)
	boss.spawn(MONSTER_CATALOG.LESHEN_INDEX, player, true, _surface(SUMMIT), true, scenario)
	boss.suspend_combat(true)
	var actor = boss.monster_owner
	actor.remove_from_group("rogue_test_enemies")
	actor.defer_death_presentation = true
	actor.self_modulate = Color(0.4, 0.4, 0.4)
	actor.modulate.a = 0.0
	stage.set_meta("perception_extra_target", weakref(actor))
	actor.entrance_finished.connect(_on_entrance_finished, CONNECT_ONE_SHOT)
	actor.defeated.connect(_on_boss_defeated, CONNECT_ONE_SHOT)
	actor.death_finished.connect(_on_death_finished, CONNECT_ONE_SHOT)
	monster_spawned.emit(boss, 10)
	_prepare_generated_routes()
	_update_panel()

func _prepare_generated_routes() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if state == State.FINISHED: return
	navigation_map.mark_ready()
	var entry := _surface(Vector2i(7, 10))
	var summit := _surface(SUMMIT)
	var profiles := {10: boss.leshen_ai.navigator.profile}
	for species in SCENARIOS.species_in(waves):
		var probe := _manager(routes, true)
		if probe.has_regular_art(species):
			probe.spawn(species, player, false, entry - Vector2(0, 2))
			profiles[species] = probe.monster_owner.navigator.profile
		probe.free()
	var pending_profiles := profiles.keys()
	while not pending_profiles.is_empty():
		for species in pending_profiles.duplicate():
			if navigation_map.prepare_profile(profiles[species]):
				pending_profiles.erase(species)
		if pending_profiles.is_empty(): break
		await get_tree().physics_frame
		if state == State.FINISHED: return
	var boss_profile: Dictionary = profiles[10]
	boss_navigation_ready = _has_navigation_route(boss_profile, summit, entry) and _has_navigation_route(boss_profile, entry, summit)
	if not boss_navigation_ready:
		boss.leshen_ai.navigator.queue_free()
		boss.leshen_ai.navigator = null
		push_warning("Stage 1 summit has no generated Leshen route. Keeping the encounter fallback.")
	for species in profiles:
		if species == MONSTER_CATALOG.LESHEN_INDEX: continue
		var eligible := _generated_spawn_points(profiles[species], entry)
		if eligible.size() >= 2:
			generated_species[species] = true
			species_points[species] = eligible
		else:
			push_warning("Stage 1 species %d has fewer than two reachable generated spawn anchors." % species)
	preparing_navigation = false

func begin_play() -> void:
	defer_start = false
	cinematic.start_ambience()

func _has_navigation_route(profile: Dictionary, from: Vector2, destination: Vector2) -> bool:
	return navigation_map.query_static(profile, from, destination).status in ["ready", "arrived"]

func _generated_spawn_points(profile: Dictionary, entry: Vector2) -> Array[int]:
	var shape := RectangleShape2D.new()
	shape.size = profile.body_size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var space := get_world_2d().direct_space_state
	var points: Array[int] = []
	for i in authored_points:
		var at := _surface(Routes.CELLS[i])
		query.transform = Transform2D(0, _spawn_position(i) + Vector2(profile.body_offset))
		if not space.intersect_shape(query, 1).is_empty():
			continue
		var support: Dictionary = navigation_map.resolve_support(profile, at)
		if support.is_empty() or absf(support.position.y - at.y) > 8.0:
			continue
		if _has_navigation_route(profile, at, entry) and _has_navigation_route(profile, entry, at):
			points.append(i)
	return points

func remaining() -> int:
	return pending.size() + undefeated.size()

func _physics_process(delta: float) -> void:
	if defer_start:
		return
	if not is_instance_valid(player) or state == State.FINISHED:
		return
	var party: Array = lan_match.living_players() if is_instance_valid(lan_match) else [player] if player.test_health > 0.0 else []
	if is_instance_valid(lan_match):
		refresh_party_targets()
	if party.is_empty():
		_complete(false)
		return
	if state == State.OPENING or state == State.BREAK:
		time_left = maxf(0.0, time_left - delta)
		if is_zero_approx(time_left) and not preparing_navigation:
			_begin_wave()
	elif state == State.ACTIVE and not cinematic.active and not paused_for_death:
		spawn_wait = maxf(0.0, spawn_wait - delta)
		if not pending.is_empty() and is_zero_approx(spawn_wait):
			_attempt_spawn()
		if state == State.ACTIVE and remaining() == 0 and (wave < waves.size() or (boss_defeated and death_shot_done)):
			_clear_wave(party)
		elif state == State.ACTIVE:
			wave_time_left = maxf(0.0, wave_time_left - delta)
			if wave_time_left <= 0.0:
				_complete(false, WAVE_EXPIRED)
				return
			_advance_pursuit(delta, party)
	if state != State.FINISHED:
		_update_panel()

func _advance_pursuit(delta: float, party: Array) -> void:
	if not pursuit_active:
		var time_after_tick := active_wave_time_left - delta
		active_wave_time_left = maxf(0.0, time_after_tick)
		if active_wave_time_left > 0.0:
			return
		pursuit_active = true
		pursuit_refresh_left = PURSUIT_REFRESH_SECONDS - fposmod(-time_after_tick, PURSUIT_REFRESH_SECONDS)
		_sample_pursuit(party)
		cinematic.play_wave_pursuit(wave)
		wave_cue.emit(wave, WaveCue.PURSUIT)
		return

	pursuit_refresh_left -= delta
	if pursuit_refresh_left <= 0.0:
		pursuit_refresh_left = PURSUIT_REFRESH_SECONDS - fposmod(-pursuit_refresh_left, PURSUIT_REFRESH_SECONDS)
		_sample_pursuit(party)
	else:
		for id: int in pursuit_samples.keys():
			if not TARGETING.can_detect_actor(instance_from_id(id)):
				pursuit_samples.erase(id)
		if pursuit_points.size() != pursuit_samples.size():
			pursuit_points.assign(pursuit_samples.values())

func _sample_pursuit(party: Array) -> void:
	var eligible := party.filter(TARGETING.can_detect_actor)
	eligible.sort_custom(func(a: Node, b: Node) -> bool: return TARGETING.target_order(a) < TARGETING.target_order(b))
	pursuit_samples.clear()
	for actor: Node in eligible:
		pursuit_samples[actor.get_instance_id()] = actor.body.global_position
	pursuit_points.assign(pursuit_samples.values())

func _reset_pursuit() -> void:
	active_wave_time_left = ACTIVE_WAVE_SECONDS
	pursuit_active = false
	pursuit_refresh_left = 0.0
	pursuit_samples.clear()
	pursuit_points.clear()

func pursuit_seconds() -> int:
	return ceili(active_wave_time_left) if state == State.ACTIVE else -1

func wave_seconds() -> int:
	return ceili(wave_time_left) if state == State.ACTIVE else -1

func refresh_party_targets(departing: Node = null) -> void:
	if not is_instance_valid(lan_match):
		return
	if is_instance_valid(departing) and pursuit_samples.erase(departing.get_instance_id()):
		pursuit_points.assign(pursuit_samples.values())
	if is_instance_valid(boss):
		_refresh_party_target(boss, departing)
	for index in range(managers.size() - 1, -1, -1):
		var manager = managers[index]
		if is_instance_valid(manager):
			_refresh_party_target(manager, departing)
		else:
			managers.remove_at(index)

func _refresh_party_target(manager: Node2D, departing: Node) -> void:
	if not is_instance_valid(manager) or not is_instance_valid(manager.monster_owner):
		return
	if is_instance_valid(departing):
		manager.forget_party_actor(departing)
	var active: Node = manager.current_target()
	if is_instance_valid(active) and active != departing:
		manager.player = active


func _begin_wave() -> void:
	_reset_pursuit()
	wave += 1
	wave_time_left = BOSS_WAVE_SECONDS if wave == waves.size() else REGULAR_WAVE_SECONDS
	if is_instance_valid(lan_match):
		lan_match.recover_ghosts()
	pending = waves[wave - 1].duplicate()
	spawn_wait = 0.0
	state = State.ACTIVE
	cinematic.play_wave_started(wave)
	wave_cue.emit(wave, WaveCue.STARTED)
	if wave == waves.size():
		boss.monster_owner.self_modulate = Color.WHITE
		cinematic_changed.emit("entrance")
		cinematic.begin(boss.monster_owner, false, boss.awaken)
	else:
		_attempt_spawn()

func _clear_wave(party: Array) -> void:
	for member in party:
		member.test_health = minf(member.max_health, member.test_health + member.max_health * WAVE_CLEAR_HEAL_FRACTION)
	_reset_pursuit()
	cinematic.play_wave_cleared(wave)
	wave_cue.emit(wave, WaveCue.CLEARED)
	if wave == waves.size():
		_complete(true)
	else:
		time_left = 5.0
		state = State.BREAK

func _manager(graph: RefCounted, use_generated := false) -> Node2D:
	var manager = Monsters.new()
	manager.stage_world = stage
	manager.platform_routes = graph
	manager.pursuit_points = pursuit_points
	if use_generated:
		manager.navigation_map = navigation_map
	add_child(manager)
	return manager

func _surface(cell: Vector2i) -> Vector2:
	return stage.to_global(Vector2((cell.x + 0.5) * stage.CELL, cell.y * stage.CELL))

func _spawn_position(index: int) -> Vector2:
	return _surface(Routes.CELLS[index]) - Vector2(0, 2)

func _attempt_spawn() -> void:
	var cap: int = scenario.boss_add_cap if wave == waves.size() else scenario.live_cap
	if pending.is_empty() or undefeated.size() >= cap: return
	var species: int = pending[0]
	var candidates: Array = species_points.get(species, supported_points)
	if candidates.size() < 2:
		_complete(false, "The wave has no alternate supported spawn point.")
		return
	var eligible: Array[int] = []
	var previous_is_safe := false
	var party: Array = lan_match.living_players() if is_instance_valid(lan_match) else [player]
	for i in candidates:
		var at := _surface(Routes.CELLS[i])
		var blocked := false
		for member in party:
			if at.distance_squared_to(member.body.global_position) < 384.0 * 384.0:
				blocked = true
				break
		if blocked:
			continue
		var occupied := false
		for item in undefeated.values():
			if is_instance_valid(item) and item.global_position.distance_squared_to(at) < 72.0 * 72.0:
				occupied = true
				break
		if not occupied:
			if i == previous_point:
				previous_is_safe = true
			else:
				eligible.append(i)

	eligible.shuffle()
	if pursuit_active and previous_is_safe:
		eligible.append(previous_point)
	if eligible.is_empty(): return
	var manager := _manager(routes, generated_species.has(species))
	if not species_points.has(species) and not manager.has_regular_art(species):
		manager.queue_free()
		_complete(false, "The scheduled monster's assets could not be loaded.")
		return
	var target = lan_match.nearest_living(_spawn_position(eligible[0])) if is_instance_valid(lan_match) else player
	if not is_instance_valid(target):
		manager.queue_free()
		return
	manager.spawn(species, target, true, _spawn_position(eligible[0]))
	var actor = manager.monster_owner
	if not is_instance_valid(actor):
		manager.queue_free()
		_complete(false, "The scheduled monster could not be loaded.")
		return
	var shape: CollisionShape2D = actor.get_node("CollisionShape2D")
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape.shape
	var space := get_world_2d().direct_space_state
	if not species_points.has(species):
		var clear: Array[int] = []
		query.collision_mask = 1
		for i in supported_points:
			query.transform = shape.global_transform.translated(_spawn_position(i) - actor.global_position)
			if space.intersect_shape(query, 1).is_empty(): clear.append(i)
		species_points[species] = clear
		if clear.size() < 2:
			manager.queue_free()
			_complete(false, "The scheduled monster cannot fit at alternate spawn points.")
			return
	var point := -1
	query.collision_mask = 1 | 32
	for i in eligible:
		if i not in species_points[species]: continue
		query.transform = shape.global_transform.translated(_spawn_position(i) - actor.global_position)
		if space.intersect_shape(query, 1).is_empty():
			point = i
			break
	if point < 0:
		manager.queue_free()
		spawn_wait = 0.15
		return
	actor.global_position = _spawn_position(point)
	managers = managers.filter(is_instance_valid)
	managers.append(manager)
	manager.tree_exiting.connect(func(): managers.erase(manager), CONNECT_ONE_SHOT)
	manager.suspend_combat(cinematic.active)
	var key: int = actor.get_instance_id()
	undefeated[key] = actor
	actor.defeated.connect(func(): undefeated.erase(key), CONNECT_ONE_SHOT)
	actor.tree_exiting.connect(func():
		if state != State.FINISHED and undefeated.has(key) and is_inside_tree() and not is_queued_for_deletion() and not stage.is_queued_for_deletion():
			_complete.call_deferred(false, "A required monster left the encounter."))
	pending.pop_front()
	previous_point = point
	spawn_wait = 1.0
	monster_spawned.emit(manager, species)

func _on_entrance_finished() -> void:
	cinematic_changed.emit("end_entrance")
	cinematic.end(func():
		if state == State.FINISHED: return
		spawn_wait = 1.0
		boss.monster_owner.add_to_group("rogue_test_enemies")
		boss.suspend_combat(false)
		for manager in managers:
			if is_instance_valid(manager):
				manager.suspend_combat(false))

func _on_boss_defeated() -> void:
	boss_defeated = true
	paused_for_death = true
	boss.set_ai(false)
	cinematic.fade_battle(false)
	for manager in managers:
		if is_instance_valid(manager):
			held_modes[manager] = manager.process_mode
			manager.process_mode = Node.PROCESS_MODE_DISABLED
	for child in boss.get_children():
		if child.get_script() == preload("res://scripts/monsters/bosses/leshen/leshen_arena_projectile.gd"):
			held_modes[child] = child.process_mode
			child.process_mode = Node.PROCESS_MODE_DISABLED
	cinematic_changed.emit("death")
	cinematic.begin(boss.monster_owner, true, boss.monster_owner.start_death_presentation)

func _on_death_finished() -> void:
	cinematic.end(func():
		if state == State.FINISHED: return
		for node in held_modes:
			if is_instance_valid(node):
				node.process_mode = held_modes[node]
		held_modes.clear()
		paused_for_death = false
		death_shot_done = true)
	cinematic_changed.emit("end_death")

func _update_panel() -> void:
	if state == State.OPENING:
		if preparing_navigation and is_zero_approx(time_left):
			panel.show_stage_wave("WAVE 1", "Preparing encounter…", waves[0].size(), 0)
		else:
			panel.show_stage_wave("WAVE 1 STARTS IN", "%ds" % ceili(time_left), waves[0].size(), 0)
	elif state == State.BREAK:
		panel.show_stage_wave("WAVE %d  •  CLEARED" % wave, "Next wave in %ds" % ceili(time_left), waves[wave - 1].size(), 0)
	elif wave == waves.size():
		panel.show_stage_boss(boss.monster_owner, remaining(), pursuit_seconds(), pursuit_active, wave_seconds())
	else:
		var count := remaining()
		var caption := "1 enemy remaining" if count == 1 else "%d enemies remaining" % count
		panel.show_stage_wave("WAVE %d / %d" % [wave, waves.size()], caption, waves[wave - 1].size(), count,
			pursuit_seconds(), pursuit_active, wave_seconds())

func _complete(cleared: bool, error := "") -> void:
	# A deferred monster exit can arrive after the stage leaves the tree.
	if state == State.FINISHED or not is_inside_tree(): return
	state = State.FINISHED
	_reset_pursuit()
	stage.set_meta("stage_encounter_ended", true)
	pending.clear()
	cinematic.stop(cleared)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	panel.hide()
	player.get_node("SkillHUD").hide()
	player.get_node("InGameOverlay").hide()
	for manager in managers:
		if is_instance_valid(manager): manager.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(boss): boss.process_mode = Node.PROCESS_MODE_DISABLED
	finished.emit(cleared, error)
