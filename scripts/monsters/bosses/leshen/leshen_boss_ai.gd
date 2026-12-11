extends Node

const PERCEPTION := preload("res://scripts/monsters/bosses/leshen/leshen_boss_perception.gd")
const TARGETING := preload("res://scripts/monster_targeting.gd")
const ROOT_TRIGGER_RADIUS := 176.0
const ROOT_TRIGGER_OFFSET := Vector2(0, -128)
const WARNING_DURATION := 0.3
const WARNING_PEAKS := 9.0
const WARNING_STRENGTH := 0.50
const FACING_DEADZONE := 12.0
var boss: CharacterBody2D
var target: Node
var enabled := false
var encountered := false
var scream_timer := 30.0
var phase := 1
var claw_cd := 0.0
var thorn_cd := 0.0
var root_cd := 0.0
var charge_cd := 0.0
var idle_tick := 1.0
var idle_scream := false
var encounter_scream_pending := false
var encounter_scream_active := false
var roaming := false
var roam_destination := Vector2.ZERO
var roam_time := 1.0
var recovery := 0.0
var warning := 0.0
var pending := ""
var stage := ""
var charge_remaining := 0.0
var previous_action := ""
var last_seen := Vector2.ZERO
var memory := 0.0
var search_used := false
var search_active := false
var search_destination := Vector2.ZERO
var routes
var navigator: Node
var pursuit_points: Array[Vector2] = []
var route: Array[Dictionary] = []
var route_timer := 0.0
var progress_origin := Vector2.ZERO
var progress_time := 0.0
var jump_retry := 0.0
var firewall_retry := 0.0
var drop_platform: PhysicsBody2D
var drop_elapsed := 0.0
var drop_retry := 0.0
var drop_align_platform: PhysicsBody2D
var drop_align_x := 0.0
var drop_align_elapsed := 0.0
var drop_align_requires_lower := true
var drop_align_goal := Vector2.ZERO
var warning_material: ShaderMaterial
var prior_material: Material

func _ready() -> void:
    process_physics_priority = -10
    warning_material = ShaderMaterial.new()
    warning_material.shader = preload("res://scripts/wolf_warning.gdshader")
    boss.connect("direct_hit", _on_direct_hit)

func setup_navigation(map: RefCounted) -> void:
    if map == null:
        return
    for child in boss.get_children():
        if child is CollisionShape2D:
            navigator = preload("res://scripts/monster_navigator.gd").new()
            navigator.name = "Navigator"
            boss.add_child(navigator)
            navigator.configure(boss, child, map, boss.SPEED, boss.SPEED, boss.GRAVITY, boss.JUMP_SPEED)
            boss.defeated.connect(navigator.cancel_route)
            return

func _has_generated_navigation() -> bool:
    return is_instance_valid(navigator)

func _target_committed() -> bool:
    return warning > 0.0 or charge_remaining > 0.0 or not stage.is_empty() or (not boss.action.is_empty() and not idle_scream)

func _assign_target(actor: Node) -> void:
    if target == actor and boss.target == actor:
        return
    target = actor
    boss.target = actor
    route.clear()
    route_timer = 0.0
    progress_time = 0.0
    if is_instance_valid(navigator) and not navigator.committed():
        navigator.cancel_route()

func forget_actor(actor: Node) -> void:
    if target == actor:
        _assign_target(null)
        memory = 0.0
        search_used = false
        search_active = false

func _target_bounds(actor: Node) -> Rect2:
    var collider: CollisionShape2D = actor.collision
    return Rect2(collider.global_position - collider.shape.size * 0.5, collider.shape.size)

func _sees_actor(actor) -> bool:
    return TARGETING.can_detect_actor(actor) and PERCEPTION.overlaps(boss.global_position, boss.facing, _target_bounds(actor)) and PERCEPTION.clear_line(boss, actor.body.global_position + Vector2(0, -30))

