extends Node

const ARRIVAL_X := 3.0
const REPLAN_DISTANCE := 72.0
const REPLAN_HEIGHT := 48.0
const SEARCH_INTERVAL := 0.5
const JOIN_RETRY_DISTANCE := 2.0
const MAX_SEARCHES_PER_TICK := 2
const WALL_MASK := 32
const WALL_STALL_DURATION := 0.15
const WALL_STALL_PROGRESS := 0.15
const PURSUIT_RETRY_SECONDS := 2.0
const TARGETING := preload("res://scripts/monster_targeting.gd")

var body: CharacterBody2D
var collider: CollisionShape2D
var navigation: RefCounted
var profile: Dictionary
var route: Array[Dictionary] = []
var active_edge: Dictionary = {}
var blocked_edges: Dictionary = {}
var detour_requested := false
var retry_requested := false
var search_origin := Vector2.INF
var requested_goal := Vector2.INF
var projected_goal := Vector2.INF
var edge_elapsed := 0.0
var departed := false
var air_command_frame := -1
var traversal_interrupted := false
var retry_movement_scale := 0.0
var query_delay := 0.0
var route_status := "pending"
var failed_support_id := 0
var failed_on_join := false
var last_failure := ""
var generation := -1
var obstacle_revision := -1
var progress_x := 0.0
var progress_time := 0.0
var last_walk_command := 0.0
var walk_frame := -1
var direct_walk_scale := 0.0
var stalled_wall_id := 0
var stalled_wall_direction := 0.0
var wall_stall_time := 0.0
var drop_exceptions: Dictionary = {}
var pursuit_goal := Vector2.INF
var pursuit_approach := Vector2.INF
var pursuit_approach_checked := false
var pursuit_rejected: Array[Vector2] = []
var pursuit_retry_left := 0.0

func configure(actor: CharacterBody2D, shape_node: CollisionShape2D, map: RefCounted,
		ground_speed: float, air_speed: float, gravity: float, jump_impulse: float) -> void:
	body = actor
	collider = shape_node
	navigation = map
	var size: Vector2 = collider.shape.size * collider.global_scale.abs()
	profile = {"body_size": size, "body_offset": Vector2(0, -size.y * 0.5),
		"collision_mask": body.collision_mask, "ground_speed": ground_speed, "air_speed": air_speed,
		"gravity": gravity, "jump_impulse": jump_impulse, "floor_max_angle": body.floor_max_angle,
		"floor_snap_length": body.floor_snap_length, "can_jump": jump_impulse < 0.0,
		"can_fall": true, "can_drop": true}
	process_physics_priority = 20
	add_to_group("monster_path_agents")
	progress_x = foot().x

func foot() -> Vector2:
	return collider.global_position + Vector2(0, profile.body_size.y * 0.5)

func current_support() -> StaticBody2D:
	for i in range(body.get_slide_collision_count()):
		var hit := body.get_slide_collision(i)
		if hit.get_normal().dot(body.up_direction) >= cos(body.floor_max_angle) - 0.001:
			var support := hit.get_collider() as StaticBody2D
			if is_instance_valid(support):
				return support
	# Floor snap can ground the body without a corresponding slide collision.
	if body.is_on_floor():
		var hit := KinematicCollision2D.new()
		if body.test_move(body.global_transform, Vector2(0, 2), hit) and hit.get_normal().dot(body.up_direction) >= cos(body.floor_max_angle) - 0.001:
			return hit.get_collider() as StaticBody2D
	return null

func _physics_process(delta: float) -> void:
	if is_instance_valid(body) and is_instance_valid(collider):
		observe_motion(delta)

func _exit_tree() -> void:
	if not is_instance_valid(body): return
	for exception: Dictionary in drop_exceptions.values():
		var platform = exception.platform.get_ref()
		if is_instance_valid(platform): body.remove_collision_exception_with(platform)
	drop_exceptions.clear()

func cancel_route() -> void:
	route.clear()
	blocked_edges.clear()
	detour_requested = false
	retry_requested = false
	active_edge = {}
	requested_goal = Vector2.INF
	projected_goal = Vector2.INF
	retry_movement_scale = 0.0
	route_status = "pending"
	failed_support_id = 0
	failed_on_join = false
	query_delay = 0.0
	last_walk_command = 0.0
	_reset_wall_stall()

