extends RefCounted

const Sampler := preload("res://scripts/terrain_surface_sampler.gd")
const RouteGraph := preload("res://scripts/platform_route_graph.gd")
const STEP_SPACING := 32.0
const MAX_FLIGHT_SECONDS := 2.5
const TRANSITION_PENALTY := 0.22

var sampler := Sampler.new()

func build(terrain: Node2D, body_size: Vector2):
    return build_geometry(sampler.read_terrain(terrain), normalized_profile({"body_size": body_size}))

func normalized_profile(settings: Dictionary) -> Dictionary:
    return {
        "body_size": settings.get("body_size", Vector2(46, 42)),
        "body_offset": settings.get("body_offset", Vector2.ZERO),
        "collision_mask": int(settings.get("collision_mask", 1)),
        "ground_speed": maxf(1.0, settings.get("ground_speed", 115.5)),
        "air_speed": maxf(0.0, settings.get("air_speed", settings.get("ground_speed", 115.5))),
        "gravity": maxf(1.0, settings.get("gravity", 1400.0)),
        "jump_impulse": minf(0.0, settings.get("jump_impulse", -sqrt(2.0 * 1400.0 * 140.0))),
        "floor_max_angle": float(settings.get("floor_max_angle", deg_to_rad(50.0))),
        "floor_snap_length": maxf(0.0, settings.get("floor_snap_length", 8.0)),
        "can_jump": bool(settings.get("can_jump", true)),
        "can_fall": bool(settings.get("can_fall", true)),
        "can_drop": bool(settings.get("can_drop", true)),
        "timestep": 1.0 / float(Engine.physics_ticks_per_second),
    }

func build_geometry(geometry: Dictionary, profile: Dictionary):
    var result := RouteGraph.new()
    var points := sampler.sample_geometry(geometry, profile, STEP_SPACING)
    result.points = points
    for i in points.size():
        result.add_surface_point(i, points[i].position)
    for i in points.size():
        var a: Dictionary = points[i]
        for j in range(i + 1, points.size()):
            var b: Dictionary = points[j]
            if b.position.x - a.position.x > STEP_SPACING + 0.1: break
            var step := walk_step(geometry, profile, a, b)
            if step.is_empty(): continue
            result.add_step(i, j, step, step.duration)
            var reverse := walk_step(geometry, profile, b, a)
            if not reverse.is_empty():
                result.add_step(j, i, reverse, reverse.duration)
    result.mark_walk_components()

    if points.is_empty(): return result
    var time_by_rise: Dictionary = {}
    var maximum_reach: float = profile.air_speed * MAX_FLIGHT_SECONDS + profile.body_size.x
    var walk_slope := tan(float(profile.floor_max_angle))
    var left := 0
    for i in points.size():
        var a: Dictionary = points[i]
        while a.position.x - points[left].position.x > maximum_reach: left += 1
        for j in range(left, points.size()):
            var b: Dictionary = points[j]
            if b.position.x - a.position.x > maximum_reach: break
            var change: Vector2 = b.position - a.position
            # Keep steep shortcuts even when both levels share a distant walk connection.
            if result.walk_components[i] == result.walk_components[j] and absf(change.y) <= maxf(32.0, absf(change.x) * walk_slope + 1.0):
                continue
            var step := {}
            if change.y > 1.0 and a.one_way and absf(change.x) < 0.5 and profile.can_drop:
                step = air_step(geometry, profile, a, b, "drop", time_by_rise)
            if step.is_empty() and change.y > 4.0 and profile.can_fall:
                step = air_step(geometry, profile, a, b, "fall", time_by_rise)
            if step.is_empty() and profile.can_jump:
                step = air_step(geometry, profile, a, b, "jump", time_by_rise)
            if not step.is_empty():
                result.add_step(i, j, step, step.duration + TRANSITION_PENALTY)
    return result

func walk_step(geometry: Dictionary, profile: Dictionary, a: Dictionary, b: Dictionary) -> Dictionary:
    var start: Vector2 = a.position
    var finish: Vector2 = b.position
    var distance := absf(finish.x - start.x)
    if distance < 0.01: return {}
    var slope_limit := tan(float(profile.floor_max_angle))
    if absf(finish.y - start.y) > distance * slope_limit + 0.75: return {}
    var trace := PackedVector2Array([start])
    var previous := start
    if is_equal_approx(start.y, finish.y) and not a.slope and not b.slope and a.a.x <= b.b.x and b.a.x <= a.b.x:
        if not sampler.sweep(geometry, profile, start, finish, 0, false, 0.25).is_empty(): return {}
    else:
        var samples := ceili(distance / 5.0)
        var along := {1.0: true}
        for i in range(1, samples): along[float(i) / samples] = true
        for x: float in sampler.walk_breakpoints(geometry, start, finish, profile.body_size):
            along[(x - start.x) / (finish.x - start.x)] = true
        var fractions := along.keys()
        fractions.sort()
        for fraction: float in fractions:
            var nominal := start.lerp(finish, fraction)
            var support := b if fraction == 1.0 else _walk_support(geometry, profile, nominal, previous.y, slope_limit)
            if support.is_empty(): return {}
            var next: Vector2 = support.position
            var limit := absf(next.x - previous.x) * slope_limit + 0.75
            if absf(next.y - previous.y) > limit: return {}
            if not sampler.sweep(geometry, profile, previous, next, 0, false, 0.65).is_empty(): return {}
            if next != finish: trace.append(next)
            previous = next
    trace.append(finish)
    return _step(profile, a, b, "walk", trace, 0.0, 0.0, start.distance_to(finish) / float(profile.ground_speed))

