extends RefCounted

const SPAWN := Vector2(1920, 432)
const GROUND_WEST := [Vector2(-384,432), Vector2(640,432), Vector2(640,560), Vector2(896,560), Vector2(896,432)]
const GROUND_EDGE := [Vector2(4224,432), Vector2(4224,944), Vector2(-384,944)]
const GROUND := GROUND_WEST + GROUND_EDGE
const HILL := [Vector2(256,432), Vector2(384,304), Vector2(512,304), Vector2(640,432)]

static func configure_fixture(host: Node2D) -> void:
    for name in ["Floor", "Elevation"]:
        var node := host.get_node(name)
        node.visible = false
        node.get_node("CollisionShape2D").set_deferred("disabled", true)
    for name in ["PlatformOne", "PlatformTwo", "PlatformThree"]:
        var legacy_platform := host.get_node_or_null(name)
        if legacy_platform != null:
            host.remove_child(legacy_platform)
            legacy_platform.queue_free()
    var boundary_shape := RectangleShape2D.new()
    boundary_shape.size = Vector2(32, 8192)
    for boundary in [host.get_node("LeftBoundary"), host.get_node("RightBoundary")]:
        boundary.position = Vector2(-400 if boundary.name == "LeftBoundary" else 4240, 0)
        boundary.collision_layer = 1
        boundary.get_node("CollisionShape2D").shape = boundary_shape
        boundary.get_node("CollisionShape2D").disabled = false
    var platform := host.get_node("SoftPlatform")
    platform.position = Vector2(768, 438)
    var bridge := RectangleShape2D.new()
    bridge.size = Vector2(256, 12)
    platform.get_node("CollisionShape2D").shape = bridge

static func add_collision(ground: StaticBody2D, solid_polygons: Array = [GROUND, HILL]) -> void:
    ground.collision_layer |= 1 << 19
    for points in solid_polygons:
        var collider := CollisionPolygon2D.new()
        collider.polygon = PackedVector2Array(points)
        ground.add_child(collider)
    for points in solid_polygons:
        var polygon := OccluderPolygon2D.new()
        polygon.polygon = PackedVector2Array(points)
        var occluder := LightOccluder2D.new()
        occluder.name = "TerrainLightOccluder"
        occluder.occluder = polygon
        ground.add_child(occluder)
