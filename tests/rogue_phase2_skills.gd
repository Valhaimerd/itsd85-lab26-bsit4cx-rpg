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
    await create_timer(0.3).timeout
    if not scene.has_method("_commit_skill"):
        check(false, "Rogue skill implementation is missing")
        quit(1)
        return
    var enemy = scene.get_node("TestEnemy")
    scene.body.global_position = Vector2(610, 560)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.1).timeout
    var before: Vector2 = scene.body.global_position
    check(scene._commit_skill(0, Vector2.ZERO, Vector2.ZERO), "Swipe should accept a facing-direction tap")
    await create_timer(0.4).timeout
    check(scene.body.global_position.x > before.x and enemy.hits == 1, "Swipe must move and hit the target once")
    scene.skill_cooldowns[1] = 0.0
    scene.body.global_position = enemy.global_position + Vector2(-60, 0)
    scene.body.velocity = Vector2.ZERO
    await create_timer(0.1).timeout
    check(scene._commit_skill(1, Vector2.ZERO, Vector2.ZERO), "Shock Powder tap should be accepted")
    await create_timer(0.6).timeout
    check(enemy.stun_left > 0.0, "Shock Powder tap must stun an eligible nearby target")
    await create_timer(0.3).timeout
    scene.skill_cooldowns[2] = 0.0
    var target_point: Vector2 = enemy.global_position + Vector2(0, -40)
    check(scene._commit_skill(2, Vector2(1, 0), target_point), "Shadowstep should accept a valid enemy")
    check(enemy.root_left > 0.0 and scene.body.global_position.x > enemy.global_position.x, "Shadowstep should safely arrive behind and root its target")
    await create_timer(0.25).timeout
    scene.body.global_position = Vector2(550, 560)
    scene.body.velocity = Vector2.ZERO
    scene.skill_cooldowns[3] = 0.0
    await create_timer(0.1).timeout
    scene.test_health = 50.0
    scene.qa_poison_chance = 1.0
    scene.poison_gate.clear()
    enemy.poison_left = 0.0
    var hits_before: int = enemy.hits
    check(scene._commit_skill(3, Vector2(1, 0), target_point), "Mutilate should accept a valid enemy")
    await create_timer(1.4).timeout
    check(enemy.hits == hits_before + 1 and scene.test_health > 50.0, "Mutilate should strike once and heal on an eligible hit")
    check(enemy.poison_left > 0.0, "Successful Mutilate must be eligible for Coated Blades")
    print("ROGUE_PHASE2_SKILLS failures: ", failures)
    quit(1 if failures else 0)
