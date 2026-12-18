extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)

func wait_time(seconds: float) -> void:
    await create_timer(seconds).timeout

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await wait_time(0.5)
    check(qa.stage_character_index == -1 and qa.selected == 5, "Fire Mage practice must use its own actor and keep QA behavior")
    check(qa.sprites.filter(func(sprite): return sprite != null).size() == 1, "One-class fixture must mount only Fire Mage's sprite")
    check(not qa.has_node("Rogue") and not qa.select_character(1), "Fire Mage practice must work without a roster of sprites")
    var enemy = qa.get_node("TestEnemy")
    var hits: int = enemy.hits
    Input.action_press("qa_skill_weapon")
    await wait_time(0.2)
    Input.action_release("qa_skill_weapon")
    await wait_time(0.25)
    check(enemy.hits == hits and qa.skill_cooldowns[0] == 0.0, "Early Fireball release must cancel")
    Input.action_press("qa_skill_weapon")
    await wait_time(1.0)
    check(qa.transition == "rogue_fire_aim" and qa.skill_time >= qa.FIRE_PREP, "Fireball remains held once ready")
    Input.action_release("qa_skill_weapon")
    await wait_time(0.9)
    check(qa.skill_cooldowns[0] > 0.0, "Valid Fireball commits once")
    check(enemy.hits == hits + 1, "Fireball must hit the enemy in its path exactly once")
    var fireball_status: Dictionary = qa.fire_status.get(enemy.get_instance_id(), {})
    check(float(fireball_status.get("burn_left", 0.0)) > 0.0, "A weapon skill hit applies Burning")
    Input.action_press("qa_skill_1")
    await wait_time(0.9)
    Input.action_release("qa_skill_1")
    await wait_time(0.2)
    check(qa.transition == "rogue_fire_fan", "Fire Breath starts a timed fan after release")
    qa.cancel_skill()
    check(qa.transition == "" and qa.active_slot == -1, "Cancelling Fire Breath ends its channel")
    Input.action_press("qa_skill_2")
    await wait_time(0.9)
    check(qa.fire_target_valid, "Meteor must select valid ground")
    Input.action_release("qa_skill_2")
    await wait_time(0.1)
    check(qa.meteor_jobs.size() > 0, "Meteor schedules separate falling impacts")
    qa.cancel_skill()
    await wait_time(1.8)
    check(qa.meteor_jobs.is_empty(), "Released meteor sequence must continue after cancellation")
    Input.action_press("qa_skill_3")
    await wait_time(0.9)
    Input.action_release("qa_skill_3")
    await wait_time(0.1)
    check(qa.wall_remaining == 3 and qa.wall_window > 5.0, "First wall starts six-second window")
    await wait_time(0.5)
    qa.body.global_position.x += 120.0
    qa.current.play("move")
    Input.action_press("qa_skill_3")
    await wait_time(0.1)
    check(qa.current.animation == &"cast_hold", "Quick wall aim must switch from walking to the casting pose")
    Input.action_release("qa_skill_3")
    await wait_time(0.1)
    check(qa.wall_remaining == 2, "Second wall needs no full formation")
    qa._fireball_impact(qa.body.global_position + Vector2(0, -150))
    var explosion_found := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == &"fireball_impact":
            explosion_found = is_equal_approx(child.speed_scale, 0.7)
    check(explosion_found, "Fireball impact plays at 0.7x speed")
    var wall_position: Vector2 = qa.walls[0].global_position
    var hostile = load("res://scripts/fire_test_effect.gd").new()
    qa.add_child(hostile)
    hostile.launch(qa, "hostile_test", wall_position + Vector2(180, -50), Vector2.LEFT)
    var friendly = load("res://scripts/fire_test_effect.gd").new()
    qa.add_child(friendly)
    friendly.launch(qa, "friendly_test", wall_position + Vector2(180, -50), Vector2.LEFT)
    await wait_time(0.7)
    check(qa.blocked_test_projectiles == 1, "Wall must stop hostile test projectiles")
    check(is_instance_valid(friendly) and friendly.global_position.x < wall_position.x, "Friendly test projectile must pass through the wall")
    qa._fire_skill_hit(enemy, 4.0)
    var status: Dictionary = qa.fire_status[enemy.get_instance_id()]
    check(status.burn_left == 8.0 and is_instance_valid(status.fx), "Wall damage applies a visible burn")
    await wait_time(0.2)
    var previous_fx = status.fx
    qa._fire_skill_hit(enemy, 4.0)
    check(status.burn_left == 8.0 and status.fx == previous_fx, "Burn application refreshes one status without duplicating its effect")
    await wait_time(0.4)
    qa._begin_fire(0)
    qa.skill_time = qa.FIRE_PREP
    qa._release_fire(0)
    await wait_time(0.30)
    Input.action_press("qa_skill_1")
    await wait_time(0.35)
    check(qa.transition == "rogue_fire_aim" and qa.active_slot == 1, "A held skill pressed during late recovery must start next")
    check(qa.skill_time < qa.FIRE_PREP, "Buffered skill must not charge before it starts")
    Input.action_release("qa_skill_1")
    await wait_time(0.2)
    check(qa.active_slot == -1, "Early release of the buffered spell must cancel it")
    print("FIRE_PHASE2_SKILLS failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