func _claim_search() -> bool:
	var tick := Engine.get_physics_frames()
	if navigation.get_meta("route_search_tick", -1) != tick:
		navigation.set_meta("route_search_tick", tick)
		navigation.set_meta("route_search_count", 0)
	var count: int = navigation.get_meta("route_search_count", 0)
	if count >= MAX_SEARCHES_PER_TICK:
		return false
	navigation.set_meta("route_search_count", count + 1)
	return true

func pursuit_destination(points: Array[Vector2], delta: float) -> Vector2:
	if pursuit_goal.is_finite() and pursuit_goal not in points:
		pursuit_goal = Vector2.INF
		pursuit_approach = Vector2.INF
		pursuit_approach_checked = false
		pursuit_rejected.clear()
		pursuit_retry_left = 0.0
	if points.is_empty():
		return Vector2.INF

	if pursuit_goal in points and requested_goal == pursuit_goal and _pursuit_path_blocked():
		if pursuit_goal not in pursuit_rejected:
			pursuit_rejected.append(pursuit_goal)
			if pursuit_retry_left <= 0.0:
				pursuit_retry_left = PURSUIT_RETRY_SECONDS

	# Keep a valid route until the sample changes or the route fails.
	if pursuit_goal in points and pursuit_goal not in pursuit_rejected:
		return pursuit_goal

	pursuit_retry_left -= delta
	if pursuit_retry_left <= 0.0:
		pursuit_rejected.clear()
		pursuit_retry_left = 0.0
	var goal := TARGETING.nearest_pursuit_point(points, foot(), pursuit_rejected)
	if goal.is_finite():
		pursuit_goal = goal
		pursuit_approach = Vector2.INF
		pursuit_approach_checked = false
		if requested_goal != goal:
			cancel_route()
		else:
			retry_requested = true
			query_delay = 0.0
		return goal

	var nearest := TARGETING.nearest_pursuit_point(points, foot())
	if not pursuit_approach_checked:
		pursuit_approach_checked = true
		var best_distance := foot().distance_to(nearest) - 24.0
		for point: Vector2 in roam_points(384.0):
			var distance := point.distance_to(nearest)
			if distance < best_distance and point.distance_to(foot()) >= 55.0:
				best_distance = distance
				pursuit_approach = point
	return pursuit_approach

func _pursuit_path_blocked() -> bool:
	# Give the navigator time to search its pending detour.
	if retry_requested: return false
	if route_status == "no_route": return true
	if route.is_empty() or route[0].kind != "walk" or not body.is_on_floor(): return false
	# A platform lip can project onto the floor below at the same horizontal position.
	var offset: Vector2 = route[0].position - foot()
	return absf(offset.x) <= ARRIVAL_X and absf(offset.y) > REPLAN_HEIGHT

func probe_engagement(destination: Vector2) -> String:
	if not navigation.ready or not navigation.prepare_profile(profile) or not _claim_search():
		return "pending"
	var result: Dictionary = navigation.query(profile, foot(), destination)
	var goal: Vector2 = result.get("goal_position", destination)
	if absf(goal.y - destination.y) > REPLAN_HEIGHT * 2.0:
		return "no_route"
	return result.status

func _search(destination: Vector2) -> void:
	if navigation.has_method("prepare_profile") and not navigation.prepare_profile(profile):
		return
	if not _claim_search():
		return
	_reset_wall_stall()
	requested_goal = destination
	search_origin = foot()
	retry_requested = false
	query_delay = SEARCH_INTERVAL
	# First follow static supports until contact. A rejected edge requests a live detour.
	var result: Dictionary
	if not detour_requested:
		result = navigation.query_static(profile, foot(), destination)
	else:
		result = navigation.query(profile, foot(), destination, blocked_edges)
	route.assign(result.get("steps", []))
	route_status = result.status
	projected_goal = result.get("goal_position", destination)
	failed_support_id = 0
	failed_on_join = false
	if route_status == "no_route" and not detour_requested:
		var support := current_support()
		if is_instance_valid(support):
			failed_support_id = support.get_instance_id()
			failed_on_join = _is_join_support(support)
	elif route_status != "no_route":
		last_failure = ""

func _is_join_support(support: StaticBody2D) -> bool:
	return absf(body.get_floor_normal().x) > 0.01 or support.is_in_group("qa_drop_platform")

