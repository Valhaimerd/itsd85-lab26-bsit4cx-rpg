extends SceneTree

var scene: Node
var enemy: Node
var ally: Node
var hud: Node

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        push_error(message)
        quit(1)

func pause_for(seconds: float) -> void:
    await create_timer(seconds).timeout

func run() -> void:
    scene = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    enemy = scene.get_node("TestEnemy")
    ally = scene.get_node("TestAlly")
    hud = scene.get_node("SkillHUD")
    await pause_for(0.3)
    scene.body.global_position = Vector2(610, 560)
    scene.body.velocity = Vector2.ZERO
    await pause_for(0.2)
    check(scene.body.is_on_floor(), "Warrior must begin grounded")

    Input.action_press("qa_skill_weapon")
    await pause_for(0.85)
    check(scene.transition == "skill_whirlwind", "Whirlwind should channel while held")
    check(enemy.hits >= 2, "Whirlwind should repeatedly hit the nearby enemy")
    Input.action_release("qa_skill_weapon")
    await pause_for(0.1)
    check(scene.transition != "skill_whirlwind", "Whirlwind should stop on release")
    var stopped_hits: int = enemy.hits
    await pause_for(0.4)
    check(enemy.hits == stopped_hits, "Whirlwind hits must stop after release")

    enemy.reset_fixture()
    scene.body.global_position = Vector2(560, 560)
    scene.body.velocity = Vector2.ZERO
    scene.facing = 1
    await pause_for(0.2)
    Input.action_press("qa_skill_1")
    await pause_for(0.25)
    check(scene.throw_aiming, "Throw should aim while held")
    Input.action_release("qa_skill_1")
    await pause_for(0.95)
    check(enemy.hits == 1 and enemy.slow_left > 0.0, "A released throw should hit and slow the enemy once")

    enemy.reset_fixture()
    scene.skill_cooldowns[1] = 0.0
    scene.body.global_position = Vector2(560, 560)
    scene.body.velocity = Vector2.ZERO
    await pause_for(0.15)
    Input.action_press("qa_skill_1")
    await pause_for(0.15)
    Input.action_release("qa_skill_1")
    await pause_for(0.35)
    check(scene.throw_spawned, "The throw should release its projectile")
    Input.action_press("qa_dash")
    await pause_for(0.08)
    Input.action_release("qa_dash")
    await pause_for(0.5)
    check(enemy.hits == 1, "A released projectile must survive dashing out of throw recovery")

    Input.action_press("qa_skill_2")
    await pause_for(0.1)
    Input.action_release("qa_skill_2")
    await pause_for(0.9)
    check(scene.wild_left > 0.0 and scene._get_move_speed() > scene.MOVE_SPEED, "Wild Charge should grant the QA speed buff")
    scene.wild_left = 0.01
    await pause_for(0.15)
    check(scene.wild_left == 0.0, "Wild Charge should expire")

    Input.action_press("qa_skill_3")
    await pause_for(0.1)
    Input.action_release("qa_skill_3")
    await pause_for(2.0)
    check(scene.berserk_left > 0.0, "Berserker should apply its buff when channel completes")
    check(scene.effect_nodes.aura.scale.is_equal_approx(Vector2(2.4, 2.4)), "Berserker aura should be 1.2 times larger")
    var pulse_found := false
    for child in scene.body.get_children():
        if child is AnimatedSprite2D and child.animation == &"berserk_pulse":
            pulse_found = true
            check(child.scale.is_equal_approx(Vector2(2.4, 2.4)), "Berserker pulse should be 1.2 times larger")
    check(pulse_found, "Berserker completion pulse should be visible")
    check(scene.current.scale.is_equal_approx(Vector2(2, 2)), "Berserker must not enlarge Warrior")
    var before_berserk_hit: float = scene.test_health
    scene.take_test_damage(20.0)
    check(is_equal_approx(scene.test_health, before_berserk_hit - 24.0),
        "Berserker increases the incoming hit before Armor applies")

    enemy.reset_fixture()
    scene.body.global_position = Vector2(610, 560)
    scene.body.velocity = Vector2.ZERO
    scene.facing = 1
    await pause_for(0.2)
    Input.action_press("qa_attack")
    await pause_for(1.7)
    Input.action_release("qa_attack")
    check(enemy.hits >= 2 and scene.passive_stacks > 0 and scene.test_health > before_berserk_hit - 24.0, "Held melee should repeat and trigger the passive test fixture")
    await pause_for(0.8)
    scene.berserk_left = 0.01
    await pause_for(0.1)
    var expiry_found := false
    for child in scene.body.get_children():
        if child is AnimatedSprite2D and child.animation == &"berserk_end":
            expiry_found = true
            check(child.scale.is_equal_approx(Vector2(2.4, 2.4)), "Berserker expiry should be 1.2 times larger")
    check(expiry_found, "Berserker expiry effect should play")

    scene.body.global_position = Vector2(570, 560)
    scene.body.velocity = Vector2.ZERO
    await pause_for(0.2)
    Input.action_press("qa_ally_revive")
    await pause_for(2.3)
    Input.action_release("qa_ally_revive")
    check(not ally.downed, "Holding revive near ally should complete")

    scene.skill_cooldowns[1] = 0.0
    scene.body.global_position = Vector2(440, 350)
    scene.body.velocity = Vector2.ZERO
    scene.transition = ""
    await pause_for(0.12)
    Input.action_press("qa_skill_1")
    await pause_for(0.12)
    Input.action_release("qa_skill_1")
    await pause_for(0.12)
    var initial_y: float = scene.body.global_position.y
    check(scene.current.animation == &"throw_air", "Airborne throw should use the air body action")
    await pause_for(0.15)
    check(scene.body.global_position.y > initial_y, "Gravity should continue during an airborne throw")

    print("WARRIOR_PHASE2_BEHAVIOR whirlwind, projectile/slow, airborne gravity, buffs, melee/passive and revive passed")
    quit(0)
