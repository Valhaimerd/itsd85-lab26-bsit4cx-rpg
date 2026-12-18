extends CharacterBody2D

signal defeated

const CELL := 128.0
const DETECTION_RADIUS := 6.0 * CELL
const CONTACT_MEMORY_SECONDS := 10.0
const LOST_SIGHT_GRACE := 0.75
const TARGET_SCAN_INTERVAL := 0.2
const TARGET_HOLD := 1.0
const TARGET_SWITCH_MARGIN := 0.25
const THREAT_HALF_LIFE := 3.0
const ROAM_BIAS := 0.35
const JUMP_HEIGHT := 140.0
const FOREST_CATALOG = preload("res://scripts/forest_monster_catalog.gd")
const TARGETING := preload("res://scripts/monster_targeting.gd")
const SPEED := float(FOREST_CATALOG.VITALS.wolf.y)
var target: Node
var target_chosen := false
var target_reason := ""
var target_hold := 0.0
var target_scan := 0.0
var target_blocked_time := 0.0
var spawn_health := 0.0
var aggro_time := 0.0
var threat := {}
var route_rejections := {}
var pursuit_points: Array[Vector2] = []
var sprite: AnimatedSprite2D
const WARNING_SHADER := preload("res://scripts/wolf_warning.gdshader")
const WARNING_DURATION := 0.3
const WARNING_STRENGTH := 0.30
var warning_material: ShaderMaterial
var previous_material: Material
var state := "idle"
var elapsed := 0.0
var cooldown := 0.0
var facing := 1.0
var hit := false
var health := float(FOREST_CATALOG.VITALS.wolf.x)
var alive := true
var knockback_immune := false
var audio: Node
var idle_audio: Node
var routes
var navigator: Node
var route: Array[Dictionary] = []
var route_clock := 0.0
var route_progress_origin := Vector2.ZERO
var route_progress_time := 0.0
var route_stall_pause := 0.0

var route_target := Vector2(INF, INF)
var drop_body: PhysicsBody2D
var jump_retry := 0.0
var jump_direction := 0.0
var move_speed := SPEED
var approach_distance := CELL
var maintain_visible_level := false
var jump_speed := SPEED
var allow_arena_detour := true
var detour_wall: WeakRef
var detour_stage := 0
var detour_side := 0.0
var last_seen := Vector2.ZERO
var has_last_seen := false
var search_time := 0.0
var lost_time := 0.0
var roam_time := 1.0
var roam_destination := Vector2.ZERO
var roaming := false
var statuses: Node
var status_paused_sprite := false
var appearance_locked := false

func is_knockback_immune() -> bool:
    return knockback_immune

func _ready() -> void:
    collision_layer = 0
    collision_mask = 1 | 32
    floor_snap_length = 8.0
    floor_max_angle = deg_to_rad(50.0)
    var shape := RectangleShape2D.new()
    shape.size = Vector2(46, 42)
    var collision := CollisionShape2D.new()
    collision.name = "CollisionShape2D"
    collision.shape = shape
    collision.position = Vector2(0, -21)
    add_child(collision)
    var hurtbox := Area2D.new()
    hurtbox.name = "WolfHurtbox"
    hurtbox.collision_layer = 4
    hurtbox.collision_mask = 0
    hurtbox.monitoring = false
    add_child(hurtbox)
    add_to_group("rogue_test_enemies")
    add_to_group("firewall_physics_blocked")
    var hurt_shape := CollisionShape2D.new()
    hurt_shape.shape = shape
    hurt_shape.position = collision.position
    hurtbox.add_child(hurt_shape)
    sprite = get_node("Sprite")
    statuses = preload("res://scripts/status_controller.gd").new()
    statuses.name = "Statuses"
    if get_script().resource_path == "res://scripts/monster_spider_ai.gd": statuses.immunities["poison"] = true
    add_child(statuses)
    audio = preload("res://scripts/warrior_qa_audio.gd").new()
    audio.manifest_path = "res://docs/forest-monsters-qa-sounds.json"
    add_child(audio)
    idle_audio = preload("res://scripts/monster_idle_audio.gd").new()
    idle_audio.sprite = sprite
    idle_audio.audio = audio
    idle_audio.cue = "0_idle"
    idle_audio.observe_attack_animation = false
    add_child(idle_audio)
    _animation("idle")

func setup_navigation(map: RefCounted) -> void:
    if map == null:
        return
    navigator = preload("res://scripts/monster_navigator.gd").new()
    navigator.name = "Navigator"
    add_child(navigator)
    navigator.configure(self, get_node("CollisionShape2D"), map, move_speed, move_speed,
        1400.0, -sqrt(2.0 * 1400.0 * JUMP_HEIGHT))

func _has_generated_navigation() -> bool:
    return is_instance_valid(navigator)

