extends SceneTree

const ARENA = preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const ARENA_LAYOUT = preload("res://scripts/qa/characters/class_skill_qa.gd")
const FROST_PROJECTILE = preload("res://scripts/frost_projectile.gd")
const LOWER_CENTER := Vector2(2780, ARENA_LAYOUT.LOWER_Y)
const UPPER_CENTER := Vector2(2940, ARENA_LAYOUT.GROUND_Y)

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena := ARENA.instantiate()
    arena.initial_class = 6
    root.add_child(arena)
    current_scene = arena
    var qa = arena.active
    qa.body.global_position = Vector2(2480, ARENA_LAYOUT.GROUND_Y)
    # Isolate terrain landings from the dummies' earlier contact effects.
    for enemy in arena.practice_enemies:
        enemy.collision_layer = 0
    await physics_frame
    await physics_frame

    qa.set_skill_aim(3, Vector2(120, 10), UPPER_CENTER + Vector2.DOWN * 25)
    Input.action_press("qa_skill_3")
    await create_timer(0.12).timeout
    check(qa.frost_target_valid and qa.frost_target.is_equal_approx(UPPER_CENTER),
        "Aiming inside the raised solid ledge must snap to its top")

    var beneath_platform := Vector2(2480, ARENA_LAYOUT.LOWER_Y)
    qa.set_skill_aim(3, Vector2(0, 60), beneath_platform + Vector2.UP * 40)
    await create_timer(0.08).timeout
    check(qa.frost_target_valid and qa.frost_target.is_equal_approx(beneath_platform),
        "Aiming beneath the upper one-way platform must still select the lower surface")

    qa.set_skill_aim(3, Vector2(100, 40), LOWER_CENTER + Vector2.UP * 30)
    await create_timer(0.83).timeout
    check(qa.frost_target_valid and qa.frost_target.is_equal_approx(LOWER_CENTER),
        "Blizzard must snap its selected center to the lower platform")
    check(qa.target_cursor.visible and qa.target_cursor.global_position.is_equal_approx(LOWER_CENTER),
        "Blizzard's cross must mark the selected surface")
    check(qa.area_preview.visible and is_zero_approx(qa.area_preview.radius) and not qa.range_preview.visible,
        "Blizzard must use the landing line and cross for its preview")
    var left_edge := Vector2(INF, INF)
    var right_edge := Vector2(-INF, -INF)
    for segment: PackedVector2Array in qa.area_preview.landing_segments:
        for offset in segment:
            var point: Vector2 = qa.area_preview.to_global(offset)
            if point.x < left_edge.x:
                left_edge = point
            if point.x > right_edge.x:
                right_edge = point
    check(left_edge.is_equal_approx(LOWER_CENTER + Vector2.LEFT * qa.BLIZZARD_RADIUS),
        "Blizzard's 320-unit landing span must reach the lower platform")
    check(right_edge.is_equal_approx(UPPER_CENTER),
        "The same landing span must reach the top of the adjacent raised ledge")

    seed(621)
    Input.action_release("qa_skill_3")
    var landings: Dictionary = {}
    var mismatched_damage_window := false
    for _frame in range(200):
        await physics_frame
        for child in qa.get_children():
            if child is FROST_PROJECTILE and child.kind == "shard":
                var under_ledge: bool = child.global_position.x < ARENA_LAYOUT.PRACTICE_RIGHT
                var expected_y: float = ARENA_LAYOUT.LOWER_Y if under_ledge else ARENA_LAYOUT.GROUND_Y
                mismatched_damage_window = mismatched_damage_window or not is_equal_approx(child.storm_area.end.y, expected_y)
            elif child is AnimatedSprite2D and child.animation.begins_with("blizzard_impact_"):
                landings[roundi(child.global_position.y)] = true
    check(qa.storms.size() == 1 and qa.storms[0].position.is_equal_approx(LOWER_CENTER),
        "Releasing a valid Blizzard keeps the storm anchored at the selected cross")
    check(not qa.area_preview.visible and not qa.target_cursor.visible, "The aiming guides must hide after release")
    check(not mismatched_damage_window, "Blizzard's damage window must follow each shard's selected terrain surface")
    check(landings.size() == 2 and landings.has(roundi(ARENA_LAYOUT.LOWER_Y)) and landings.has(roundi(ARENA_LAYOUT.GROUND_Y)),
        "Blizzard impacts must contact both surfaces marked by the guide")
    var reset := InputEventKey.new()
    reset.physical_keycode = KEY_R
    reset.pressed = true
    root.push_input(reset, true)
    await process_frame
    arena.queue_free()
    await process_frame
    await check_textured_ground("res://scenes/stages/Stage1/Stage1QA.tscn", true)
    await check_textured_ground("res://scenes/qa/combat/GameTerrainQA.tscn", false)
    print("FROST_BLIZZARD_LANDING failures: ", failures)
    quit(1 if failures else 0)

func check_textured_ground(path: String, live_stage: bool) -> void:
    var scene := load(path) as PackedScene
    var world := scene.instantiate()
    if not live_stage:
        world.set("initial_class", 6)
    root.add_child(world)
    current_scene = world
    if live_stage:
        check(world.activate_character(6), "Ancient Forest must load Frost Mage")
    await create_timer(0.25).timeout
    var actor: Node = world.player if live_stage else world.active
    var ground_host := world if live_stage else actor
    var terrain := ground_host.get_node("TerrainVisuals") as CanvasItem
    Input.action_press("qa_skill_3")
    await create_timer(0.16).timeout
    var landing_line: Node2D = actor.area_preview
    var cross: Node2D = actor.target_cursor
    var label := path.get_file().get_basename()
    check(landing_line.visible and cross.visible, "%s must display the Blizzard landing line and cross" % label)
    check(landing_line.z_index > terrain.z_index and cross.z_index > landing_line.z_index,
        "%s must show the landing stroke over the terrain art and the cross over its stroke" % label)
    actor.cancel_skill()
    Input.action_release("qa_skill_3")
    world.queue_free()
    await process_frame

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)