func _settled_after_failed_search() -> bool:
	if route_status != "no_route" or failed_support_id == 0:
		return false
	var support := current_support()
	if not is_instance_valid(support) or not (failed_on_join or _is_join_support(support)):
		return false
	return support.get_instance_id() != failed_support_id or foot().distance_to(search_origin) >= JOIN_RETRY_DISTANCE

func steer(delta: float, destination: Vector2, movement_scale := 1.0, gait := 1.0) -> Vector2:
	direct_walk_scale = 0.0
	if committed():
		return Vector2(_edge_horizontal_speed(delta, movement_scale), 0.0)
	last_walk_command = 0.0
	if not body.is_on_floor() or movement_scale <= 0.001:
		return Vector2.ZERO
	if not navigation.ready:
		return Vector2.ZERO
	if navigation.has_method("refresh_obstacles"):
		navigation.refresh_obstacles()
	if generation != navigation.generation:
		cancel_route()
		generation = navigation.generation
	if obstacle_revision != navigation.obstacle_revision:
		_reset_wall_stall()
		if detour_requested or route_status == "no_route":
			cancel_route()
		obstacle_revision = navigation.obstacle_revision
	var goal_changed := requested_goal == Vector2.INF or requested_goal.distance_to(destination) >= REPLAN_DISTANCE or absf(requested_goal.y - destination.y) >= REPLAN_HEIGHT
	if retry_movement_scale > 0.0:
		if not goal_changed and movement_scale + 0.001 < retry_movement_scale:
			return Vector2.ZERO
		retry_movement_scale = 0.0
	query_delay = maxf(0.0, query_delay - delta)
	if goal_changed:
		_reset_wall_stall()
		blocked_edges.clear()
		detour_requested = false
		_search(destination)
	elif route.is_empty() and query_delay <= 0.0:
		var detour_goal_moved := detour_requested and route_status == "no_route" and requested_goal.distance_to(destination) > ARRIVAL_X
		if retry_requested or route_status == "pending" or detour_goal_moved or foot().distance_to(search_origin) >= 32.0 or _settled_after_failed_search():
			_search(destination)
	var at := foot()
	while not route.is_empty() and route[0].kind == "walk":
		var point: Vector2 = route[0].position
		if absf(at.x - point.x) > ARRIVAL_X or absf(at.y - point.y) > 20.0:
			break
		route.pop_front()
	if route.is_empty():
		if route_status == "arrived" or route_status == "ready":
			if absf(projected_goal.x - requested_goal.x) <= 5.0 and absf(destination.y - at.y) <= 20.0 and absf(destination.x - at.x) <= REPLAN_DISTANCE:
				var target_x := destination.x
				if detour_requested and not is_equal_approx(projected_goal.x, requested_goal.x):
					target_x = projected_goal.x
				var motion := _walk_on_support(target_x, delta, movement_scale, gait)
				var direction := signf(motion.x)
				if wall_stall_time + 0.0001 >= WALL_STALL_DURATION and direction == stalled_wall_direction:
					if _walk_wall_contact(direction) == stalled_wall_id:
						return _recover_wall({}, delta, destination, movement_scale)
				direct_walk_scale = movement_scale
				return motion
		return Vector2.ZERO
	var step: Dictionary = route[0]
	var goal_x: float = step.position.x if step.kind == "walk" else step.start.x
	var blocked: bool = not navigation.step_clear(profile, step)
	if blocked and _at_solid_wall(signf(goal_x - at.x)):
		return _recover_wall(step, delta, destination, movement_scale)
	if step.kind == "walk" or absf(goal_x - at.x) > ARRIVAL_X:
		return _walk_to(goal_x, delta, movement_scale, gait)
	if blocked:
		_reject(step, "blocked trajectory")
		return Vector2.ZERO
	if not _can_commit(step, movement_scale):
		if movement_scale >= 0.999:
			_reject(step, "takeoff support changed")
		return Vector2.ZERO
	return _commit(step, delta, movement_scale)

func _walk_to(x: float, delta: float, movement_scale: float, gait: float) -> Vector2:
	walk_frame = Engine.get_physics_frames()
	var speed: float = profile.ground_speed * gait
	last_walk_command = clampf((x - foot().x) / maxf(delta * movement_scale, 0.0001), -speed, speed)
	return Vector2(last_walk_command, 0.0)