func _navigation_air(delta: float) -> bool:
    if not is_instance_valid(navigator) or not navigator.committed():
        return false
    velocity.x = navigator.air_command(delta, statuses.movement_multiplier())
    _animation("move")
    _status_move_and_slide()
    return true

func _navigate_body(delta: float, destination: Vector2, gait := 1.0) -> void:
    var command: Vector2 = navigator.steer(delta, destination, statuses.movement_multiplier(), gait)
    velocity.x = command.x
    if command.y != 0.0:
        velocity.y = command.y
    if absf(command.x) > 1.0:
        facing = signf(command.x)
        sprite.flip_h = facing < 0.0
    _animation("move" if not command.is_zero_approx() or navigator.committed() else "idle")

func _animation(clip: String) -> void:
    if sprite.animation != clip or not sprite.is_playing(): sprite.play(clip)
    var factor := 0.85 if clip == "move" else (0.88 if clip == "attack" else (0.80 if clip == "death" else 1.0))
    var y := 395.7 if clip == "move" else (395.4 if clip == "attack" else (392.8 if clip == "death" else 392.0))
    var base := 2.0 * 34.5 / 55.5
    sprite.scale = Vector2.ONE * base * factor
    sprite.position.y = (y - 428.0) * base

func _physics_process(delta: float) -> void:
    if state == "dead":
        velocity.x = 0.0
        velocity.y += 1400.0 * delta
        _status_move_and_slide()
        return
    if _status_blocked(delta): return
    var can_target := _update_perception(delta)
    cooldown = maxf(0.0, cooldown - delta)
    jump_retry = maxf(0.0, jump_retry - delta)
    velocity.y += 1400.0 * delta
    var body_height := ((get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size.y
    if is_instance_valid(drop_body) and global_position.y - body_height > drop_body.global_position.y + 6.0:
        remove_collision_exception_with(drop_body)
        drop_body = null
    var diff: Vector2 = target.body.global_position - global_position if can_target else Vector2.ZERO
    if state == "warning":
        if not alive:
            _end_warning()
            state = "idle"
            velocity.x = 0.0
            _status_move_and_slide()
            return
        elapsed += delta
        velocity.x = 0.0
        _update_warning_pulse()
        _status_move_and_slide()
        if elapsed >= WARNING_DURATION:
            _end_warning()
            state = "attack"
            elapsed = 0.0
            _begin_attack()
        return
    if state == "attack":
        _advance_attack(delta)
        return
    if _navigation_air(delta):
        return
    # Keep horizontal momentum during a jump or fall until landing.
    if not is_on_floor() and not _can_act_airborne():
        if jump_direction != 0.0: velocity.x = jump_direction * jump_speed
        if not route.is_empty():
            var landing: Vector2 = route[0].position
            if route[0].kind == "fall" and absf(landing.x - global_position.x) < 18.0:
                velocity.x = 0.0
        _animation("move")
        _status_move_and_slide()
        return
    jump_direction = 0.0
    var goal: Vector2 = target.body.global_position if can_target else (last_seen if has_last_seen else roam_destination)
    var generated := _has_generated_navigation()
    if detour_wall != null and _run_fire_detour(delta):
        _status_move_and_slide()
        return
    if not generated and not (can_target and maintain_visible_level) and (can_target or has_last_seen or roaming) and _traverse_one_way(goal):
        _status_move_and_slide()
        return
    if not generated and (can_target or has_last_seen or roaming) and _fire_wall_ahead(goal):
        _status_move_and_slide()
        return
    if not generated and not (can_target and maintain_visible_level) and (can_target or has_last_seen) and _jump_obstacle(goal):
        _status_move_and_slide()
        return
    if can_target and absf(diff.x) > 0.01:
        facing = signf(diff.x)
        sprite.flip_h = facing < 0.0
    var player_center: Vector2 = target.collision.global_position if can_target else Vector2.ZERO
    if can_target and _hold_attack_range(diff):
        pass
    elif can_target and _inside_bite_trigger(player_center, facing) and cooldown <= 0.0 and (is_on_floor() or _can_act_airborne()):
        state = "warning"
        elapsed = 0.0
        if absf(diff.x) > 0.01: facing = signf(diff.x)
        hit = false
        velocity.x = 0.0
        _animation("idle")
        previous_material = sprite.material
        warning_material = ShaderMaterial.new()
        warning_material.shader = WARNING_SHADER
        sprite.material = warning_material
    elif can_target and generated and is_on_floor():
        if absf(diff.x) > approach_distance or (not maintain_visible_level and absf(diff.y) >= CELL * 0.65):
            _navigate_body(delta, Vector2(goal.x, global_position.y) if maintain_visible_level else goal)
        else:
            velocity.x = 0.0
            _animation("idle")
    elif can_target and diff.y > 0.0 and absf(diff.x) > approach_distance and is_on_floor() and _ground_ahead(signf(diff.x)):
        facing = signf(diff.x)
        sprite.flip_h = facing < 0
        velocity.x = facing * move_speed
        _animation("move")
    elif can_target and not maintain_visible_level and absf(diff.y) >= CELL * 0.65 and _follow_route(delta, target.body.global_position):
        pass
    elif can_target and absf(diff.x) > approach_distance and is_on_floor() and _ground_ahead(signf(diff.x)):
        facing = signf(diff.x)
        sprite.flip_h = facing < 0
        velocity.x = facing * move_speed
        _animation("move")
    elif not can_target and _follow_wave_pursuit(delta):
        pass
    elif not can_target and has_last_seen:
        if global_position.distance_to(last_seen) > 55.0 and _follow_route(delta, last_seen):
            pass
        elif not generated and absf(last_seen.x - global_position.x) > 55.0 and is_on_floor() and _ground_ahead(signf(last_seen.x - global_position.x)):
            facing = signf(last_seen.x - global_position.x)
            sprite.flip_h = facing < 0
            velocity.x = facing * move_speed
            _animation("move")
        else:
            velocity.x = 0.0
            _animation("idle")
            search_time -= delta
            if search_time > 0.0:
                facing = -1.0 if search_time > 1.5 else 1.0
                sprite.flip_h = facing < 0.0
            else:
                has_last_seen = false
    elif not can_target:
        _roam(delta)
    else:
        velocity.x = 0.0
        _animation("idle")
    _status_move_and_slide()

func _hold_attack_range(_diff: Vector2) -> bool:
    return false

func _can_act_airborne() -> bool:
    return false

func _begin_attack() -> void:
    _animation("attack")
    audio.play_cue("0_attack", self)

func _advance_attack(delta: float) -> void:
    elapsed += delta
    sprite.flip_h = facing < 0
    velocity.x = facing * 5.0 * CELL if elapsed >= 0.2 and elapsed < 0.4 else 0.0
    _status_move_and_slide()
    if elapsed >= 0.2 and elapsed < 0.4 and not hit and can_detect_actor(target):
        if _bite_overlaps_target() and _clear_line(target.collision.global_position):
            hit = true
            if preload("res://scripts/stage_damage.gd").try_hit(target, 8.0, true):
                target.body.velocity.x = facing * 180.0
                _bite_impact()
    if elapsed >= 0.8:
        state = "idle"
        cooldown = 3.0
        idle_audio.attack_finished()
    return

func _update_warning_pulse() -> void:
    var pulse := maxf(0.0, sin(elapsed * TAU * (4.0 / WARNING_DURATION)))
    warning_material.set_shader_parameter("strength", WARNING_STRENGTH * pulse)

func _end_warning() -> void:
    if is_instance_valid(sprite) and sprite.material == warning_material:
        sprite.material = previous_material
    warning_material = null
    previous_material = null

static func can_detect_actor(actor) -> bool:
    return TARGETING.can_detect_actor(actor)


func _sees_actor(actor) -> bool:
    if not can_detect_actor(actor):
        return false
    var actor_position: Vector2 = actor.body.global_position
    return global_position.distance_squared_to(actor_position) <= DETECTION_RADIUS * DETECTION_RADIUS and _clear_line(actor_position + Vector2(0, -30))

func _attack_committed() -> bool:
    return state in ["warning", "attack"]

func _change_target(actor: Node, reason: String) -> void:
    target = actor
    target_chosen = is_instance_valid(actor)
    target_reason = reason
    target_hold = TARGET_HOLD if target_chosen else 0.0
    target_scan = TARGET_SCAN_INTERVAL if target_chosen else 0.0
    target_blocked_time = 0.0
    has_last_seen = false
    lost_time = 0.0
    route.clear()
    route_target = Vector2.INF
    route_clock = 0.0
    route_progress_time = 0.0
    route_stall_pause = 0.0
    detour_wall = null
    detour_stage = 0
    if is_instance_valid(navigator) and not navigator.committed():
        navigator.cancel_route()

func forget_actor(actor: Node) -> void:
    threat.erase(actor.get_instance_id())
    route_rejections.erase(actor.get_instance_id())
    if target == actor:
        _change_target(null, "departed")

func _threat_score(actor: Node) -> float:
    var distance := global_position.distance_to(actor.body.global_position)
    return 1.0 - clampf(distance / DETECTION_RADIUS, 0.0, 1.0) + float(threat.get(actor.get_instance_id(), 0.0))

func _can_shoot_at(_actor: Node) -> bool:
    return false

func _can_engage_challenger(actor: Node) -> bool:
    if _can_shoot_at(actor) or not _has_generated_navigation():
        return true
    var goal: Vector2 = actor.body.global_position
    var result: String = navigator.probe_engagement(goal)
    if result == "no_route":
        route_rejections[actor.get_instance_id()] = [goal, aggro_time + 1.0]
    return result in ["ready", "arrived"]

func _pick_visible_challenger() -> Node:
    var best: Node = null
    var best_score := -INF
    for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
        if actor == target or not _sees_actor(actor):
            continue
        var rejected: Array = route_rejections.get(actor.get_instance_id(), [])
        if not rejected.is_empty() and rejected[1] > aggro_time and actor.body.global_position.distance_to(rejected[0]) < 64.0:
            continue
        var score := _threat_score(actor)
        if best == null or score > best_score or (is_equal_approx(score, best_score) and TARGETING.target_order(actor) < TARGETING.target_order(best)):
            best = actor
            best_score = score
    return best

func _update_perception(delta: float) -> bool:
    aggro_time += delta
    target_hold = maxf(0.0, target_hold - delta)
    target_scan = maxf(0.0, target_scan - delta)
    var decay := pow(0.5, delta / THREAT_HALF_LIFE)
    for id in threat.keys():
        var actor := instance_from_id(id) as Node
        var remaining := float(threat[id]) * decay
        if remaining < 0.01 or not TARGETING.can_remember_actor(actor):
            threat.erase(id)
        else:
            threat[id] = remaining
    var target_visible := _sees_actor(target)
    if _attack_committed():
        if target_visible and target_chosen:
            _remember_contact(target.body.global_position)
        return target_visible
    if target_chosen and not TARGETING.can_remember_actor(target):
        _change_target(null, "unavailable")
    if target_chosen and not target_visible and has_last_seen:
        lost_time += delta
        if lost_time >= CONTACT_MEMORY_SECONDS:
            has_last_seen = false
    var unreachable: bool = (
        target_visible and _has_generated_navigation() and not _can_shoot_at(target)
        and navigator.route_status == "no_route"
        and navigator.requested_goal.distance_to(target.body.global_position) < 80.0
    )
    target_blocked_time = target_blocked_time + delta if unreachable else 0.0
    if is_instance_valid(navigator) and navigator.committed():
        if target_visible and target_chosen:
            _remember_contact(target.body.global_position)
        return target_visible and target_chosen

    if not target_chosen and target_visible:
        # The encounter's seed is a candidate only after passing perception.
        var alternative := _pick_visible_challenger()
        if is_instance_valid(alternative):
            var lead := _threat_score(alternative) - _threat_score(target)
            if lead > 0.0 or (is_zero_approx(lead) and TARGETING.target_order(alternative) < TARGETING.target_order(target)):
                target = alternative
        _change_target(target, "visible")
    elif target_scan <= 0.0:
        if not target_chosen or (not target_visible and not has_last_seen):
            var acquired := _pick_visible_challenger()
            if is_instance_valid(acquired):
                _change_target(acquired, "visible")
                target_visible = true
            elif target_chosen:
                _change_target(null, "lost contact")
        elif target_hold <= 0.0 and (target_visible or lost_time >= LOST_SIGHT_GRACE):
            var challenger := _pick_visible_challenger()
            if is_instance_valid(challenger):
                var blocked := target_blocked_time >= LOST_SIGHT_GRACE
                if (not target_visible or blocked or _threat_score(challenger) > _threat_score(target) + TARGET_SWITCH_MARGIN) and _can_engage_challenger(challenger):
                    _change_target(challenger, "reachable alternative" if blocked or not target_visible else "higher threat")
                    target_visible = true
            if target_blocked_time >= CONTACT_MEMORY_SECONDS:
                route_rejections[target.get_instance_id()] = [target.body.global_position, aggro_time + 3.0]
                _change_target(null, "unreachable")
                target_visible = false
        target_scan = TARGET_SCAN_INTERVAL
    if target_visible and target_chosen:
        _remember_contact(target.body.global_position)
    return target_visible and target_chosen

func _remember_contact(contact_position: Vector2) -> void:
    last_seen = contact_position
    has_last_seen = true
    lost_time = 0.0
    search_time = 3.0
    roaming = false

# Approximate mouth position on the approved attack sheet; mirrored with facing.
func _bite_hitbox() -> Rect2:
    var scale_factor := sprite.global_scale.abs()
    var center := sprite.global_position + Vector2(48.0 * scale_factor.x * facing, 0.0)
    var size := Vector2(30.0, 30.0) * scale_factor
    return Rect2(center - size * 0.5, size)

func _bite_overlaps_target() -> bool:
    if not is_instance_valid(target) or not is_instance_valid(target.collision): return false
    var collider: CollisionShape2D = target.collision
    if collider.disabled or not collider.shape is RectangleShape2D: return false
    var size: Vector2 = collider.shape.size * collider.global_scale.abs()
    return _bite_hitbox().intersects(Rect2(collider.global_position - size * 0.5, size))

func _inside_bite_trigger(player_center: Vector2, direction: float) -> bool:
    return _trigger_overlaps(player_center, direction, -32.0, 128.0, -96.0, 0.0)

func _trigger_overlaps(player_center: Vector2, direction: float, behind: float, ahead: float, top: float, bottom: float) -> bool:
    if not is_instance_valid(target) or not is_instance_valid(target.collision): return false
    var collider: CollisionShape2D = target.collision
    if collider.disabled or not collider.shape is RectangleShape2D: return false
    var size: Vector2 = collider.shape.size * collider.global_scale.abs()
    var player_rect := Rect2(player_center - size * 0.5, size)
    var left := behind if direction > 0.0 else -ahead
    var trigger := Rect2(global_position + Vector2(left, top), Vector2(ahead - behind, bottom - top))
    return trigger.intersects(player_rect, true)

func receive_damage_from(attacker: Node, amount: float) -> bool:
    if not is_instance_valid(attacker) or not attacker.is_in_group("wolf_target_actors") or attacker.mode != "alive":
        return false
    var prior_hp := health
    if not receive_ongoing_test_damage(amount):
        return false
    if alive and can_detect_actor(attacker):
        var id := attacker.get_instance_id()
        var pressure := minf(0.4, 1.5 * (prior_hp - health) / spawn_health)
        threat[id] = minf(1.0, float(threat.get(id, 0.0)) + pressure)
        if not _attack_committed() and (not target_chosen or not TARGETING.can_remember_actor(target)):
            _change_target(attacker, "direct hit")
        if target == attacker and target_chosen:
            _remember_contact(attacker.body.global_position)
    return true

func receive_test_hit(amount: float) -> bool:
    return receive_ongoing_test_damage(amount)


func apply_poison(duration: float) -> void:
    if alive and not appearance_locked and statuses.apply_status("poison", duration):
        preload("res://scripts/monster_received_poison.gd").apply_to(self, duration)

func apply_root(duration: float) -> void:
    if alive and not appearance_locked: statuses.apply_status("root", duration)

func apply_stun(duration: float) -> void:
    if alive and not appearance_locked: statuses.apply_status("stun", duration)

func apply_slow(duration: float, strength := 0.5) -> void:
    if alive and not appearance_locked: statuses.apply_status("slow", duration, null, strength)

func apply_freeze(duration: float) -> void:
    if alive and not appearance_locked: statuses.apply_status("freeze", duration)

func _status_blocked(delta: float) -> bool:
    if statuses and not statuses.can_attack():
        if sprite.is_playing():
            sprite.pause()
            status_paused_sprite = true
        velocity.x = 0.0
        velocity.y += 1400.0 * delta
        move_and_slide()
        return true
    if status_paused_sprite:
        sprite.play()
        status_paused_sprite = false
    return false

func _status_move_and_slide() -> bool:
    if statuses and alive:
        velocity.x *= statuses.movement_multiplier()
        if statuses.has_status("root") and is_on_floor() and velocity.y < 0.0: velocity.y = 0.0
    return move_and_slide()

func receive_ongoing_test_damage(amount: float) -> bool:
    if appearance_locked or amount <= 0.0 or not alive: return false
    if spawn_health <= 0.0:
        spawn_health = health
    health = maxf(0.0, health - amount)
    preload("res://scripts/damage_flash.gd").flash(sprite)
    alive = health > 0.0
    if not alive:
        threat.clear()
        route_rejections.clear()
        _die()
        defeated.emit()
    return true

func _disable_damage_hitbox() -> void:
    if is_instance_valid(navigator):
        navigator.cancel_route()
    var hurtbox := get_node_or_null("WolfHurtbox") as Area2D
    if hurtbox: hurtbox.collision_layer = 0

func _die() -> void:
    _disable_damage_hitbox()
    if state == "dead": return
    if state == "warning": _end_warning()
    state = "dead"
    velocity.x = 0.0
    jump_direction = 0.0
    if is_instance_valid(drop_body):
        remove_collision_exception_with(drop_body)
        drop_body = null
    idle_audio.set_process(false)
    if is_instance_valid(idle_audio.idle_player): idle_audio.idle_player.stop()
    _animation("death")
    audio.play_cue("0_death", self)

# Bound retries when a route is physically blocked, instead of oscillating.
func _follow_route(delta: float, destination: Vector2) -> bool:
    if _has_generated_navigation():
        _navigate_body(delta, destination, 0.6 if roaming else 1.0)
        return navigator.route_status in ["pending", "ready"] or navigator.committed()
    if route_stall_pause > 0.0:
        route_stall_pause = maxf(0.0, route_stall_pause - delta)
        velocity.x = 0.0
        _animation("idle")
        return true
    var following := _follow_route_unchecked(delta, destination)
    if not following or not is_on_floor() or absf(velocity.x) < 1.0:
        route_progress_time = 0.0
        route_progress_origin = global_position
        return following
    if route_progress_time == 0.0: route_progress_origin = global_position
    route_progress_time += delta
    if global_position.distance_to(route_progress_origin) >= 12.0:
        route_progress_time = 0.0
        route_progress_origin = global_position
    elif route_progress_time >= 0.8:
        route.clear()
        route_target = Vector2(INF, INF)
        route_clock = 0.0
        route_progress_time = 0.0
        route_stall_pause = 0.75
        velocity.x = 0.0
        _animation("idle")
    return following

func _follow_route_unchecked(delta: float, destination: Vector2) -> bool:
    if routes == null: return false
    if not is_on_floor(): return true
    route_clock -= delta
    if destination.distance_to(route_target) > CELL * 0.75 or (route.is_empty() and route_clock <= 0.0):
        route = routes.find_route(global_position, destination)
        route_target = destination
        route_clock = 0.6
    while not route.is_empty():
        var step_position: Vector2 = route[0].position
        if absf(step_position.x - global_position.x) > 40.0 or absf(step_position.y - global_position.y) > 32.0: break
        route.pop_front()
    if route.is_empty(): return false
    var step: Dictionary = route[0]
    var waypoint: Vector2 = step.position
    if step.kind == "jump" and _jump_obstacle(waypoint):
        return true
    if step.kind == "drop":
        for i in range(get_slide_collision_count()):
            var floor_body = get_slide_collision(i).get_collider()
            if floor_body is PhysicsBody2D and floor_body.is_in_group("qa_drop_platform"):
                drop_body = floor_body
                add_collision_exception_with(drop_body)
                velocity.y = 35.0
                velocity.x = 0.0
                return true
    if step.kind == "jump" and jump_retry <= 0.0 and absf(waypoint.x - global_position.x) < 50.0 and not _solid_above():
        velocity.y = -sqrt(2.0 * 1400.0 * JUMP_HEIGHT)
        velocity.x = 0.0
        jump_retry = 1.0
        return true
    var direction := signf(waypoint.x - global_position.x)
    if direction != 0.0 and _ground_ahead(direction):
        facing = direction
        sprite.flip_h = facing < 0
        velocity.x = direction * move_speed
        _animation("move")
        return true
    return false

func _clear_line(point: Vector2) -> bool:
    var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -30), point, 1)
    var excluded: Array[RID] = []
    for i in range(16):
        ray.exclude = excluded
        var result := get_world_2d().direct_space_state.intersect_ray(ray)
        if result.is_empty(): return true
        if not result.collider.is_in_group("qa_drop_platform"): return false
        excluded.append(result.rid)
    return false

