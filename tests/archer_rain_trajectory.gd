extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    var center := Vector2(795, 560)
    for direction in [-1, 0, 1]:
        for sample in range(20):
            scene.rain_jobs.append({"elapsed": 0.0, "delay": 0.0, "count": 4, "target": center, "surface": scene.get_node("Floor"), "direction": direction})
            scene._advance_rain_jobs(1.0)
            for child in scene.get_children():
                if child.get_script() != null and child.get_script().resource_path == "res://scripts/archer_test_projectile.gd" and child.kind == "rain" and not child.is_queued_for_deletion():
                    var velocity: Vector2 = child.launch_velocity
                    var destination: Vector2 = child.global_position + velocity * ((center.y - child.global_position.y) / velocity.y)
                    check(absf(destination.x - center.x) <= scene.RAIN_RADIUS, "Rain must land inside the selected circle")
                    check(signf(velocity.x) == direction, "Rain must tilt toward its target from Archer's side")
                    check(absf(velocity.length() - scene.ARROW_MAX_SPEED) < 0.01, "Rain must retain full-shot speed")
                    child.queue_free()
    print("ARCHER_RAIN_TRAJECTORY failures: ", failures)
    quit(1 if failures else 0)