func _visible_alternative() -> Node:
    var best: Node
    var best_distance := INF
    for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
        if actor == target or not _sees_actor(actor):
            continue
        var distance := boss.global_position.distance_squared_to(actor.body.global_position)
        if distance < best_distance or (distance == best_distance and TARGETING.target_order(actor) < TARGETING.target_order(best)):
            best = actor
            best_distance = distance
    return best

func _on_direct_hit(attacker: Node) -> void:
    if not enabled or not is_instance_valid(boss) or not boss.alive: return
    if not is_instance_valid(attacker) or not attacker.is_in_group("wolf_target_actors") or not TARGETING.can_detect_actor(attacker): return
    if _target_committed() and attacker != target: return
    if memory <= 0.0 and not encounter_scream_active:
        encounter_scream_pending = true
    if not encountered:
        encountered = true
        scream_timer = 60.0 if phase == 2 else 30.0
    _assign_target(attacker)
    last_seen = attacker.body.global_position
    memory = 10.0
    search_used = false
    search_active = false
    if roaming: _end_roam()
    if idle_scream and boss.action == "ground_scream":
        boss.action = ""
        boss.sprite.play("idle")
        previous_action = ""
    idle_scream = false

func set_enabled(value: bool) -> void:
    enabled = value
    boss.ai_axis = 0.0
    boss.ai_charge = false
    boss.ai_warning = false
    roaming = false
    roam_time = 1.0
    route.clear()
    route_timer = 0.0
    progress_time = 0.0
    drop_retry = 0.0
    drop_align_platform = null
    drop_align_elapsed = 0.0
    firewall_retry = 0.0
    search_used = false
    search_active = false
    if not value:
        if is_instance_valid(navigator): navigator.cancel_route()
        encounter_scream_pending = false
        encounter_scream_active = false
        if is_instance_valid(drop_platform): boss.remove_collision_exception_with(drop_platform)
        drop_platform = null
        _clear_warning()
        pending = ""
        stage = ""
        charge_remaining = 0.0

func _clear_warning() -> void:
    if warning > 0.0 and is_instance_valid(boss.sprite): boss.sprite.material = prior_material
    warning = 0.0