# Physics-driven vertical transition usable on any collision map.
func _traverse_one_way(destination: Vector2) -> bool:
    if not is_on_floor() or absf(destination.x - global_position.x) > CELL * 1.5: return false
    var space := get_world_2d().direct_space_state
    if destination.y > global_position.y + 70.0:
        for i in range(get_slide_collision_count()):
            var floor_body = get_slide_collision(i).get_collider()
            if not floor_body is PhysicsBody2D or not floor_body.is_in_group("qa_drop_platform"): continue
            var floor_ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 5), global_position + Vector2(0, 210), 1, [floor_body.get_rid(), get_rid()])
            var landing := space.intersect_ray(floor_ray)
            if landing.is_empty() or absf(landing.position.y - destination.y) > 80.0: return false
            drop_body = floor_body
            add_collision_exception_with(drop_body)
            velocity.x = 0.0
            velocity.y = 35.0
            _animation("move")
            return true
    if destination.y < global_position.y - 70.0 and jump_retry <= 0.0:
        var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -44), global_position + Vector2(0, -150), 1, [get_rid()])
        var overhead := space.intersect_ray(ray)
        if overhead.is_empty():
            for platform in get_tree().get_nodes_in_group("qa_drop_platform"):
                var collider: CollisionShape2D = null
                for child in platform.get_children():
                    if child is CollisionShape2D:
                        collider = child
                        break
                if collider == null or not collider.shape is RectangleShape2D: continue
                var half: Vector2 = collider.shape.size * platform.global_scale.abs() * 0.5
                var top: float = collider.global_position.y - half.y
                var left: float = collider.global_position.x - half.x
                var right: float = collider.global_position.x + half.x
                # A far overhead platform needs a route through another surface.
                if global_position.y - top > JUMP_HEIGHT: continue
                if absf(top - destination.y) > 45.0 or destination.x < left - 30 or destination.x > right + 30: continue
                var launch_x := clampf(destination.x, left + 30.0, right - 30.0)
                var direction := signf(launch_x - global_position.x)
                if direction != 0 and _ground_ahead(direction):
                    facing = direction
                    sprite.flip_h = facing < 0
                    velocity.x = direction * move_speed
                    _animation("move")
                    return true
            return false
        if not overhead.collider.is_in_group("qa_drop_platform"): return false
        if absf(overhead.position.y - destination.y) > 80.0: return false
        jump_direction = signf(destination.x - global_position.x) if absf(destination.x - global_position.x) > 32 else 0.0
        jump_speed = move_speed
        velocity.x = jump_direction * move_speed
        velocity.y = -sqrt(2.0 * 1400.0 * JUMP_HEIGHT)
        jump_retry = 1.0
        _animation("move")
        return true
    return false

