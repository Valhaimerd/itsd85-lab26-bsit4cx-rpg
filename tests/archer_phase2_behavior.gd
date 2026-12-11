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
    var scene = load("res://tests/fixtures/class_qa/ArcherSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.3)
    var enemy = scene.get_node("TestEnemy")
    Input.action_press("qa_attack")
    await delay(0.2)
    Input.action_release("qa_attack")
    await delay(0.15)
    check(scene.arrows == 16 and scene.projectile_count == 0, "Early bow release must cancel without consuming ammo")
    Input.action_press("qa_attack")
    await delay(0.2)
    scene.cancel_skill()
    check(absf(scene.current.speed_scale - 1.0) < 0.01, "Cancel must restore normal playback speed")
    await delay(0.15)
    check(scene.transition != "bow_draw" and scene.projectile_count == 0, "Cancel must not restart a bow draw while attack stays held")
    Input.action_release("qa_attack")
    await delay(0.05)
    Input.action_press("qa_attack")
    await delay(0.3)
    Input.action_press("qa_skill_1")
    await delay(0.05)
    Input.action_release("qa_skill_1")
    await delay(0.7)
    check(scene.transition == "bow_hold", "Bow must enter a full-draw hold")
    var ammo_before_first: int = scene.arrows
    scene.ammo_recharge_elapsed = 0.0
    Input.action_release("qa_attack")
    await delay(0.1)
    check(scene.arrows == ammo_before_first - 1 and scene.prepared_arrows == 3 and scene.projectile_count == 1, "Power Shot activated during draw must apply from next draw")
    await delay(0.9)
    scene.set_attack_aim(Vector2(0.8, -0.6))
    Input.action_press("qa_attack")
    await delay(1.0)
    var ammo_before_second: int = scene.arrows
    scene.ammo_recharge_elapsed = 0.0
    Input.action_release("qa_attack")
    scene.set_attack_aim(Vector2.ZERO)
    await delay(0.1)
    check(scene.arrows == ammo_before_second - 1 and scene.prepared_arrows == 2 and scene.projectile_count == 2, "Next full draw must consume one prepared shot")
    var aimed_projectile_found := false
    for child in scene.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/archer_test_projectile.gd" and child.kind == "power":
            aimed_projectile_found = child.launch_velocity.normalized().dot(Vector2(0.8, -0.6)) > 0.999
    check(aimed_projectile_found, "Releasing pointer must preserve the last aimed bow direction")
    await delay(0.9)
    scene.body.global_position = enemy.global_position + Vector2(-60, 0)
    scene.body.velocity = Vector2.ZERO
    scene.facing = 1
    await delay(0.1)
    var before_hits: int = enemy.hits
    Input.action_press("qa_skill_weapon")
    await delay(0.55)
    Input.action_release("qa_skill_weapon")
    await delay(0.4)
    check(enemy.hits > before_hits, "Kick must hit a nearby eligible enemy")
    scene.rhythm_stacks = 0
    scene.archer_arrow_hit(enemy, "basic")
    scene.archer_arrow_hit(enemy, "power")
    scene.archer_arrow_hit(enemy, "barrage")
    scene.archer_arrow_hit(enemy, "rain")
    check(scene.rhythm_stacks == 2, "Only basic and Power Shot hits must build Rhythm")
    scene.body.global_position = Vector2(410, 560)
    scene.body.velocity = Vector2.ZERO
    await delay(0.15)
    scene.ammo_recharge_elapsed = 0.0
    var before_arrows: int = scene.arrows
    var before_projectiles: int = scene.projectile_count
    Input.action_press("qa_skill_2")
    await delay(1.0)
    Input.action_release("qa_skill_2")
    await delay(0.1)
    check(scene.transition == "rogue_archer_barrage_fire" and absf(scene.current.get_playing_speed() - 2.25) < 0.01, "Barrage must use the faster shared bow release")
    await delay(0.55)
    check(scene.projectile_count == before_projectiles + 3 and scene.arrows == before_arrows, "Barrage must launch three arrows without consuming ammo")
    await delay(0.9)
    print("ARCHER_PHASE2_BEHAVIOR failures: ", failures)
    quit(1 if failures else 0)
