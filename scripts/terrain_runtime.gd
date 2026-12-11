extends RefCounted

static func character_camera_y(feet_y: float, max_y: float = INF) -> float:
    # Playable sprites are centered about 50 scene units above their feet.
    return minf(max_y, feet_y - 50.0)

static func update_camera(host: Node2D, body: CharacterBody2D) -> void:
    var base: Vector2 = Vector2(body.position.x, character_camera_y(body.position.y, host.camera_max_y))
    host.get_node("Camera2D").position = base + host.camera_pan
    preload("res://scripts/forest_environment_shared.gd").update_background(host)

static func set_camera_pan(host: Node2D, offset: Vector2, active: bool) -> void:
    host.camera_pan_active = active
    host.camera_pan_target = offset.limit_length(384.0) if active else Vector2.ZERO

static func process(host: Node2D, body: CharacterBody2D, _delta: float) -> void:
    host.light_elapsed += _delta
    update_character_light(body, host.light_elapsed)
    host.camera_pan = host.camera_pan.lerp(host.camera_pan_target, 1.0 - exp(-8.0 * _delta))
    preload("res://scripts/forest_environment_shared.gd").update_fireflies(host)
    update_perception_overlay(host, body)

static func update_perception_overlay(host: Node2D, body: CharacterBody2D, active_camera: Camera2D = null) -> void:
    if not is_instance_valid(host.perception_overlay):
        return
    var camera: Camera2D = active_camera if is_instance_valid(active_camera) else host.get_node("Camera2D")
    var view_size: Vector2 = host.get_viewport_rect().size / camera.zoom
    host.perception_overlay.size = view_size
    host.perception_overlay.global_position = camera.get_screen_center_position() - view_size / 2.0
    var material := host.perception_overlay.material as ShaderMaterial
    material.set_shader_parameter("viewer", body.global_position + Vector2(0, -40))
    material.set_shader_parameter("area_origin", host.perception_overlay.global_position)
    material.set_shader_parameter("area_size", view_size)
    material.set_shader_parameter("view_range", 1024.0 + host.camera_pan.length())
    material.set_shader_parameter("forward_enabled", 1.0 if host.perception_delay <= 0.0 and host.perception_expand > 0.0 else 0.0)
    material.set_shader_parameter("facing_dir", float(host.perception_facing))
    material.set_shader_parameter("both_directions", host.get_meta("perception_both_directions", false))
    material.set_shader_parameter("cone_edge", preload("res://scripts/terrain_perception.gd").cone_edge(host))

static func update_character_light(body: CharacterBody2D, elapsed: float) -> void:
    if is_instance_valid(body) and body.has_node("CharacterLight"):
        var pulse: float = 0.04 * sin(elapsed * 2.0)
        var flicker: float = 0.012 * sin(elapsed * 9.0) + 0.008 * sin(elapsed * 15.7)
        body.get_node("CharacterLight").energy = (0.42 + pulse + flicker) * 1.5