func _fire_wall_ahead(destination: Vector2) -> bool:
    var direction := signf(destination.x - global_position.x)
    if direction == 0.0: return false
    var body_shape := (get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
    for barrier in get_tree().get_nodes_in_group("fire_test_barriers"):
        if not is_instance_valid(barrier) or barrier.is_queued_for_deletion(): continue
        var wall := barrier.get_parent()
        if wall.is_queued_for_deletion(): continue
        var ahead: float = (barrier.global_position.x - global_position.x) * direction
        var wall_shape := (barrier.get_child(0) as CollisionShape2D).shape as RectangleShape2D
        var contact_distance := (body_shape.size.x + wall_shape.size.x) * 0.5 + 2.0
        if ahead < 0.0 or ahead > contact_distance or (destination.x - barrier.global_position.x) * direction < 0.0: continue
        if absf(wall.global_position.y - global_position.y) > 35.0: continue
        if jump_retry > 0.0 or not _fire_jump_clear(direction, move_speed):
            if allow_arena_detour and not _fire_jump_clear(direction, move_speed) and barrier.global_position.x > 1152 and barrier.global_position.x < 1536:
                detour_wall = weakref(barrier)
                detour_side = -direction
                detour_stage = 0
                route.clear()
                route_target = Vector2(INF, INF)
            velocity.x = 0.0
            _animation("idle")
            return true
        facing = direction
        sprite.flip_h = facing < 0.0
        jump_direction = direction
        jump_speed = move_speed
        velocity.x = direction * move_speed
        velocity.y = -sqrt(2.0 * 1400.0 * JUMP_HEIGHT)
        jump_retry = 1.0
        _animation("move")
        return true
    return false

func _run_fire_detour(delta: float) -> bool:
    return preload("res://scripts/legacy_wolf_fire_detour.gd").run(self, delta)

func _fire_jump_clear(direction: float, speed: float) -> bool:
    var box := RectangleShape2D.new()
    box.size = Vector2(44, 40)
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = box
    query.collision_mask = 1
    var excluded: Array[RID] = [get_rid()]
    for platform in get_tree().get_nodes_in_group("qa_drop_platform"):
        if platform is CollisionObject2D: excluded.append(platform.get_rid())
    query.exclude = excluded
    var launch := sqrt(2.0 * 1400.0 * JUMP_HEIGHT)
    for i in range(1, 18):
        var t := float(i) * 0.05
        var foot := global_position + Vector2(direction * speed * t, -launch * t + 700.0 * t * t)
        query.transform = Transform2D(0.0, foot + Vector2(0, -21))
        if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(): return false
    return true

func _jump_obstacle(destination: Vector2) -> bool:
    if not is_on_floor() or jump_retry > 0.0 or destination.y >= global_position.y - 40.0:
        return false
    var direction := signf(destination.x - global_position.x)
    if direction == 0.0 or _solid_above(): return false
    var space := get_world_2d().direct_space_state
    var low := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(direction * 25.0, -20), 1)
    var obstruction := space.intersect_ray(low)
    if obstruction.is_empty() or obstruction.collider.is_in_group("qa_drop_platform"): return false
    var high := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -135), global_position + Vector2(direction * 25.0, -135), 1)
    if not space.intersect_ray(high).is_empty(): return false
    facing = direction
    sprite.flip_h = facing < 0
    velocity.x = direction * move_speed
    jump_direction = direction
    jump_speed = move_speed
    velocity.y = -sqrt(2.0 * 1400.0 * JUMP_HEIGHT)
    jump_retry = 1.0
    _animation("move")
    return true