func _physics_process(delta: float) -> void:
    if not enabled or not is_instance_valid(boss) or not boss.alive: return
    if boss.statuses and not boss.statuses.can_attack():
        boss.ai_axis = 0.0
        boss.ai_jump = false
        return
    boss.ai_axis = 0.0
    boss.ai_charge = false
    jump_retry = maxf(0.0, jump_retry - delta)
    firewall_retry = maxf(0.0, firewall_retry - delta)
    drop_retry = maxf(0.0, drop_retry - delta)
    if is_instance_valid(drop_platform):
        drop_elapsed += delta
        var changed_platform := false
        if boss.is_on_floor():
            for i in range(boss.get_slide_collision_count()):
                var support = boss.get_slide_collision(i).get_collider()
                if support is PhysicsBody2D and support != drop_platform and support.is_in_group("qa_drop_platform"):
                    changed_platform = true
                    break
        if changed_platform or (drop_elapsed > 0.15 and boss.global_position.y > drop_platform.global_position.y + 16.0 and boss.is_on_floor()):
            boss.remove_collision_exception_with(drop_platform)
            drop_platform = null
    for key in ["claw_cd", "thorn_cd", "root_cd", "charge_cd"]:
        set(key, maxf(0.0, get(key) - delta))
    var airborne_scream: bool = boss.action in ["scream_rise", "scream_loop", "scream_descent"]
    var visible := not airborne_scream and _sees_actor(target)
    if not visible and not airborne_scream and not _target_committed() and (not is_instance_valid(navigator) or not navigator.committed()):
        if not TARGETING.can_remember_actor(target):
            _assign_target(null)
            memory = 0.0
        var replacement := _visible_alternative()
        if is_instance_valid(replacement):
            _assign_target(replacement)
            visible = true
    var bounds := _target_bounds(target) if visible else Rect2()
    if visible:
        if memory <= 0.0 and not encounter_scream_active:
            encounter_scream_pending = true
        if roaming: _end_roam()
        if idle_scream and boss.action == "ground_scream":
            boss.action = ""
            boss.sprite.play("idle")
            previous_action = ""
        idle_scream = false
        if not encountered:
            encountered = true
            scream_timer = 60.0 if phase == 2 else 30.0
        last_seen = target.body.global_position
        memory = 10.0
        search_used = false
        search_active = false
    else: memory = maxf(0.0, memory - delta) if TARGETING.can_remember_actor(target) else 0.0
    if encountered and not airborne_scream: scream_timer = maxf(0.0, scream_timer - delta)
    if charge_remaining > 0.0: charge_remaining = maxf(0.0, charge_remaining - delta)
    if warning > 0.0:
        warning = maxf(0.0, warning - delta)
        warning_material.set_shader_parameter("strength", WARNING_STRENGTH * absf(sin(warning * PI * WARNING_PEAKS / WARNING_DURATION)))
        if warning <= 0.0:
            boss.sprite.material = prior_material
            boss.ai_warning = false
            if pending == "charge":
                charge_remaining = 4.0
                route.clear()
                progress_time = 0.0
                charge_cd = 14.0
                pending = ""
            else:
                boss._start(pending)
                pending = ""
        return
    if not boss.action.is_empty():
        previous_action = boss.action
        return
    if not previous_action.is_empty():
        if previous_action in ["claw", "throw", "root"] and charge_remaining <= 0:
            recovery = 0.6
        match previous_action:
            "claw":
                if phase == 1:
                    claw_cd = 3.0
                    thorn_cd = 5.0
                else:
                    claw_cd = maxf(claw_cd, 2.0)
                    thorn_cd = maxf(thorn_cd, 2.0)
            "throw":
                if phase == 1:
                    thorn_cd = 5.0
                else:
                    thorn_cd = maxf(thorn_cd, 2.0)
                    claw_cd = maxf(claw_cd, 1.0)
            "root": root_cd = 12.0
            "ground_scream":
                encounter_scream_active = false
                if not stage.is_empty():
                    _warn(stage)
                    stage = ""
                    previous_action = ""
                    return
            "scream_descent": scream_timer = 60.0 if phase == 2 else 30.0
        previous_action = ""
    if boss.health <= boss.max_health * 0.5 and phase == 1 and stage.is_empty() and charge_remaining <= 0:
        phase = 2
        if encountered: scream_timer = 60.0
    if recovery > 0.0:
        recovery = maxf(0.0, recovery - delta)
        return
    if roaming:
        roam_time -= delta
        if roam_time <= 0.0: _end_roam()
    if is_instance_valid(navigator) and navigator.committed():
        boss.ai_axis = navigator.air_command(delta, boss.statuses.movement_multiplier()) / boss.SPEED
        return
    if not boss.is_on_floor():
        # Do not reverse in midair, but stop once momentum carries us past the target.
        boss.ai_charge = charge_remaining > 0.0
        boss.ai_axis = boss.ai_air_axis
        if encounter_scream_pending: boss.ai_axis = 0.0
        if not visible and memory <= 0.0 and not roaming: boss.ai_axis = 0.0
        if (visible or memory > 0.0) and (last_seen.x - boss.global_position.x) * boss.ai_axis < 0.0:
            boss.ai_axis = 0.0
        return
    if encounter_scream_pending:
        encounter_scream_pending = false
        encounter_scream_active = true
        _face_known_position(last_seen.x)
        boss._start("ground_scream")
        return
    if is_instance_valid(drop_align_platform):
        drop_align_elapsed += delta
        if memory <= 0.0 or (drop_align_requires_lower and last_seen.y <= boss.global_position.y + 70.0) or last_seen.distance_to(drop_align_goal) > 192.0 or drop_align_elapsed > 1.5:
            drop_align_platform = null
            drop_retry = 0.75
        elif _try_platform_drop(delta):
            return
        else:
            drop_align_platform = null
    if visible and scream_timer <= 0.0 and charge_remaining <= 0:
        boss._start("scream_rise")
        return
    if not visible:
        if charge_remaining <= 0.0 and _follow_wave_pursuit(delta):
            return
        if memory > 0.0:
            if roaming: _end_roam()
            _face_known_position(last_seen.x)
            _search_last_seen(delta)
        else:
            search_used = false
            search_active = false
            _roam(delta)
        return
    var dx: float = target.body.global_position.x - boss.global_position.x
    _face_known_position(target.body.global_position.x)
    var distance := absf(dx)
    var near: bool = distance <= 127.5 + target.collision.shape.size.x * 0.5 and absf(target.body.global_position.y - boss.global_position.y) < 110.0
    var claw_ready := claw_cd <= 0.0
    if charge_remaining > 0:
        if near and claw_ready and boss._claw_hits_target():
            _warn("claw")
            return
    else:
        if phase == 2 and _root_trigger_overlaps(boss.global_position, bounds) and root_cd <= 0:
            stage = "root"
            boss._start("ground_scream")
            return
        if phase == 2 and charge_cd <= 0:
            stage = "charge"
            boss._start("ground_scream")
            return
        if distance <= 640 and thorn_cd <= 0.0:
            _warn("throw")
            return
        if near and claw_ready and boss._claw_hits_target():
            _warn("claw")
            return
    if near and boss._claw_hits_target(): return
    _pursue(target.body.global_position, delta, charge_remaining > 0, true)

