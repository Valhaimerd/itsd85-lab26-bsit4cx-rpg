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
    await create_timer(0.3).timeout
    qa._begin_fire(1)
    check(qa.fire_fx.animation == "breath_formation", "Preparing uses the new formation")
    qa.skill_time = qa.FIRE_PREP
    qa._step_skill(0.001)
    check(qa.fire_fx.animation == "breath_hold", "Full preparation switches to the hold loop")
    var tip: Vector2 = qa._staff_tip_global()
    var hold_source: Vector2 = qa.fire_fx.global_position + Vector2(-7.0 * qa.fire_fx.scale.x, 4.0)
    check(hold_source.distance_to(tip) < 0.1, "Held source is placed at the staff tip")
    qa.skill_aim[1] = Vector2(100, 0)
    qa._release_fire(1)
    check(qa.transition == "rogue_fire_fan", "Release begins the sustained channel")
    await create_timer(0.4).timeout
    var particles := get_nodes_in_group("fire_breath_particles")
    check(particles.size() >= 4, "Separate flames are emitted continuously")
    var variants := {}
    for particle in particles:
        variants[particle.animation] = true
        check(cos(particle.rotation) > 0.8, "Flames travel toward the right")
    check(variants.size() == 4, "All four flame variants are used")
    var count_before: int = qa.fire_emission_index
    qa.cancel_skill()
    await create_timer(0.15).timeout
    check(qa.transition == "" and qa.fire_emission_index == count_before, "Cancellation stops new emission")
    await create_timer(0.9).timeout
    check(get_nodes_in_group("fire_breath_particles").is_empty(), "Emitted flames clean up after interruption")
    qa._begin_fire(1)
    qa.skill_time = qa.FIRE_PREP
    qa.skill_aim[1] = Vector2(-100, 0)
    qa._release_fire(1)
    await create_timer(0.2).timeout
    for particle in get_nodes_in_group("fire_breath_particles"):
        check(cos(particle.rotation) < -0.8, "Flames travel toward the left")
    qa.cancel_skill()
    print("FIRE_BREATH_REPLACEMENT failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