func _solid_above() -> bool:
    var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -43), global_position + Vector2(0, -185), 1)
    var excluded: Array[RID] = []
    for i in range(16):
        ray.exclude = excluded
        var result := get_world_2d().direct_space_state.intersect_ray(ray)
        if result.is_empty(): return false
        if not result.collider.is_in_group("qa_drop_platform"): return true
        excluded.append(result.rid)
    return true

func _ground_ahead(direction: float) -> bool:
    var origin := global_position + Vector2(direction * 40, -70)
    var ray := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0, 220), 1)
    return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _roam_hint() -> Vector2:
    var closest := INF
    var member: Node = null
    for actor in get_tree().get_nodes_in_group("wolf_target_actors"):
        if not can_detect_actor(actor):
            continue
        var distance := global_position.distance_squared_to(actor.body.global_position)
        if member != null and (distance > closest or (distance == closest and TARGETING.target_order(actor) >= TARGETING.target_order(member))):
            continue
        closest = distance
        member = actor
    if not is_instance_valid(member):
        return Vector2.INF
    return (member.body.global_position as Vector2).snapped(Vector2.ONE * 2.0 * CELL)

func _pick_roam_destination(candidates: Array[Vector2], hint: Vector2) -> Vector2:
    if hint.is_finite() and randf() < ROAM_BIAS:
        var toward: Array[Vector2] = []
        var initial_distance := global_position.distance_to(hint)
        for point in candidates:
            if point.distance_to(hint) <= initial_distance - 24.0:
                toward.append(point)
        if not toward.is_empty():
            return toward.pick_random()
    return candidates.pick_random()

