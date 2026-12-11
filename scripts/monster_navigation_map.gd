extends RefCounted

const Builder := preload("res://scripts/terrain_graph_builder.gd")
const MAX_PROFILES := 24
const MAX_PREPARATIONS := 2
const MAX_WALL_CHECKS := 4096
const MAX_PROJECTION_HEIGHT := 256.0
const ARRIVAL_DISTANCE := 5.0

var generation := 0
var ready := false
var obstacle_revision := 0
var graph_build_count := 0
var support_data_count := 0
var search_count := 0
var last_build_usec := 0
var last_search_usec := 0
var _terrain: WeakRef
var _geometry: Dictionary = {}
var _builder := Builder.new()
var _graphs: Dictionary = {}
var _profile_order: Array = []
var _preparations: Dictionary = {}
var _retired_tasks: Array[int] = []
var _obstacles: Dictionary = {}
var _registered_obstacles: Dictionary = {}
var _wall_checks: Dictionary = {}
var _last_obstacle_tick := -1

func set_terrain(terrain: Node2D) -> void:
    _terrain = weakref(terrain)
    generation += 1
    ready = false
    _geometry = {}
    _graphs.clear()
    _profile_order.clear()
    for job: Dictionary in _preparations.values():
        _retired_tasks.append(job.task)
    _preparations.clear()
    _reap_retired_tasks()
    _obstacles.clear()
    _registered_obstacles.clear()
    _wall_checks.clear()
    obstacle_revision += 1
    _last_obstacle_tick = -1

func mark_ready() -> void:
    if ready: return
    var terrain: Node2D = _terrain.get_ref() if _terrain else null
    if not is_instance_valid(terrain) or not terrain.is_inside_tree(): return
    _geometry = _builder.sampler.read_terrain(terrain)
    support_data_count += 1
    ready = true

func query(profile: Dictionary, start: Vector2, destination: Vector2, blocked_edges: Dictionary = {}) -> Dictionary:
    refresh_obstacles(true)
    return _query(profile, start, destination, blocked_edges, true)

func query_static(profile: Dictionary, start: Vector2, destination: Vector2) -> Dictionary:
    return _query(profile, start, destination, {}, false)

func debug_graph(settings: Dictionary):
    return _graphs.get(_builder.normalized_profile(settings).values())

func prepare_profile(settings: Dictionary) -> bool:
    if not ready: return false
    _reap_retired_tasks()
    var profile := _builder.normalized_profile(settings)
    var key := profile.values()
    if _graphs.has(key): return true
    if _preparations.has(key): return _take_preparation(profile, key) != null
    if _preparations.size() + _retired_tasks.size() >= MAX_PREPARATIONS:
        for other_key: Array in _preparations.keys():
            if WorkerThreadPool.is_task_completed(_preparations[other_key].task):
                _take_preparation(_preparations[other_key].profile, other_key)
        if _preparations.size() + _retired_tasks.size() >= MAX_PREPARATIONS: return false
    var geometry := _geometry
    var output := {}
    var task := WorkerThreadPool.add_task(func() -> void:
        var worker := Builder.new()
        var started := Time.get_ticks_usec()
        output.routes = worker.build_geometry(geometry, profile)
        output.usec = Time.get_ticks_usec() - started,
        false, "Prepare monster navigation profile")
    if task < 0:
        _route_graph(profile, key)
        return true
    _preparations[key] = {"task": task, "output": output, "profile": profile}
    return false

func _take_preparation(profile: Dictionary, key: Array):
    var job: Dictionary = _preparations[key]
    if not WorkerThreadPool.is_task_completed(job.task): return null
    WorkerThreadPool.wait_for_task_completion(job.task)
    _preparations.erase(key)
    var routes: RefCounted = job.output.get("routes")
    if routes == null: return _route_graph(profile, key)
    _store_graph(key, routes, job.output.usec)
    return routes

func _reap_retired_tasks() -> void:
    for i in range(_retired_tasks.size() - 1, -1, -1):
        var task := _retired_tasks[i]
        if WorkerThreadPool.is_task_completed(task):
            WorkerThreadPool.wait_for_task_completion(task)
            _retired_tasks.remove_at(i)

func _notification(what: int) -> void:
    if what != NOTIFICATION_PREDELETE: return
    for job: Dictionary in _preparations.values():
        WorkerThreadPool.wait_for_task_completion(job.task)
    for task in _retired_tasks:
        WorkerThreadPool.wait_for_task_completion(task)

