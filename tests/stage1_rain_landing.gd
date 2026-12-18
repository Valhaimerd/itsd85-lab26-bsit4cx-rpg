extends SceneTree
var embeds: Array[Vector2] = []
func _initialize() -> void:
    run.call_deferred()
func added(node: Node) -> void:
    if node is AnimatedSprite2D:
        node.ready.connect(func():
            if node.animation == "rain_embed": record.call_deferred(node)
        , CONNECT_ONE_SHOT)
func record(node: Node2D) -> void:
    if is_instance_valid(node): embeds.append(node.global_position)
func run() -> void:
    var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(2))
    await physics_frame
    var actor = stage.player
    var center := Vector2(15 * 128 + 64, 1280)
    var surface = stage.get_node("Terrain/15_10")
    for offset in [-104.0, 104.0]:
        var landing: Dictionary = actor._rain_landing(center, offset)
        assert(absf(landing.position.x - (center.x + offset)) < 2.0)
        assert(landing.collider != surface)
    var slope_center := Vector2(24 * 128 + 64, 8 * 128 + 64)
    for offset in [-96.0, 96.0]:
        var slope_landing: Dictionary = actor._rain_landing(slope_center, offset)
        assert(absf(slope_landing.position.x - (slope_center.x + offset)) < 2.0)
    var isolated := StaticBody2D.new()
    isolated.position = Vector2(90000, 900)
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(64, 8)
    shape.shape = rectangle
    isolated.add_child(shape)
    stage.add_child(isolated)
    var lower_floor := StaticBody2D.new()
    lower_floor.position = Vector2(90000, 1160)
    var lower_shape := CollisionShape2D.new()
    var lower_rectangle := RectangleShape2D.new()
    lower_rectangle.size = Vector2(260, 8)
    lower_shape.shape = lower_rectangle
    lower_floor.add_child(lower_shape)
    stage.add_child(lower_floor)
    await physics_frame
    var isolated_center := Vector2(90000, 896)
    assert(actor._rain_landing(isolated_center, 0.0).collider == isolated)
    for offset in [-104.0, 104.0]:
        var lower_landing: Dictionary = actor._rain_landing(isolated_center, offset)
        assert(lower_landing.collider == lower_floor and lower_landing.position.is_equal_approx(isolated_center + Vector2(offset, 260)))
    assert(actor._rain_landing(isolated_center, 150.0).is_empty(), "A column with no ground must not snap back to the center platform")
    node_added.connect(added)
    for i in range(3):
        actor.rain_jobs.append({"elapsed": 0.0, "delay": 0.0, "count": 0, "target": center, "direction": 1.0})
    actor._advance_rain_jobs(1.0)
    await create_timer(2.0).timeout
    if embeds.size() != 15:
        printerr("FAIL: expected 15 surface impacts; got ", embeds.size())
        quit(1)
        return
    for p in embeds: assert(absf(p.y - 1268.0) < 3.0)
    print("STAGE1_RAIN_LANDING_OK impacts=", embeds.size())
    stage.free()
    quit()

