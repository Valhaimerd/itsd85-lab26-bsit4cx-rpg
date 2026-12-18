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
    var hud = scene.get_node("SkillHUD")
    scene.arrows = 15
    scene.ammo_recharge_elapsed = 0.0
    hud._process(0.0)
    check(hud.slots[0].timer.text == "4s" and hud.ammo_label.text == "15", "Weapon button must show next recharge and remaining arrows")
    scene.ammo_recharge_elapsed = 1.25
    hud._process(0.0)
    check(hud.slots[0].timer.text == "3s", "Recharge should round the remaining time up")
    scene.ammo_recharge_elapsed = 3.95
    hud._process(0.0)
    check(hud.slots[0].timer.text == "1s", "Recharge must keep showing time until the arrow is ready")
    scene.arrows = 16
    hud._process(0.0)
    check(hud.slots[0].timer.text.is_empty() and hud.ammo_label.text == "16", "Recharge timer must hide at capacity")
    for direction in [Vector2.RIGHT, Vector2.LEFT]:
        scene.facing = int(direction.x)
        scene.bow_aim = direction
        scene.transition = "bow_hold"
        scene._update_camera_and_pointer(0.0)
        var origin: Vector2 = scene.body.global_position + Vector2(12 * direction.x, -48)
        check(scene.powder_guide.global_position.distance_to(origin) < 0.1, "Bow guide must start at the bow for both facings")
        for kind in ["basic", "power"]:
            for charge in [0.0, 1.0]:
                scene.fire_archer_arrow(direction, kind, charge)
                var arrow = scene.get_child(scene.get_child_count() - 1)
                check(arrow.global_position.distance_to(origin) < 0.1, "Basic and Power Shot projectiles must start at the guide")
                var damage: float = scene.BASE_STATS.ARCHER_ARROW_DAMAGE * arrow.damage_scale
                check(is_equal_approx(damage, lerpf(9.0, 18.0, charge)), "Arrow uses the new charge damage endpoints")
                arrow.queue_free()
    print("ARCHER_BOW_ORIGIN_RECHARGE failures: ", failures)
    quit(1 if failures else 0)