func _warn(next: String) -> void:
    boss.ai_warning = true
    pending = next
    prior_material = boss.sprite.material
    boss.sprite.material = warning_material
    warning = WARNING_DURATION

func _face_known_position(x: float) -> void:
    var difference := x - boss.global_position.x
    if absf(difference) <= FACING_DEADZONE: return
    var side := signf(difference)
    if side == boss.facing: return
    boss.facing = int(side)
    boss.sprite.flip_h = side < 0.0
    boss._update_damage_area()

static func _root_trigger_overlaps(origin: Vector2, bounds: Rect2) -> bool:
    var center := origin + ROOT_TRIGGER_OFFSET
    var nearest := Vector2(clampf(center.x, bounds.position.x, bounds.end.x), clampf(center.y, bounds.position.y, bounds.end.y))
    return center.distance_squared_to(nearest) <= ROOT_TRIGGER_RADIUS * ROOT_TRIGGER_RADIUS

func _search_last_seen(delta: float) -> void:
    if search_active:
        if boss.global_position.distance_to(search_destination) <= 40.0:
            search_active = false
            boss.ai_axis = 0.0
            return
        _pursue(search_destination, delta, charge_remaining > 0.0, true)
        return
    if boss.global_position.distance_to(last_seen) > 45.0:
        _pursue(last_seen, delta, charge_remaining > 0.0, true)
        return
    if search_used or (routes == null and not _has_generated_navigation()):
        boss.ai_axis = 0.0
        return
    search_used = true
    var direction := signf(last_seen.x - boss.global_position.x)
    if direction == 0.0: direction = float(boss.facing)
    var nearest := INF
    for point in _route_points(192.0 + 45.0):
        var forward: float = (point.x - last_seen.x) * direction
        if forward < 55.0 or forward > 192.0 or absf(point.y - last_seen.y) > 64.0: continue
        if forward < nearest:
            nearest = forward
            search_destination = point
    if is_finite(nearest):
        search_active = true
        route.clear()
        route_timer = 0.0
        _pursue(search_destination, delta, charge_remaining > 0.0, true)
    else:
        boss.ai_axis = 0.0

