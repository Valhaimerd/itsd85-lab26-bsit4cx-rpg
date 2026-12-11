extends SceneTree

const CASTERS := [[4, "Priest"], [5, "Fire Mage"], [6, "Frost Mage"], [7, "Arcane Mage"]]

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func run_test() -> void:
    var qa = (load("res://tests/fixtures/character_action_fixture.tscn") as PackedScene).instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    for caster in CASTERS:
        for forward in [true, false]:
            qa.select_character(caster[0])
            var body: CharacterBody2D = qa.get_controlled_body()
            body.position = Vector2(450, 560)
            await physics_frame
            await physics_frame
            var sprite: AnimatedSprite2D = qa.get_selected_sprite()
            var cycles := [0]
            sprite.animation_looped.connect(func(): cycles[0] += 1)
            var movement := "qa_right" if forward else "qa_left"
            var expected := &"attack_move_forward" if forward else &"attack_move_backward"
            Input.action_press("qa_attack")
            await create_timer(0.15).timeout
            Input.action_press(movement)
            await create_timer(1.2).timeout
            if sprite.animation != expected or qa.transition != "attack" or cycles[0] < 1:
                fail(str(caster[1]) + " moving " + str(forward) + ": held attack did not loop; clip=" + str(sprite.animation) + ", transition=" + str(qa.transition) + ", loops=" + str(cycles[0]) + ", facing=" + str(qa.facing) + ", attack_facing=" + str(qa.attack_facing))
                return
            var reached_frame := false
            for tick in range(80):
                await physics_frame
                if sprite.frame == 2:
                    reached_frame = true
                    break
            if not reached_frame:
                fail(str(caster[1]) + ": did not reach an attack frame for release test")
                return
            Input.action_release("qa_attack")
            await physics_frame
            await physics_frame
            if qa.transition != "attack" or sprite.animation != expected:
                fail(str(caster[1]) + ": releasing cut the loop off before recovery")
                return
            await create_timer(1.2).timeout
            if qa.transition != "" or sprite.animation != &"move":
                fail(str(caster[1]) + ": attack did not finish and return to movement")
                return
            Input.action_release(movement)
            await physics_frame
            await physics_frame
        print("CASTER_MOVING_ATTACK ", caster[1], " forward/backward hold and recovery passed")
    quit()
