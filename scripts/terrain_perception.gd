extends RefCounted

const NEAR_RADIUS := 100.0
const NEAR_INNER := 80.0
const NEAR_OUTER := 120.0
const TURN_DELAY := 0.1
const DEFAULT_CONE_EDGE := 0.342
const EXPANSION_DURATION := 0.3
const REVEAL_RATE := 18.0
const HIDE_RATE := 4.0
const MOVING_RAY_INTERVAL := 1.0 / 30.0
const STATIONARY_RAY_INTERVAL := 0.25

static func configure_adjustments(host: Node2D, full_cone_degrees: float, turn_delay: float) -> void:
    host.set_meta("perception_full_cone_edge", cos(deg_to_rad(full_cone_degrees * 0.5)))
    host.set_meta("perception_turn_delay", turn_delay)

static func cone_edge(host: Node2D) -> float:
    var full_edge: float = host.get_meta("perception_full_cone_edge", DEFAULT_CONE_EDGE)
    if host.get_meta("perception_both_directions", false):
        return full_edge
    return lerpf(1.0, full_edge, smoothstep(0.0, 1.0, host.perception_expand))

static func fade_opacity(current: float, perceived: bool, delta: float) -> float:
    var rate := REVEAL_RATE if perceived else HIDE_RATE
    return lerpf(current, float(perceived), 1.0 - exp(-rate * delta))

static func update(host: Node2D, body: CharacterBody2D, facing: int, delta: float, initial_view := false) -> void:
    if initial_view:
        host.perception_facing = facing
        host.perception_expand = 1.0
        host.perception_delay = 0.0
    elif facing != host.perception_facing:
        host.perception_facing = facing
        host.perception_expand = 0.0
        host.perception_delay = host.get_meta("perception_turn_delay", TURN_DELAY)
    var expansion_delta := maxf(0.0, delta - host.perception_delay)
    host.perception_delay = maxf(0.0, host.perception_delay - delta)
    host.perception_expand = minf(1.0, host.perception_expand + expansion_delta / EXPANSION_DURATION)
    var both_directions: bool = body.get_parent().get("transition") == "skill_whirlwind"
    host.set_meta("perception_both_directions", both_directions)
    host.set_meta("projectile_perception_body", weakref(body))
    var viewer := body.global_position + Vector2(0, -40)
    var ray_elapsed := float(host.get_meta("_perception_ray_elapsed", 0.0)) + delta
    var has_origin := host.has_meta("_perception_ray_origin")
    var previous_origin: Vector2 = host.get_meta("_perception_ray_origin", viewer)
    var moving := viewer.distance_squared_to(previous_origin) > 0.25
    var ray_interval := MOVING_RAY_INTERVAL if moving else STATIONARY_RAY_INTERVAL
    if not has_origin or ray_elapsed >= ray_interval:
        for i in range(128):
            var angle := TAU * (float(i) + 0.5) / 128.0 - PI
            var end := viewer + Vector2.from_angle(angle) * 4096.0
            var ray := PhysicsRayQueryParameters2D.create(viewer, end, 1 << 19)
            var hit := host.get_world_2d().direct_space_state.intersect_ray(ray)
            var distance := viewer.distance_to(hit.position) if not hit.is_empty() else 4096.0
            host.perception_rays.set_pixel(i, 0, Color(distance / 4096.0, 0, 0, 1))
        host.perception_ray_texture.update(host.perception_rays)
        host.set_meta("_perception_ray_origin", viewer)
        ray_elapsed = 0.0
    host.set_meta("_perception_ray_elapsed", ray_elapsed)
    var target_root: Node = host.get_meta("perception_target_root", host)
    var fixture_targets: Array[Node] = []
    if host.has_meta("practice_targets"):
        fixture_targets.assign(host.get_meta("practice_targets"))
    else:
        for name in ["TestEnemy", "TestEnemy2", "TestAlly"]:
            var actor := target_root.get_node_or_null(name)
            if actor != null:
                fixture_targets.append(actor)
    var targets: Array[Node] = fixture_targets.duplicate()
    var extra_ref: WeakRef = host.get_meta("perception_extra_target") if host.has_meta("perception_extra_target") else null
    var extra_actor: Node2D = extra_ref.get_ref() if extra_ref else null
    if is_instance_valid(extra_actor): targets.append(extra_actor)
    if host.has_meta("stage_perception_targets"):
        for actor in host.get_tree().get_nodes_in_group("rogue_test_enemies"):
            if actor is Node2D and host.is_ancestor_of(actor) and actor not in targets:
                targets.append(actor)
    var wildlife_root := target_root.get_node_or_null("AmbientWildlife")
    if wildlife_root != null:
        for wildlife in wildlife_root.get_children():
            if wildlife is AnimatedSprite2D:
                targets.append(wildlife)
    for actor in targets:
        if host.has_meta("stage_cinematic_subject") and host.get_meta("stage_cinematic_subject").get_ref() == actor:
            actor.modulate.a = 1.0
            if actor.get_parent() is CanvasItem:
                actor.get_parent().modulate.a = 1.0
            continue
        var target: Vector2 = actor.global_position + (Vector2(0, -40) if actor in fixture_targets else Vector2.ZERO)
        if actor == extra_actor or (host.has_meta("stage_perception_targets") and actor.is_in_group("rogue_test_enemies")):
            for child in actor.get_children():
                if child is CollisionShape2D and not child.disabled:
                    target = child.global_position
                    break
        var perceived := sees(host, viewer, target)
        var visibility_node: CanvasItem = actor
        if host.has_meta("stage_perception_targets") and actor.is_in_group("rogue_test_enemies"):
            var parent := actor.get_parent()
            if parent is CanvasItem and "monster_owner" in parent and parent.monster_owner == actor:
                visibility_node = parent
        visibility_node.modulate.a = float(perceived) if initial_view else fade_opacity(visibility_node.modulate.a, perceived, delta)
    for indicator in host.get_tree().get_nodes_in_group("qa_revive_indicators"):
        if not indicator is Label or not indicator.visible: continue
        var owner_body := indicator.get_parent() as Node2D
        if not is_instance_valid(owner_body): continue
        if owner_body == body:
            indicator.modulate.a = 1.0
            continue
        indicator.modulate.a = 1.0 if sees(host, viewer, owner_body.global_position + Vector2(0, -40)) else 0.0


static func sees(host: Node2D, viewer: Vector2, point: Vector2, contact := false) -> bool:
    var offset := point - viewer
    var distance := offset.length()
    if distance > NEAR_RADIUS:
        if distance > 1024.0 + host.camera_pan.length():
            return false
        if host.get_meta("perception_both_directions", false):
            if absf(offset.x) / distance < cone_edge(host):
                return false
        else:
            if host.perception_delay > 0.0 or host.perception_expand <= 0.0:
                return false
            if offset.x * host.perception_facing / distance < cone_edge(host):
                return false
    if distance < 0.01: return true
    var endpoint := point.move_toward(viewer, 1.0) if contact else point
    var ray := PhysicsRayQueryParameters2D.create(viewer, endpoint, 1 << 19)
    return host.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