func _end_roam() -> void:
    roaming = false
    drop_align_platform = null
    drop_align_elapsed = 0.0
    roam_time = randf_range(1.0, 3.0)
    route.clear()
    route_timer = 0.0
    progress_time = 0.0

func _follow_wave_pursuit(delta: float) -> bool:
    var goal: Vector2 = (navigator.pursuit_destination(pursuit_points, delta) if _has_generated_navigation()
        else TARGETING.nearest_pursuit_point(pursuit_points, boss.global_position))
    if not goal.is_finite():
        return false
    if roaming: _end_roam()
    _face_known_position(goal.x)
    _pursue(goal, delta, false)
    return true

func _roam(delta: float) -> void:
    if roaming:
        if boss.global_position.distance_to(roam_destination) < 45.0:
            _end_roam()
        else:
            _pursue(roam_destination, delta, false)
            if not _has_generated_navigation(): boss.ai_axis *= 0.6
            if boss.ai_axis != 0.0:
                boss.facing = int(signf(boss.ai_axis))
                boss.sprite.flip_h = boss.facing < 0
                boss._update_damage_area()
            return
    idle_tick -= delta
    if idle_tick <= 0.0:
        idle_tick = 1.0
        if randf() < 0.02:
            idle_scream = true
            boss._start("ground_scream")
            return
    roam_time -= delta
    if roam_time > 0.0: return
    var candidates: Array[Vector2] = []
    for point in _route_points(3.0 * 128.0):
        if boss.global_position.distance_to(point) >= 55.0: candidates.append(point)
    if candidates.is_empty():
        roam_time = randf_range(1.0, 3.0)
        return
    roam_destination = candidates.pick_random()
    route.clear()
    route_timer = 0.0
    progress_time = 0.0
    roam_time = 8.0
    roaming = true

func _route_points(radius: float) -> Array:
    if _has_generated_navigation():
        return navigator.roam_points(radius)
    var points: Array[Vector2] = []
    if routes != null:
        for id in routes.graph.get_point_ids():
            var point: Vector2 = routes.graph.get_point_position(id)
            if boss.global_position.distance_to(point) <= radius and not routes.find_route(boss.global_position, point).is_empty():
                points.append(point)
    return points