func _query(settings: Dictionary, start: Vector2, destination: Vector2, blocked_edges: Dictionary, dynamic: bool) -> Dictionary:
    var result := {"status": "pending", "steps": [] as Array[Dictionary], "generation": generation, "obstacle_revision": obstacle_revision}
    if not ready: return result
    result.status = "no_route"
    if not start.is_finite() or not destination.is_finite(): return result
    var profile := _builder.normalized_profile(settings)
    var key := profile.values()
    var routes = _route_graph(profile, key)
    if routes == null:
        result.status = "pending"
        return result
    var obstacle_key := key if dynamic and not _obstacles.is_empty() else []
    var source := _project(profile, routes, start, obstacle_key)
    var goal := _project(profile, routes, destination, obstacle_key, true)
    if source.is_empty() or goal.is_empty(): return result
    result.goal_position = goal.position
    var steps: Array[Dictionary] = []
    if source.position.distance_to(goal.position) <= ARRIVAL_DISTANCE and source.surface_id == goal.surface_id:
        result.status = "arrived"
        return result
    if source.id == goal.id:
        var direct := _builder.walk_step(_geometry, profile, source, goal)
        if direct.is_empty() or (dynamic and not _step_clear(profile, key, direct)): return result
        steps.append(direct)
    else:
        var from_point: Dictionary = routes.points[source.id]
        var to_point: Dictionary = routes.points[goal.id]
        if source.position.distance_to(from_point.position) > ARRIVAL_DISTANCE:
            var access := _builder.walk_step(_geometry, profile, source, from_point)
            if access.is_empty() or (dynamic and not _step_clear(profile, key, access)): return result
            steps.append(access)
        var reject := Callable()
        if not blocked_edges.is_empty() or (dynamic and not _obstacles.is_empty()):
            reject = func(edge: Vector2i) -> bool:
                return blocked_edges.has(edge) or (dynamic and not _step_clear(profile, key, routes.transitions[edge]))
        var started := Time.get_ticks_usec()
        var path: Array[Dictionary] = routes.find_steps(source.id, goal.id, reject)
        last_search_usec = Time.get_ticks_usec() - started
        search_count += 1
        if path.is_empty(): return result
        steps.append_array(path)
        if goal.position.distance_to(to_point.position) > ARRIVAL_DISTANCE:
            var final := _builder.walk_step(_geometry, profile, to_point, goal)
            if final.is_empty() or (dynamic and not _step_clear(profile, key, final)): return result
            steps.append(final)
    for step in steps:
        step.generation = generation
        step.obstacle_revision = obstacle_revision
    result.steps = steps
    result.status = "ready"
    return result

func resolve_support(settings: Dictionary, foot: Vector2) -> Dictionary:
    if not ready or not foot.is_finite(): return {}
    var profile := _builder.normalized_profile(settings)
    return _standing_point(profile, foot, maxf(10.0, profile.floor_snap_length + 2.0))

func reachable_points(settings: Dictionary, start: Vector2, radius: float, max_points := 16) -> Array[Vector2]:
    var result: Array[Vector2] = []
    if not ready or radius <= 0.0 or max_points <= 0 or not start.is_finite(): return result
    refresh_obstacles()
    var profile := _builder.normalized_profile(settings)
    var key := profile.values()
    var routes = _route_graph(profile, key)
    if routes == null: return result
    var source := _project(profile, routes, start, key if not _obstacles.is_empty() else [])
    if source.is_empty(): return result
    var pending := PackedInt32Array([source.id])
    var seen := {source.id: true}
    var index := 0
    while index < pending.size() and index < 128 and result.size() < max_points:
        var id := pending[index]
        var point: Vector2 = routes.points[id].position
        if point.distance_to(start) > ARRIVAL_DISTANCE:
            result.append(point)
        for neighbor: int in routes.graph.get_point_connections(id):
            if seen.has(neighbor) or start.distance_to(routes.points[neighbor].position) > radius: continue
            if not _step_clear(profile, key, routes.transitions[Vector2i(id, neighbor)]): continue
            seen[neighbor] = true
            pending.append(neighbor)
        index += 1
    return result

