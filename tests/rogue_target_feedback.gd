extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/RogueSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.4).timeout
    Input.action_press("qa_skill_1")
    await create_timer(0.1).timeout
    check(scene.area_preview.visible and scene.area_preview.radius == scene.POWDER_STUN_RADIUS and scene.area_preview.global_position.distance_to(scene.body.global_position + Vector2(0, -40)) < 1.0, "Shock Powder tap preview must show actual area at Rogue")
    scene.set_skill_aim(1, Vector2(45, -20), Vector2.ZERO)
    await create_timer(0.1).timeout
    check(scene.powder_guide.visible and scene.area_preview.visible and scene.area_preview.global_position.distance_to(scene.powder_guide.impact_position) < 0.1, "Thrown Shock Powder preview must follow predicted impact")
    scene.cancel_skill()
    Input.action_release("qa_skill_1")
    await create_timer(0.2).timeout
    check(not scene.area_preview.visible, "Shock Powder preview must hide after cancellation")
    var enemy = scene.get_node("TestEnemy")
    enemy.global_position = scene.body.global_position + Vector2(160, 0)
    Input.action_press("qa_skill_2")
    await create_timer(0.1).timeout
    scene.set_skill_aim(2, Vector2(50, 0), enemy.global_position + Vector2(0, -40))
    await create_timer(0.1).timeout
    check(scene.highlighted_target == enemy and enemy.material == scene.highlight_material and not scene.area_preview.visible, "Single-target Shadowstep must highlight the selected enemy without an area circle")
    check(scene.range_preview.visible and scene.range_preview.radius == scene.target_range_for_skill(2), "Shadowstep must show its actual selection range")
    scene.cancel_skill()
    Input.action_release("qa_skill_2")
    await create_timer(0.1).timeout
    check(enemy.material == null, "Enemy material must restore after cancellation")
    Input.action_press("qa_skill_3")
    await create_timer(0.1).timeout
    scene.set_skill_aim(3, Vector2(50, 0), enemy.global_position + Vector2(0, -40))
    await create_timer(0.1).timeout
    check(scene.highlighted_target == enemy and not scene.area_preview.visible, "Mutilate must highlight its target without a circle beside it")
    check(scene.range_preview.visible and scene.range_preview.radius == scene.target_range_for_skill(3), "Mutilate must keep its caster-centered selection range")
    scene.cancel_skill()
    Input.action_release("qa_skill_3")
    print("ROGUE_TARGET_FEEDBACK failures: ", failures)
    quit(1 if failures else 0)