func _walk_on_support(x: float, delta: float, movement_scale: float, gait: float) -> Vector2:
	var motion := _walk_to(x, delta, movement_scale, gait)
	if absf(motion.x) < 0.01:
		return Vector2.ZERO
	var reach := foot() + Vector2(signf(motion.x) * (profile.body_size.x * 0.3 + 4.0), 0)
	var q := PhysicsRayQueryParameters2D.create(reach - Vector2(0, 8), reach + Vector2(0, 25), 1, [body.get_rid()])
	var support := body.get_world_2d().direct_space_state.intersect_ray(q)
	if support.is_empty() or support.normal.dot(body.up_direction) < cos(body.floor_max_angle):
		last_walk_command = 0.0
		return Vector2.ZERO
	return motion

func _at_solid_wall(direction: float) -> bool:
	if direction == 0.0 or (body.collision_mask & WALL_MASK) == 0:
		return false
	var hit := KinematicCollision2D.new()
	return body.test_move(body.global_transform, Vector2(direction * 5.0, 0), hit) and hit.get_collider() is CollisionObject2D and (hit.get_collider().collision_layer & WALL_MASK) != 0

func _walk_wall_contact(direction: float) -> int:
	for index in range(body.get_slide_collision_count()):
		var hit := body.get_slide_collision(index)
		if hit.get_normal().x * direction >= -0.5:
			continue
		var obstacle := hit.get_collider() as StaticBody2D
		if is_instance_valid(obstacle) and (obstacle.collision_layer & WALL_MASK) != 0 and navigation.has_obstacle(obstacle):
			return obstacle.get_instance_id()
	return 0

func _reset_wall_stall() -> void:
	stalled_wall_id = 0
	stalled_wall_direction = 0.0
	wall_stall_time = 0.0

func _observe_wall_stall(delta: float) -> void:
	var direction := signf(last_walk_command)
	var expected := absf(last_walk_command) * direct_walk_scale * delta
	var contact := 0
	if walk_frame == Engine.get_physics_frames() and body.is_on_floor() and expected > 0.0001:
		if body.get_position_delta().x * direction < expected * WALL_STALL_PROGRESS:
			contact = _walk_wall_contact(direction)
	if contact == 0:
		_reset_wall_stall()
		return
	if contact != stalled_wall_id or direction != stalled_wall_direction:
		wall_stall_time = 0.0
		stalled_wall_id = contact
		stalled_wall_direction = direction
	wall_stall_time += delta

func _recover_wall(step: Dictionary, delta: float, destination: Vector2, movement_scale: float) -> Vector2:
	_reset_wall_stall()
	var crossing: Dictionary = navigation.wall_jump(profile, foot(), destination)
	if not crossing.is_empty():
		if _can_commit(crossing, movement_scale):
			route.clear()
			route_status = "pending"
			return _commit(crossing, delta, movement_scale)
		if absf(crossing.launch_x) > profile.air_speed * movement_scale + 0.1:
			_reject(step, "wall crossing exceeds current movement", true)
			return Vector2.ZERO
	_reject(step, "wall at contact")
	return Vector2.ZERO

func _can_commit(step: Dictionary, movement_scale: float) -> bool:
	var support: StaticBody2D = step.from_support.get_ref() if step.get("from_support") else null
	var standing := current_support()
	if is_instance_valid(support) and standing != support:
		# Tiled terrain can report the adjacent support at a seam. One-way drops need the exact source.
		if step.kind == "drop" or not is_instance_valid(standing) or absf(foot().y - step.start.y) > 12.0:
			return false
	return absf(step.launch_x) <= profile.air_speed * movement_scale + 0.1

func _commit(step: Dictionary, delta: float, movement_scale: float) -> Vector2:
	active_edge = step
	edge_elapsed = 0.0
	departed = false
	traversal_interrupted = false
	if step.kind == "drop":
		var source = step.from_support.get_ref()
		if not source is StaticBody2D or not is_instance_valid(source):
			_reject(step, "drop platform removed")
			return Vector2.ZERO
		var bounds := Rect2(step.start, Vector2(0, 8))
		for shape in source.get_children():
			if shape is CollisionShape2D and shape.shape is RectangleShape2D:
				var size: Vector2 = shape.shape.size
				bounds = bounds.merge(shape.global_transform * Rect2(-size * 0.5, size))
		drop_exceptions[source.get_instance_id()] = {"platform": weakref(source), "bounds": bounds}
		body.add_collision_exception_with(source)
	return Vector2(_edge_horizontal_speed(delta, movement_scale), float(step.launch_y))