func wall_jump(settings: Dictionary, start: Vector2, goal: Vector2) -> Dictionary:
    if not ready or not start.is_finite() or not goal.is_finite(): return {}
    refresh_obstacles()
    if _obstacles.is_empty(): return {}
    var profile := _builder.normalized_profile(settings)
    if not profile.can_jump: return {}
    var direction := signf(goal.x - start.x)
    if direction == 0.0: return {}
    var source := resolve_support(profile, start)
    if source.is_empty(): return {}
    var candidate_wall := {}
    var distance_to_wall := INF
    var obstacles: Array[Dictionary] = []
    var half: float = profile.body_size.x * 0.5
    for obstacle: Dictionary in _obstacles.values():
        for collider: Dictionary in obstacle.colliders:
            if not (int(collider.layer) & int(profile.collision_mask)): continue
            obstacles.append(collider)
            var wall: Rect2 = collider.bounds
            if wall.position.y >= source.position.y or wall.end.y <= source.position.y - profile.body_size.y: continue
            var distance: float = (wall.position.x - start.x if direction > 0.0 else start.x - wall.end.x) - half
            if distance >= -1.0 and distance < distance_to_wall:
                candidate_wall = collider
                distance_to_wall = distance
    if candidate_wall.is_empty() or distance_to_wall > 20.0: return {}
    var wall_bounds: Rect2 = candidate_wall.bounds
    var delay := _builder.rise_ticks(profile, wall_bounds.position.y - source.position.y - 0.5)
    if delay < 0: return {}
    var beyond := wall_bounds.end.x + half + 2.0 if direction > 0.0 else wall_bounds.position.x - half - 2.0
    var times := {}
    for offset: float in [0.0, 8.0, 16.0, 24.0, 32.0]:
        var x := beyond + direction * offset
        for landing in _builder.sampler.standing_positions(_geometry, profile, x, source.position.y, 128.0):
            var step := _builder.air_step(_geometry, profile, source, landing, "jump", times, obstacles)
            if step.is_empty() and delay > 0:
                step = _builder.air_step(_geometry, profile, source, landing, "jump", times, obstacles, delay)
            if step.is_empty(): continue
            step.generation = generation
            step.obstacle_revision = obstacle_revision
            return step
    return {}

func _route_graph(profile: Dictionary, key: Array):
    if _graphs.has(key):
        _profile_order.erase(key)
        _profile_order.append(key)
        return _graphs[key]
    if _preparations.has(key): return _take_preparation(profile, key)
    var started := Time.get_ticks_usec()
    var routes = _builder.build_geometry(_geometry, profile)
    _store_graph(key, routes, Time.get_ticks_usec() - started)
    return routes

func _store_graph(key: Array, routes: RefCounted, usec: int) -> void:
    if _graphs.size() >= MAX_PROFILES:
        var old: Array = _profile_order.pop_front()
        _graphs.erase(old)
        for check: Array in _wall_checks.keys():
            if check[0] == old: _wall_checks.erase(check)
    last_build_usec = usec
    graph_build_count += 1
    _graphs[key] = routes
    _profile_order.append(key)

func _standing_point(profile: Dictionary, position: Vector2, tolerance: float, allow_ramp_edge_contact := false) -> Dictionary:
    var best := {}
    var best_score := INF
    for support in _builder.sampler.standing_positions(_geometry, profile, position.x, position.y, tolerance, allow_ramp_edge_contact):
        var vertical: float = support.position.y - position.y
        var score := absf(vertical) + (1000.0 if vertical < -12.0 else 0.0)
        if score >= best_score: continue
        best_score = score
        best = support
    return best

func _project(profile: Dictionary, routes, position: Vector2, obstacle_key: Array = [], incoming := false) -> Dictionary:
    var support := _standing_point(profile, position, MAX_PROJECTION_HEIGHT)
    if not incoming:
        var contact_height := maxf(10.0, profile.floor_snap_length + 2.0)
        # The closest real contact may be a narrow ramp overlap beside a platform.
        var ramp_contact := _standing_point(profile, position, contact_height, true)
        if not ramp_contact.is_empty() and ramp_contact.slope:
            if support.is_empty() or absf(ramp_contact.position.y - position.y) < absf(support.position.y - position.y):
                support = ramp_contact
    # A small target may reach the lip of a lower floor where a large pursuer cannot stand.
    if incoming and (support.is_empty() or absf(support.position.y - position.y) > 24.0):
        var radius: float = profile.body_size.x * 0.5 + Builder.STEP_SPACING
        var distance_to_target := INF
        var approach := {}
        for id in routes.points.size():
            var point: Dictionary = routes.points[id]
            var offset: Vector2 = point.position - position
            if absf(offset.y) > 24.0 or absf(offset.x) > radius: continue
            var score := offset.length_squared()
            if score >= distance_to_target: continue
            distance_to_target = score
            approach = point.duplicate()
            approach.id = id
        if not approach.is_empty(): return approach
    if support.is_empty(): return {}
    var best := -1
    var distance := INF
    for id in routes.points.size():
        var point: Dictionary = routes.points[id]
        if point.surface_id != support.surface_id: continue
        var offset: Vector2 = point.position - support.position
        if absf(offset.x) > Builder.STEP_SPACING: continue
        var score := offset.length_squared()
        if score >= distance: continue
        if not obstacle_key.is_empty() and score > ARRIVAL_DISTANCE * ARRIVAL_DISTANCE:
            var a := point if incoming else support
            var b := support if incoming else point
            var access := _builder.walk_step(_geometry, profile, a, b)
            if access.is_empty() or not _step_clear(profile, obstacle_key, access): continue
        distance = score
        best = id
    if best == -1: return {}
    support.id = best
    return support