func _pursue(destination: Vector2, delta: float, charging: bool, prefer_direct := false) -> void:
    if _has_generated_navigation():
        var gait := 1.65 if charging else (0.6 if roaming else 1.0)
        var command: Vector2 = navigator.steer(delta, destination, boss.statuses.movement_multiplier(), gait)
        boss.ai_charge = charging and boss.is_on_floor() and command.y == 0.0
        boss.ai_axis = command.x / (boss.SPEED * (1.65 if boss.ai_charge else 1.0))
        if command.y < 0.0:
            boss.ai_jump = true
        elif command.y > 0.0:
            boss.velocity.y = command.y
        return
    if destination.y > boss.global_position.y + 70.0 and boss.is_on_floor() and not is_instance_valid(drop_platform):
        if _try_platform_drop(delta): return
    if _firewall_ahead(destination, charging): return
    if charging and absf(destination.y - boss.global_position.y) < 70.0:
        # Charge follows the current known target, not stale route waypoints.
        var direction := signf(destination.x - boss.global_position.x)
        boss.ai_axis = direction
        boss.ai_charge = true
        if direction != 0.0 and boss.is_on_floor() and jump_retry <= 0.0:
            var space := boss.get_world_2d().direct_space_state
            var obstacle_ray := PhysicsRayQueryParameters2D.create(boss.global_position + Vector2(0, -45), boss.global_position + Vector2(direction * 70, -45), 1, [boss.get_rid()])
            var obstacle := space.intersect_ray(obstacle_ray)
            var ahead_ray := PhysicsRayQueryParameters2D.create(boss.global_position + Vector2(direction * 62, -5), boss.global_position + Vector2(direction * 62, 165), 1, [boss.get_rid()])
            var ahead := space.intersect_ray(ahead_ray)
            var landing_ray := PhysicsRayQueryParameters2D.create(boss.global_position + Vector2(direction * 180, -5), boss.global_position + Vector2(direction * 180, 165), 1, [boss.get_rid()])
            var landing := space.intersect_ray(landing_ray)
            var head_ray := PhysicsRayQueryParameters2D.create(boss.global_position + Vector2(0, -240), boss.global_position + Vector2(direction * 70, -240), 1, [boss.get_rid()])
            var blocked: bool = not obstacle.is_empty() and not obstacle.collider.is_in_group("qa_drop_platform")
            var gap: bool = ahead.is_empty() and not landing.is_empty()
            if (blocked or gap) and space.intersect_ray(head_ray).is_empty():
                boss.ai_jump = true
                jump_retry = 1.2
            elif ahead.is_empty() and landing.is_empty():
                boss.ai_axis = 0.0
        return
    var same_level := absf(destination.y - boss.global_position.y) < 64.0
    var direction := signf(destination.x - boss.global_position.x)
    if prefer_direct and same_level and direction != 0.0 and _safe_ground_ahead(direction):
        route.clear()
        route_timer = 0.0
        progress_time = 0.0
        boss.ai_axis = direction
        boss.ai_charge = charging
        _jump_at_wall(direction)
        return
    if progress_time <= 0.0: progress_origin = boss.global_position
    progress_time += delta
    if boss.global_position.distance_to(progress_origin) >= 12.0:
        progress_origin = boss.global_position
        progress_time = 0.0
    elif progress_time >= 0.7:
        progress_time = 0.0
        route.clear()
        route_timer = 0.0
    # Nearby targets on the same level do not need grid waypoints behind the boss.
    if not prefer_direct and same_level and absf(destination.x - boss.global_position.x) < 192.0:
        boss.ai_axis = signf(destination.x - boss.global_position.x)
        boss.ai_charge = charging
        _jump_at_wall(boss.ai_axis)
        return
    var next := destination
    route_timer -= delta
    if routes != null and route_timer <= 0:
        route = routes.find_route(boss.global_position, destination)
        route_timer = 0.6
    while not route.is_empty() and boss.global_position.distance_to(route[0].position) < 40:
        route.pop_front()
    if route.is_empty() and prefer_direct and same_level and direction != 0.0 and not _safe_ground_ahead(direction):
        boss.ai_axis = 0.0
        return
    if not route.is_empty():
        var step: Dictionary = route[0]
        next = step.position
        if step.kind == "drop" and absf(next.x - boss.global_position.x) < 30.0 and next.y > boss.global_position.y + 70.0 and boss.is_on_floor() and not is_instance_valid(drop_platform):
            if _try_platform_drop(delta, false): return
        if step.kind == "jump" and boss.is_on_floor() and jump_retry <= 0 and absf(next.x - boss.global_position.x) <= 50.0 and not boss.test_move(boss.global_transform, Vector2(0, -8)) and _jump_head_clear(signf(next.x - boss.global_position.x)):
            boss.ai_jump = true
            jump_retry = 1.2
    boss.ai_axis = signf(next.x - boss.global_position.x)
    boss.ai_charge = charging
    _jump_at_wall(boss.ai_axis)

