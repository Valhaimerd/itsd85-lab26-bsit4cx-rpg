extends SceneTree

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func run() -> void:
    var qa = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    await create_timer(0.5).timeout
    var enemy = qa.get_node("TestEnemy")
    var before: int = enemy.hits
    qa._meteor_impact(enemy.global_position, 1.0)
    var rock: AnimatedSprite2D
    var burst: AnimatedSprite2D
    for child in qa.get_children():
        if child is AnimatedSprite2D and child.animation == "meteor_impact":
            rock = child
        if child is AnimatedSprite2D and child.animation == "meteor_explosion":
            burst = child
    check(is_instance_valid(rock), "Approved rock impact must remain")
    check(is_instance_valid(burst), "Approved separate explosion must play at impact")
    check(enemy.hits == before + 1, "Explosion must not add a second hit")
    check(qa.fire_status[enemy.get_instance_id()].burn_left > 0.0, "Meteor applies Burning")
    if is_instance_valid(burst):
        var frames: SpriteFrames = burst.sprite_frames
        check(frames.get_frame_count("meteor_explosion") == 8, "Explosion must use eight frames")
        check(not frames.get_animation_loop("meteor_explosion"), "Explosion must play once")
        check(is_equal_approx(burst.scale.x * qa.METEOR_EXPLOSION_PEAK_WIDTH, qa.METEOR_RADIUS * 2.0), "Explosion peak width must match this meteor's damage diameter")
        check(absf(burst.global_position.y + 24.0 * burst.scale.y - enemy.global_position.y) <= 0.1, "Scaled explosion must keep ground contact")
        await create_timer(0.9).timeout
        check(not is_instance_valid(burst), "Explosion must clean itself up")
    print("FIRE_METEOR_EXPLOSION failures: ", failures)
    qa.queue_free()
    quit(1 if failures else 0)