func _walk_support(geometry: Dictionary, profile: Dictionary, nominal: Vector2, previous_y: float, slope_limit: float) -> Dictionary:
    var best := {}
    var best_error := INF
    for candidate: Dictionary in sampler.standing_positions(geometry, profile, nominal.x, previous_y, 5.0 * slope_limit + 1.0, true):
        var error := absf(candidate.position.y - nominal.y)
        if error < best_error:
            best = candidate
            best_error = error
    return best

func air_step(geometry: Dictionary, profile: Dictionary, a: Dictionary, b: Dictionary, kind: String, times: Dictionary = {}, obstacles: Array = [], delay_ticks := 0) -> Dictionary:
    var start: Vector2 = a.position
    var finish: Vector2 = b.position
    var departure := start
    var exempt := 0
    var launch_y: float = profile.jump_impulse if kind == "jump" else 0.0
    var ground_x := 0.0
    if kind == "drop":
        exempt = a.surface_id
    elif kind == "fall":
        if a.slope: return {}
        var sign_x := signf(finish.x - start.x)
        if sign_x == 0.0: return {}
        var edge: float = a.b.x if sign_x > 0.0 else a.a.x
        if absf(edge - start.x) > STEP_SPACING: return {}
        departure.x = edge + (profile.body_size.x * 0.5 + 0.35) * sign_x
        if (finish.x - departure.x) * sign_x <= 0.0: return {}
        ground_x = profile.ground_speed * sign_x
    var height := finish.y - departure.y
    var time_key := Vector2(launch_y, snappedf(height, 0.1))
    if not times.has(time_key):
        times[time_key] = _flight_time(launch_y, float(profile.gravity), height, float(profile.timestep))
    var flight_time: float = times[time_key]
    var dt: float = profile.timestep
    var horizontal_time := flight_time - delay_ticks * dt
    if horizontal_time <= 0.0: return {}
    var launch_x := (finish.x - departure.x) / horizontal_time
    if absf(launch_x) > float(profile.air_speed) + 0.001: return {}
    if kind == "fall" and (not sampler.sweep(geometry, profile, start, departure, 0, false, 0.2, obstacles).is_empty() or absf(ground_x) < 0.001):
        return {}

    var trajectory := PackedVector2Array([departure])
    var speed_y := launch_y
    var apex := 0
    for frame in range(ceili(flight_time / dt) + 3):
        trajectory.append(trajectory[-1] + Vector2(launch_x if frame >= delay_ticks else 0.0, speed_y) * dt)
        if speed_y < 0.0: apex = frame + 1
        speed_y += profile.gravity * dt
    var hit := sampler.trajectory_hit(geometry, profile, trajectory, apex, exempt, obstacles)
    if hit.is_empty() or hit.frame < apex or hit.normal.y > -cos(float(profile.floor_max_angle)) + 0.0001:
        return {}
    var landing := trajectory[hit.frame].lerp(trajectory[hit.frame + 1], hit.time)
    if hit.surface_id != b.surface_id or landing.distance_to(finish) > 4.0:
        return {}
    var trace := trajectory.slice(0, hit.frame + 1)
    if departure != start: trace.insert(0, start)
    trace.append(landing)
    var duration: float = (hit.frame + hit.time) * dt + absf(start.x - departure.x) / profile.ground_speed
    var step := _step(profile, a, b, kind, trace, launch_x, launch_y, duration)
    step.position = landing
    step.departure_x = departure.x
    step.ground_x = ground_x
    if delay_ticks > 0: step.hold_x_for = delay_ticks * dt
    return step

func rise_ticks(profile: Dictionary, height: float) -> int:
    var gravity: float = profile.gravity
    var dt: float = profile.timestep
    var linear: float = profile.jump_impulse - 0.5 * gravity * dt
    var discriminant := linear * linear + 2.0 * gravity * height
    if discriminant < 0.0: return -1
    return ceili((-linear - sqrt(discriminant)) / (gravity * dt))

func _flight_time(launch_y: float, gravity: float, height: float, dt: float) -> float:
    # The controller uses the launch velocity at the first tick, then adds gravity.
    var linear := launch_y - 0.5 * gravity * dt
    var discriminant := linear * linear + 2.0 * gravity * height
    if discriminant <= 0.0: return -1.0
    var estimate := (-linear + sqrt(discriminant)) / gravity
    if estimate <= 0.0 or estimate > MAX_FLIGHT_SECONDS: return -1.0
    var tick := floori(estimate / dt)
    var at_tick := tick * dt
    var current_y := at_tick * (linear + gravity * 0.5 * at_tick)
    var speed_y := launch_y + tick * gravity * dt
    if speed_y <= 0.0: return -1.0
    return at_tick + (height - current_y) / speed_y

func _step(profile: Dictionary, a: Dictionary, b: Dictionary, kind: String, trace: PackedVector2Array, launch_x: float, launch_y: float, duration: float) -> Dictionary:
    var bounds := sampler.body_bounds(trace[0], trace[0], profile.body_size)
    for foot in trace:
        bounds = bounds.merge(sampler.body_bounds(foot, foot, profile.body_size))
    return {
        "kind": kind, "start": a.position, "position": b.position,
        "from_support": a.surface, "to_support": b.surface,
        "launch_x": launch_x, "launch_y": launch_y, "duration": duration,
        "trace": trace, "bounds": bounds, "surface_normal": b.normal,
    }