func add_obstacle(body: StaticBody2D) -> void:
    _registered_obstacles[body.get_instance_id()] = weakref(body)
    refresh_obstacles(true)

func has_obstacle(body: StaticBody2D) -> bool:
    return not body.is_queued_for_deletion() and _obstacles.has(body.get_instance_id())

func remove_obstacle(body: StaticBody2D) -> void:
    var id := body.get_instance_id()
    _registered_obstacles.erase(id)
    _remove_obstacle_snapshot(id)
    _last_obstacle_tick = Engine.get_physics_frames()

func refresh_obstacles(force := false) -> void:
    var terrain: Node2D = _terrain.get_ref() if _terrain else null
    if not is_instance_valid(terrain) or not terrain.is_inside_tree(): return
    var tick := Engine.get_physics_frames()
    if not force and tick == _last_obstacle_tick: return
    _last_obstacle_tick = tick
    _reap_retired_tasks()
    var current := {}
    for entry: WeakRef in _registered_obstacles.values():
        var body: StaticBody2D = entry.get_ref()
        if is_instance_valid(body): current[body.get_instance_id()] = body
    for node in terrain.get_tree().get_nodes_in_group("monster_navigation_obstacle"):
        if node is StaticBody2D and node.get_world_2d() == terrain.get_world_2d():
            current[node.get_instance_id()] = node
    for id: int in _obstacles.keys():
        if not current.has(id):
            _remove_obstacle_snapshot(id)
    for id: int in current:
        var body: StaticBody2D = current[id]
        var colliders := _builder.sampler.read_body(body)
        if colliders.is_empty():
            _remove_obstacle_snapshot(id)
            continue
        var signature: Array = [body.collision_layer, body.global_transform]
        var bounds: Rect2 = colliders[0].bounds
        for collider in colliders:
            signature.append(collider.bounds)
            bounds = bounds.merge(collider.bounds)
        if _obstacles.has(id) and _obstacles[id].signature == signature: continue
        if _obstacles.has(id): bounds = bounds.merge(_obstacles[id].bounds)
        _obstacles[id] = {"bounds": bounds, "colliders": colliders, "signature": signature}
        _invalidate_near(bounds)
    for id: int in _registered_obstacles.keys():
        if not is_instance_valid(_registered_obstacles[id].get_ref()): _registered_obstacles.erase(id)

func _remove_obstacle_snapshot(id: int) -> void:
    if not _obstacles.has(id): return
    var bounds: Rect2 = _obstacles[id].bounds
    _obstacles.erase(id)
    _invalidate_near(bounds)

func _invalidate_near(bounds: Rect2) -> void:
    obstacle_revision += 1
    for key: Array in _wall_checks.keys():
        if bounds.intersects(_wall_checks[key].bounds, true): _wall_checks.erase(key)

func step_clear(settings: Dictionary, step: Dictionary) -> bool:
    if not ready or step.get("generation", generation) != generation: return false
    refresh_obstacles()
    var profile := _builder.normalized_profile(settings)
    return _step_clear(profile, profile.values(), step)

func _step_clear(profile: Dictionary, key: Array, step: Dictionary) -> bool:
    if _obstacles.is_empty(): return true
    var edge: Vector2i = step.get("edge", Vector2i(-1, -1))
    var check := [key, edge]
    if edge.x != -1 and _wall_checks.has(check): return _wall_checks[check].clear
    var blockers: Array[Dictionary] = []
    for obstacle: Dictionary in _obstacles.values():
        if not step.bounds.intersects(obstacle.bounds, true): continue
        for collider in obstacle.colliders:
            if int(collider.layer) & int(profile.collision_mask): blockers.append(collider)
    if blockers.is_empty(): return true
    var trace: PackedVector2Array = step.trace
    var clear := true
    var no_terrain := {"columns": {}}
    for i in range(1, trace.size()):
        if not _builder.sampler.sweep(no_terrain, profile, trace[i - 1], trace[i], 0, false, 0.0, blockers).is_empty():
            clear = false
            break
    if edge.x != -1:
        if _wall_checks.size() >= MAX_WALL_CHECKS: _wall_checks.erase(_wall_checks.keys()[0])
        _wall_checks[check] = {"clear": clear, "bounds": step.bounds}
    return clear