func _firewall_ahead(destination: Vector2, charging: bool) -> bool:
    if not boss.is_on_floor(): return false
    var direction := signf(destination.x - boss.global_position.x)
    if direction == 0.0: return false
    var collider: CollisionShape2D
    for child in boss.get_children():
        if child is CollisionShape2D and child.shape is RectangleShape2D:
            collider = child
            break
    if collider == null: return false
    var body_half: float = collider.shape.size.x * absf(collider.global_scale.x) * 0.5
    for barrier in get_tree().get_nodes_in_group("fire_test_barriers"):
        if not is_instance_valid(barrier) or barrier.is_queued_for_deletion() or barrier.get_child_count() == 0: continue
        var wall_shape = barrier.get_child(0) as CollisionShape2D
        if wall_shape == null or not wall_shape.shape is RectangleShape2D: continue
        var ahead: float = (barrier.global_position.x - boss.global_position.x) * direction
        var wall_half: float = wall_shape.shape.size.x * absf(wall_shape.global_scale.x) * 0.5
        if ahead < 0.0 or ahead > body_half + wall_half + 3.0: continue
        if (destination.x - barrier.global_position.x) * direction < 0.0: continue
        if absf(barrier.global_position.y - boss.global_position.y) > 35.0: continue
        boss.ai_axis = 0.0
        boss.ai_charge = false
        if jump_retry > 0.0 or firewall_retry > 0.0: return true
        var speed: float = boss.SPEED * (0.6 if roaming else 1.0)
        if not _firewall_jump_clear(collider, wall_shape, direction, speed):
            firewall_retry = 0.25
            return true
        boss.ai_axis = direction
        boss.ai_charge = charging
        boss.ai_jump = true
        jump_retry = 1.2
        return true
    return false

func _firewall_jump_clear(collider: CollisionShape2D, wall_shape: CollisionShape2D, direction: float, speed: float) -> bool:
    var height: float = boss.global_position.y - (wall_shape.global_position.y - wall_shape.shape.size.y * absf(wall_shape.global_scale.y) * 0.5) + 2.0
    var launch: float = -boss.JUMP_SPEED
    var gravity: float = boss.GRAVITY
    var discriminant := launch * launch - 2.0 * gravity * height
    if discriminant <= 0.0 or speed <= 0.0: return false
    var clear_time := (launch - sqrt(discriminant)) / gravity
    var crossing: float = collider.shape.size.x * absf(collider.global_scale.x) + wall_shape.shape.size.x * absf(wall_shape.global_scale.x) + 4.0
    var end_time := clear_time + crossing / speed
    if end_time >= 2.0 * launch / gravity: return false
    var shape := RectangleShape2D.new()
    shape.size = (collider.shape as RectangleShape2D).size * collider.global_scale.abs() - Vector2.ONE
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = shape
    query.collision_mask = 1 | 32
    var exclusions: Array[RID] = [boss.get_rid()]
    for platform in get_tree().get_nodes_in_group("qa_drop_platform"):
        if platform is CollisionObject2D: exclusions.append(platform.get_rid())
    query.exclude = exclusions
    var samples := ceili(end_time / 0.025)
    for i in range(1, samples + 1):
        var t := minf(float(i) * 0.025, end_time)
        var foot := boss.global_position + Vector2(direction * speed * maxf(0.0, t - clear_time), -launch * t + 0.5 * gravity * t * t)
        query.transform = Transform2D(0.0, foot + collider.position * boss.global_scale)
        if not boss.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(): return false
    return true

