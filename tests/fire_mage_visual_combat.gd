extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.4).timeout
    qa.set_physics_process(false)
    var enemy = qa.get_node("TestEnemy")
    var other = qa.get_node("TestEnemy2")
    var blast := Vector2(950, 520)
    enemy.global_position = blast + Vector2(0, 40)
    other.global_position = blast + Vector2(qa.FIREBALL_RADIUS + 21, 40)
    var first_hits: int = enemy.hits
    var other_hits: int = other.hits
    qa._fireball_impact(blast)
    check(enemy.hits == first_hits + 1 and other.hits == other_hits + 1, "Fireball damages enemies whose hitboxes touch its blast")
    check(qa.fire_status[enemy.get_instance_id()].burn_left > 0.0, "Fireball applies Burning")
    var impact: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "fireball_impact":
            impact = child
    check(is_instance_valid(impact) and is_equal_approx(impact.scale.x * qa.FIREBALL_IMPACT_PEAK_WIDTH, qa.FIREBALL_RADIUS * 2.0), "Fireball impact width matches its damage diameter")
    other.global_position.x = blast.x + qa.FIREBALL_RADIUS + 24
    other_hits = other.hits
    qa._fireball_impact(blast)
    check(other.hits == other_hits, "Fireball excludes an enemy beyond its area")

    qa._begin_fire(1)
    qa.skill_aim[1] = Vector2(100, 0)
    qa._update_camera_and_pointer(0.01)
    check(qa.aim_pointer.visible and qa.aim_pointer.global_position.distance_to(qa._staff_tip_global()) < 0.1, "Fire Breath indicator begins at the staff tip")
    check(is_equal_approx(qa.aim_pointer.length, qa.BREATH_RANGE), "Fire Breath indicator reaches its damage range")
    check(is_equal_approx(qa.aim_pointer.cone_half_angle, qa.BREATH_HALF_ANGLE), "Fire Breath cone edges match its damage angle")
    check(qa.aim_pointer.z_index == 0, "Fire Breath cone must remain visible over terrain")
    qa.skill_time = qa.FIRE_PREP
    qa._release_fire(1)
    var origin: Vector2 = qa._staff_tip_global()
    enemy.global_position = origin + Vector2(160, 40)
    other.global_position = origin + Vector2(qa.BREATH_RANGE + 30, 40)
    first_hits = enemy.hits
    other_hits = other.hits
    var start_x: float = enemy.global_position.x
    for i in range(16):
        qa._step_skill(0.25)
    check(qa.transition == "", "Fire Breath ends after four seconds")
    check(enemy.hits == first_hits + 16, "Fire Breath hits every quarter-second")
    check(enemy.global_position.x > start_x, "Fire Breath pushes the enemy away")
    check(other.hits == other_hits, "Fire Breath excludes targets beyond its cone")
    check(qa.fire_status[enemy.get_instance_id()].burn_left > 0.0, "Fire Breath applies Burning")
    qa._begin_fire(1)
    qa.skill_time = qa.FIRE_PREP
    qa.skill_aim[1] = Vector2(-100, 0)
    qa._release_fire(1)
    enemy.global_position = qa._staff_tip_global() + Vector2(-160, 40)
    start_x = enemy.global_position.x
    qa._step_skill(0.25)
    check(enemy.global_position.x < start_x, "Left-facing Fire Breath pushes left")
    qa.cancel_skill()

    var wall_at := Vector2(1300, 560)
    enemy.global_position = wall_at + Vector2(qa.FIRE_EFFECT.WALL_DAMAGE_HALF_WIDTH + 21, 0)
    other.global_position = wall_at + Vector2(qa.FIRE_EFFECT.WALL_DAMAGE_HALF_WIDTH + 24, 0)
    check(qa._place_wall(wall_at), "Wall places at its selected ground")
    var wall = qa.walls.back()
    wall.set_physics_process(false)
    var barrier: Area2D
    for child in wall.get_children():
        if child is Area2D and child.is_in_group("fire_test_barriers"):
            barrier = child
    var shape: CollisionShape2D = barrier.get_child(0)
    check(shape.shape.size == Vector2(qa.FIRE_EFFECT.WALL_WIDTH, qa.FIRE_EFFECT.WALL_HEIGHT), "Wall barrier uses its approved native dimensions at scene scale")
    first_hits = enemy.hits
    other_hits = other.hits
    wall.tick = 0.0
    wall._physics_process(0.01)
    check(enemy.hits == first_hits + 1 and other.hits == other_hits, "Wall damage zone matches its preview at the edge")
    check(qa.fire_status[enemy.get_instance_id()].burn_left > 0.0, "Wall applies Burning")

    enemy.global_position = qa.body.global_position + Vector2(60, 0)
    other.global_position = Vector2(2500, 560)
    qa.facing = 1
    qa.current.flip_h = false
    qa._release_daggers(Vector2.RIGHT)
    var saw_motion := false
    var saw_impact := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation in ["basic_motion", "basic_impact"]:
            check(is_equal_approx(child.scale.x, 3.0), "Basic staff effect must be 1.5 times its prior scale")
            saw_motion = saw_motion or child.animation == "basic_motion"
            saw_impact = saw_impact or child.animation == "basic_impact"
    check(saw_motion and saw_impact, "Both staff effects are visible on a hit")
    await create_timer(0.9).timeout
    check(is_instance_valid(wall.visual) and wall.visual.animation == "wall_wall_hold", "Approved wall formation leads to its hold loop")
    wall.particle_tick = 0.0
    wall._physics_process(0.01)
    var saw_wall_particle := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "burn_particle":
            saw_wall_particle = true
    check(saw_wall_particle, "Wall emits separate approved fire particles")
    wall.remaining = 0.01
    wall._physics_process(0.02)
    var saw_disappearance := false
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "wall_wall_disappear":
            saw_disappearance = true
    check(saw_disappearance, "Approved wall disappearance plays on expiry")
    print("FIRE_MAGE_VISUAL_COMBAT failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