func _follow_wave_pursuit(delta: float) -> bool:
    if not is_on_floor(): return false
    if _has_generated_navigation():
        var pursuit_goal: Vector2 = navigator.pursuit_destination(pursuit_points, delta)
        if pursuit_goal.is_finite():
            roaming = false
            _navigate_body(delta, pursuit_goal)
            return true
    elif not pursuit_points.is_empty():
        var pursuit_goal := TARGETING.nearest_pursuit_point(pursuit_points, global_position)
        roaming = false
        if _follow_route(delta, pursuit_goal):
            return true
        var direction := signf(pursuit_goal.x - global_position.x)
        if absf(pursuit_goal.y - global_position.y) < 60.0 and direction != 0.0 and _ground_ahead(direction) and not is_on_wall():
            facing = direction
            sprite.flip_h = facing < 0.0
            velocity.x = facing * move_speed
            _animation("move")
            return true
    return false

func _roam(delta: float) -> void:
    if not is_on_floor(): return
    roam_time -= delta
    if roaming:
        if global_position.distance_to(roam_destination) < 45.0 or roam_time <= 0.0:
            roaming = false
            roam_time = randf_range(1.0, 3.0)
        else:
            if _follow_route(delta, roam_destination): return
            var direction := signf(roam_destination.x - global_position.x)
            if absf(roam_destination.y - global_position.y) < 60.0 and direction != 0.0 and _ground_ahead(direction) and not is_on_wall():
                facing = direction
                sprite.flip_h = facing < 0
                velocity.x = direction * move_speed * 0.6
                _animation("move")
                return
            roaming = false
            roam_time = randf_range(1.0, 3.0)
    velocity.x = 0.0
    _animation("idle")
    if roam_time > 0.0: return
    var candidates: Array[Vector2] = []
    if _has_generated_navigation():
        for point in navigator.roam_points(3.0 * CELL):
            if point.distance_to(global_position) >= 55.0: candidates.append(point)
    elif routes != null:
        for id in routes.graph.get_point_ids():
            var point: Vector2 = routes.graph.get_point_position(id)
            if point.distance_to(global_position) > 3.0 * CELL or point.distance_to(global_position) < 55.0: continue
            if routes.find_route(global_position, point).is_empty(): continue
            candidates.append(point)
    if candidates.is_empty():
        roam_time = randf_range(1.0, 3.0)
        return
    roam_destination = _pick_roam_destination(candidates, _roam_hint())
    if _has_generated_navigation():
        # A new roam point needs its own route even when it is close to the previous one.
        navigator.cancel_route()
    else:
        route_clock = 0.0
        route_target = Vector2.INF
    roam_time = 8.0
    roaming = true

func _bite_impact() -> void:
    var texture := load("res://assets/monsters/forest_qa/effects/wolf_bite.png") as Texture2D
    if texture == null: return
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", 10.0)
    frames.set_animation_loop("default", false)
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
    var effect := AnimatedSprite2D.new()
    effect.name = "WolfBiteImpact"
    effect.sprite_frames = frames
    effect.z_index = 2
    effect.flip_h = facing < 0
    effect.scale = Vector2.ONE * (2.0 * 34.5 / 55.5)
    target.body.add_child(effect)
    effect.position = Vector2(0, -52)
    effect.animation_finished.connect(effect.queue_free)
    effect.play()
    audio.play_cue("0_impact", target.body)
