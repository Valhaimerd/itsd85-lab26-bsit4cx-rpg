extends SceneTree

const ARENA = preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const INPUTS := [&"qa_skill_weapon", &"qa_skill_1", &"qa_skill_2", &"qa_skill_3"]

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena := ARENA.instantiate()
    arena.initial_class = 6
    root.add_child(arena)
    current_scene = arena
    await create_timer(0.25).timeout
    var actor: Node = arena.active
    for facing in [1, -1]:
        for slot in INPUTS.size():
            actor.skill_cooldowns[slot] = 0.0
            actor.facing = facing
            actor.current.flip_h = facing < 0
            actor.set_skill_aim(slot, Vector2(facing * 80, 0), actor.body.global_position + Vector2(facing * 80, -10))
            Input.action_press(INPUTS[slot])
            await create_timer(0.08).timeout
            check_attachment(actor, slot, facing, actor.FORMATIONS[slot])
            await create_timer(0.8).timeout
            check_attachment(actor, slot, facing, actor.HOLDS[slot])
            if slot in [0, 2]:
                check_launch(actor, slot, facing)
            actor.cancel_skill()
            Input.action_release(INPUTS[slot])
            await process_frame
            check(not is_instance_valid(actor.frost_fx), "Cancel removes the staff miniature")
    arena.queue_free()
    await process_frame
    print("FROST_STAFF_FORMATION failures: ", failures)
    quit(1 if failures else 0)

func check_attachment(actor: Node, slot: int, facing: int, animation: String) -> void:
    var effect := actor.frost_fx as AnimatedSprite2D
    check(is_instance_valid(effect) and effect.animation == animation, "%s plays during the cast" % animation)
    if not is_instance_valid(effect):
        return
    var sprite := actor.current as AnimatedSprite2D
    var frame := sprite.frame
    var y := (30.0 if frame == 0 else 29.0) if sprite.animation == &"cast_enter" else (29.0 if frame == 1 else 29.5)
    var pearl := Vector2((20.0 + sprite.offset.x) * facing, y - 32.0 + sprite.offset.y)
    var blizzard_hold: bool = slot == 3 and animation == actor.HOLDS[3]
    var visual_pivot := Vector2(0, -4) if blizzard_hold else Vector2.ZERO
    var scale_factor := 1.0 if blizzard_hold else 2.0
    check(effect.flip_h == (facing < 0), "%s follows the casting direction" % animation)
    check(effect.scale.is_equal_approx(Vector2.ONE * scale_factor), "%s has its intended casting scale" % animation)
    check(effect.to_global(visual_pivot).is_equal_approx(sprite.to_global(pearl)), "%s stays centered on the staff pearl in both directions" % animation)

func check_launch(actor: Node, slot: int, facing: int) -> void:
    var miniature: AnimatedSprite2D = actor.frost_fx
    if not is_instance_valid(miniature):
        return
    var core := Vector2(0.0, -1.0)
    if slot == 0:
        core = Vector2(facing * 0.5 if miniature.frame in [2, 4] else 0.0, 0.0)
    var expected := miniature.to_global(miniature.offset + core)
    actor._update_camera_and_pointer(0.0)
    check(actor.powder_guide.visible and actor.powder_guide.global_position.is_equal_approx(expected),
        "%s aim begins at the held spell when facing %d" % [miniature.animation, facing])
    var animation := miniature.animation
    var child_count := actor.get_child_count()
    actor._release_frost(slot)
    check(actor.get_child_count() == child_count + 1, "%s releases a projectile" % animation)
    var projectile := actor.get_child(-1) as Node2D
    if is_instance_valid(projectile) and projectile.get_script() == preload("res://scripts/frost_projectile.gd"):
        check(projectile.global_position.is_equal_approx(expected),
            "%s projectile starts at the visible core when facing %d" % [animation, facing])
        projectile.queue_free()
    else:
        check(false, "%s is missing its projectile" % animation)

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)
