extends RefCounted

const BREATH_ANCHORS := &"breath_light_anchors"
const BEAM_ANCHORS := &"beam_light_anchors"
const SKILL_LIGHTS := preload("res://scripts/terrain_skill_light.gd")

static func update(actor: Node2D) -> void:
    match actor.selected:
        5: update_breath(actor)
        7: update_beam(actor)

static func _release(actor: Node2D, key: StringName) -> void:
    if not actor.has_meta(key):
        return
    for anchor in actor.get_meta(key):
        if is_instance_valid(anchor):
            anchor.queue_free()
    actor.remove_meta(key)

static func update_breath(actor: Node2D) -> void:
    if actor.transition != "rogue_fire_fan":
        _release(actor, BREATH_ANCHORS)
        return
    var anchors: Array = actor.get_meta(BREATH_ANCHORS, [])
    if anchors.is_empty():
        for i in range(5):
            var anchor := Node2D.new()
            SKILL_LIGHTS.attach(anchor, "breath_cone", actor._audio_class(), actor)
            actor.add_child(anchor)
            anchors.append(anchor)
        actor.set_meta(BREATH_ANCHORS, anchors)
    var origin: Vector2 = actor._staff_tip_global()
    for i in range(anchors.size()):
        var fraction: float = [0.2, 0.55, 0.55, 1.04, 1.04][i]
        var angle: float = [0.0, -0.20, 0.20, -0.20, 0.20][i]
        var destination: Vector2 = origin + actor.fire_direction.rotated(angle).normalized() * actor.BREATH_RANGE * fraction
        var query := PhysicsRayQueryParameters2D.create(origin, destination, 1)
        var hit := actor.get_world_2d().direct_space_state.intersect_ray(query)
        if not hit.is_empty():
            destination = hit.position + hit.normal * 8.0
        anchors[i].global_position = destination

static func update_beam(actor: Node2D) -> void:
    if not is_instance_valid(actor.beam_line) or actor.beam_line.is_queued_for_deletion() or actor.beam_line.get_point_count() < 2:
        _release(actor, BEAM_ANCHORS)
        return
    var beam: Line2D = actor.beam_line
    var anchors: Array = actor.get_meta(BEAM_ANCHORS, [])
    if not anchors.is_empty() and (not is_instance_valid(anchors[0]) or anchors[0].get_parent() != beam):
        _release(actor, BEAM_ANCHORS)
        anchors = []
    if anchors.is_empty():
        for i in range(4):
            var anchor := Node2D.new()
            SKILL_LIGHTS.attach(anchor, "beam_path", actor._audio_class(), actor)
            beam.add_child(anchor)
            anchors.append(anchor)
        actor.set_meta(BEAM_ANCHORS, anchors)
    var start: Vector2 = beam.to_global(beam.get_point_position(0))
    var finish: Vector2 = beam.to_global(beam.get_point_position(1))
    for i in range(anchors.size()):
        if is_instance_valid(anchors[i]):
            anchors[i].global_position = start.lerp(finish, (i + 0.5) / anchors.size())
    if is_instance_valid(actor.beam_wall_impact):
        var trace: Dictionary = actor._beam_trace(start, (finish - start).normalized())
        if not trace.is_empty():
            actor.beam_wall_impact.set_meta("terrain_light_offset", trace.normal * 8.0)