func _edge_horizontal_speed(delta: float, movement_scale: float) -> float:
	air_command_frame = Engine.get_physics_frames()
	if not active_edge.is_empty() and movement_scale < 0.999:
		traversal_interrupted = true
	if active_edge.is_empty() or movement_scale <= 0.001:
		return 0.0
	if edge_elapsed + 0.0001 < float(active_edge.get("hold_x_for", 0.0)):
		return 0.0
	if active_edge.kind == "fall" and not departed:
		return float(active_edge.get("ground_x", active_edge.launch_x))
	var speed: float = minf(absf(active_edge.launch_x), profile.air_speed * movement_scale)
	var dx: float = active_edge.position.x - foot().x
	return clampf(dx / maxf(delta, 0.0001), -speed, speed) / movement_scale

func committed() -> bool:
	return generation == navigation.generation and not active_edge.is_empty()

func air_command(delta: float, movement_scale := 1.0) -> float:
	return _edge_horizontal_speed(delta, movement_scale)

func observe_motion(delta: float) -> void:
	if generation >= 0 and generation != navigation.generation:
		cancel_route()
		generation = navigation.generation
	if not drop_exceptions.is_empty():
		var at := foot()
		var half_width: float = profile.body_size.x * 0.5
		for id in drop_exceptions.keys():
			var exception: Dictionary = drop_exceptions[id]
			var platform = exception.platform.get_ref()
			var bounds: Rect2 = exception.bounds
			var clear: bool = at.y - profile.body_size.y > bounds.end.y or at.y < bounds.position.y - 2.0
			clear = clear or at.x + half_width < bounds.position.x or at.x - half_width > bounds.end.x
			if not is_instance_valid(platform) or clear:
				if is_instance_valid(platform): body.remove_collision_exception_with(platform)
				drop_exceptions.erase(id)
	if not active_edge.is_empty():
		if air_command_frame != Engine.get_physics_frames():
			traversal_interrupted = true
		edge_elapsed += delta
		departed = departed or not body.is_on_floor()
		if departed and body.is_on_floor():
			var step := active_edge
			active_edge = {}
			var expected: StaticBody2D = step.to_support.get_ref() if step.get("to_support") else null
			var actual := current_support()
			var dx: float = absf(foot().x - step.position.x)
			var dy: float = absf(foot().y - step.position.y)
			# Tiled coplanar seams sometimes report the neighboring collider.
			var same_plane := is_instance_valid(actual) and dx <= 8.0 and dy <= 1.0
			if (actual != expected and not same_plane) or dx > 24.0 or dy > 8.0:
				_reject(step, "missed landing support", traversal_interrupted)
			elif not route.is_empty() and route[0].get("edge") == step.get("edge"):
				route.pop_front()
		elif edge_elapsed > maxf(0.9, float(active_edge.duration) + 0.45):
			_reject(active_edge, "traversal timed out", traversal_interrupted)
		return
	_observe_wall_stall(delta)
	if walk_frame != Engine.get_physics_frames() or absf(last_walk_command) < 4.0 or absf(foot().x - progress_x) >= 8.0:
		progress_x = foot().x
		progress_time = 0.0
	else:
		progress_time += delta
		if progress_time >= 0.6 and not route.is_empty():
			_reject(route[0], "walk made no progress")
			progress_time = 0.0

func _reject(step: Dictionary, reason: String, interrupted := false) -> void:
	last_failure = reason
	detour_requested = not interrupted
	retry_requested = true
	if interrupted:
		retry_movement_scale = 1.0
	elif step.has("edge"):
		blocked_edges[step.edge] = true
	active_edge = {}
	route.clear()
	route_status = "no_route"
	query_delay = 0.15
	last_walk_command = 0.0

func roam_points(radius: float) -> Array:
	if not navigation.ready or not navigation.prepare_profile(profile):
		return []
	return navigation.reachable_points(profile, foot(), radius)
