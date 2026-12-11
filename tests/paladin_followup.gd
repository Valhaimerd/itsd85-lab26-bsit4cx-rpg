extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.4).timeout
    scene.set_attack_aim(Vector2.RIGHT)
    Input.action_press("qa_attack")
    await create_timer(0.2).timeout
    scene.set_attack_aim(Vector2.LEFT)
    await create_timer(0.15).timeout
    check(scene.facing == 1, "Swiping during a mace swing must not flip that swing")
    await create_timer(0.65).timeout
    check(scene.facing == -1, "The next held swing must follow the latest aim")
    scene.set_attack_aim(Vector2.RIGHT)
    await create_timer(0.9).timeout
    check(scene.facing == 1, "Repeated swipes must change later swing directions")
    Input.action_release("qa_attack")
    await create_timer(0.8).timeout
    Input.action_press("qa_skill_2")
    await create_timer(0.9).timeout
    check(scene.highlighted_target == scene.body and scene.current.material == scene.highlight_material and not scene.has_node("SelectedTargetRing"), "Selected self must be highlighted without a target ring")
    check(scene.range_preview.visible and scene.range_preview.radius == scene.CAST_RANGE, "Targeting must display the real cast range")
    check(scene.area_preview.visible and scene.area_preview.radius == 120.0, "Target ring must not replace the effect area circle")
    Input.action_release("qa_skill_2")
    await create_timer(0.1).timeout
    check(scene.transition == "rogue_mace_recover" and is_equal_approx(scene.current.get_playing_speed(), 1.5), "Divine Oath release must animate at 1.5 times speed")
    await create_timer(0.5).timeout
    check(scene.transition == "", "Faster release must end at about 0.53 seconds")
    print("PALADIN_FOLLOWUP failures: ", failures)
    quit(1 if failures else 0)
