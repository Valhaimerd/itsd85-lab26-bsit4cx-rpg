extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
func delay(seconds: float) -> void:
    await create_timer(seconds).timeout
func run() -> void:
    for name in ["Warrior", "Rogue", "Archer", "Paladin"]:
        var scene = load("res://tests/fixtures/class_qa/" + name + "SkillQA.tscn").instantiate()
        root.add_child(scene)
        current_scene = scene
        await delay(0.35)
        Input.action_press("qa_dash")
        await delay(0.08)
        Input.action_release("qa_dash")
        await delay(0.32)
        check(scene.dash_cooldown_remaining() > 1.3, name + " dash must start its cooldown")
        var location: Vector2 = scene.body.global_position
        Input.action_press("qa_dash")
        await delay(0.1)
        Input.action_release("qa_dash")
        check(scene.transition != "dash" and scene.body.global_position.distance_to(location) < 1.0, name + " must not dash while recharging")
        await delay(1.65)
        Input.action_press("qa_dash")
        await delay(0.08)
        Input.action_release("qa_dash")
        check(scene.transition == "dash", name + " must dash after cooldown expires")
        scene.queue_free()
        await process_frame
    print("SHARED_DASH_COOLDOWN failures: ", failures)
    quit(1 if failures else 0)