func _safe_ground_ahead(direction: float) -> bool:
    if boss.is_on_wall() and boss.get_wall_normal().x * direction < 0.0: return _jump_head_clear(direction)
    var start := boss.global_position + Vector2(direction * 50.0, -8.0)
    var query := PhysicsRayQueryParameters2D.create(start, start + Vector2(0, 160.0), 1, [boss.get_rid()])
    return not boss.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _try_platform_drop(delta: float, requires_lower := true) -> bool:
    if drop_retry > 0.0: return false
    var body_shape: RectangleShape2D
    for child in boss.get_children():
        if child is CollisionShape2D and child.shape is RectangleShape2D:
            body_shape = child.shape
            break
    if body_shape == null: return false
    var half_width := body_shape.size.x * absf(boss.global_scale.x) * 0.5 + 1.0
    var found_platform := false
    var platforms: Array[PhysicsBody2D] = []
    if is_instance_valid(drop_align_platform): platforms.append(drop_align_platform)
    for i in range(boss.get_slide_collision_count()):
        var platform = boss.get_slide_collision(i).get_collider()
        if platform is PhysicsBody2D and platform.is_in_group("qa_drop_platform") and platform not in platforms:
            platforms.append(platform)
    for platform in platforms:
        found_platform = true
        var platform_shape: CollisionShape2D
        for child in platform.get_children():
            if child is CollisionShape2D and child.shape is RectangleShape2D:
                platform_shape = child
                break
        if platform_shape == null: continue
        var platform_half: float = platform_shape.shape.size.x * absf(platform_shape.global_scale.x) * 0.5
        var left := platform_shape.global_position.x - platform_half + half_width + 1.0
        var right := platform_shape.global_position.x + platform_half - half_width - 1.0
        if left > right: continue
        var best_x := INF
        var best_distance := INF
        var choices: Array[float] = []
        if platform == drop_align_platform:
            choices.append(clampf(drop_align_x, left, right))
        else:
            choices.append(clampf(boss.global_position.x, left, right))
            for n in range(33): choices.append(lerpf(left, right, float(n) / 32.0))
            choices.sort_custom(func(a: float, b: float) -> bool: return absf(a - boss.global_position.x) < absf(b - boss.global_position.x))
        for x in choices:
            var query := PhysicsRayQueryParameters2D.create(Vector2(x, boss.global_position.y + 2.0), Vector2(x, boss.global_position.y + 300.0), 1, [platform.get_rid(), boss.get_rid()])
            var landing := boss.get_world_2d().direct_space_state.intersect_ray(query)
            if landing.is_empty(): continue
            var height: float = landing.position.y - boss.global_position.y - 4.0
            if height <= 0.0: continue
            var clearance := RectangleShape2D.new()
            clearance.size = Vector2(half_width * 2.0, height)
            var space_query := PhysicsShapeQueryParameters2D.new()
            space_query.shape = clearance
            space_query.transform = Transform2D(0.0, Vector2(x, boss.global_position.y + 2.0 + height * 0.5))
            space_query.collision_mask = 1
            space_query.exclude = [platform.get_rid(), boss.get_rid()]
            if not boss.get_world_2d().direct_space_state.intersect_shape(space_query, 1).is_empty(): continue
            best_distance = absf(x - boss.global_position.x)
            best_x = x
            break
        if not is_finite(best_x): continue
        if best_distance > 1.0:
            if not roaming and memory > 0.0 and platform != drop_align_platform:
                drop_align_platform = platform
                drop_align_x = best_x
                drop_align_elapsed = 0.0
                drop_align_requires_lower = requires_lower
                drop_align_goal = last_seen
            boss.ai_axis = signf(best_x - boss.global_position.x) * minf(0.6, best_distance / (boss.SPEED * delta))
            boss.ai_charge = false
            return true
        drop_platform = platform
        drop_align_platform = null
        drop_align_elapsed = 0.0
        drop_elapsed = 0.0
        route.clear()
        route_timer = 0.0
        progress_time = 0.0
        boss.add_collision_exception_with(platform)
        boss.velocity.y = 35.0
        boss.ai_axis = 0.0
        return true
    if found_platform: drop_retry = 0.75
    return false

func _jump_at_wall(direction: float) -> void:
    if direction == 0.0 or not boss.is_on_floor() or not boss.is_on_wall() or jump_retry > 0.0: return
    if boss.get_wall_normal().x * direction >= 0.0: return
    if _jump_head_clear(direction):
        boss.ai_jump = true
        jump_retry = 1.2

func _jump_head_clear(direction: float) -> bool:
    var head_ray := PhysicsRayQueryParameters2D.create(boss.global_position + Vector2(0, -240), boss.global_position + Vector2(direction * 70, -240), 1, [boss.get_rid()])
    return boss.get_world_2d().direct_space_state.intersect_ray(head_ray).is_empty()
