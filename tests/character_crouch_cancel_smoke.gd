extends SceneTree

const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]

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
    for i in range(NAMES.size()):
        qa.select_character(i)
        await physics_frame
        await physics_frame
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        var body: CharacterBody2D = qa.get_controlled_body()
        body.position = Vector2(200, 560)
        await physics_frame
        await physics_frame
        var start_x := body.position.x
        Input.action_press("qa_dash")
        await physics_frame
        await physics_frame
        Input.action_release("qa_dash")
        if absf(body.velocity.x - 500.0) > 0.1 or sprite.animation != &"dash" or sprite.get_playing_speed() < 3.1:
            fail(NAMES[i] + ": dash speed or animation rate is wrong: " + str(body.velocity.x) + ", " + str(sprite.animation) + ", " + str(sprite.get_playing_speed()))
            return
        var dash_frames := {sprite.frame: true}
        for tick in range(24):
            if qa.transition != "dash":
                break
            dash_frames[sprite.frame] = true
            await physics_frame
        var dash_distance: float = body.position.x - start_x
        if dash_distance < 105.0 or dash_distance > 130.0:
            fail(NAMES[i] + ": dash travel changed too much: " + str(dash_distance))
            return
        if qa.transition == "dash" or sprite.animation == &"dash":
            fail(NAMES[i] + ": dash animation remained locked after travel: transition=" + str(qa.transition) + ", animation=" + str(sprite.animation) + ", time=" + str(qa.dash_left))
            return
        if not dash_frames.has(7):
            fail(NAMES[i] + ": dash did not display its final frame before ending: " + str(dash_frames.keys()))
            return
        Input.action_press("qa_right")
        await physics_frame
        await physics_frame
        if body.velocity.x <= 0.0 or sprite.animation != &"move":
            fail(NAMES[i] + ": could not move immediately after the dash")
            return
        Input.action_release("qa_right")
        await create_timer(0.1).timeout
        Input.action_press("qa_crouch")
        await create_timer(0.2).timeout
        if sprite.animation != &"sneak" or sprite.frame < 1 or sprite.get_playing_speed() <= 1.0:
            fail(NAMES[i] + ": faster crouch did not start")
            return
        var before := sprite.frame
        Input.action_release("qa_crouch")
        await physics_frame
        await physics_frame
        if sprite.animation != &"sneak" or sprite.get_playing_speed() >= 0 or absi(sprite.frame - before) > 1:
            fail(NAMES[i] + ": crouch release did not reverse the current pose")
            return
        before = sprite.frame
        Input.action_press("qa_crouch")
        await physics_frame
        await physics_frame
        if sprite.animation != &"sneak" or sprite.get_playing_speed() <= 0 or absi(sprite.frame - before) > 1 or not qa.crouched:
            fail(NAMES[i] + ": crouch re-press did not resume the current pose")
            return
        await create_timer(0.8).timeout
        Input.action_release("qa_crouch")
        await create_timer(0.2).timeout
        if sprite.animation != &"stand_up" or sprite.frame < 1 or sprite.get_playing_speed() <= 1.0:
            fail(NAMES[i] + ": faster stand-up did not start")
            return
        before = sprite.frame
        Input.action_press("qa_crouch")
        await physics_frame
        await physics_frame
        if sprite.animation != &"stand_up" or sprite.get_playing_speed() >= 0 or absi(sprite.frame - before) > 1 or not qa.crouched:
            fail(NAMES[i] + ": stand-up did not reverse from the current pose")
            return
        before = sprite.frame
        Input.action_release("qa_crouch")
        await physics_frame
        await physics_frame
        if sprite.animation != &"stand_up" or sprite.get_playing_speed() <= 0 or absi(sprite.frame - before) > 1 or qa.crouched:
            fail(NAMES[i] + ": stand-up did not resume the current pose")
            return
        Input.action_press("qa_crouch")
        await physics_frame
        await physics_frame
        await create_timer(0.5).timeout
        if qa.transition != "crouched" or not qa.crouched or sprite.frame != 0:
            fail(NAMES[i] + ": reversed stand-up did not hold its crouched pose")
            return
        Input.action_release("qa_crouch")
        await create_timer(0.8).timeout
        if qa.crouched or sprite.animation != &"idle":
            fail(NAMES[i] + ": standing did not complete")
            return
        Input.action_press("qa_crouch")
        await physics_frame
        Input.action_release("qa_crouch")
        await create_timer(0.5).timeout
        if qa.crouched or qa.transition != "" or sprite.animation != &"idle":
            fail(NAMES[i] + ": a very short crouch press got stuck")
            return
        if i == 0:
            Input.action_press("qa_crouch")
            await create_timer(0.2).timeout
            var blocker := StaticBody2D.new()
            var blocker_shape := CollisionShape2D.new()
            var rectangle := RectangleShape2D.new()
            rectangle.size = Vector2(80, 10)
            blocker_shape.shape = rectangle
            blocker.add_child(blocker_shape)
            qa.add_child(blocker)
            blocker.position = body.position + Vector2(0, -75)
            await physics_frame
            Input.action_release("qa_crouch")
            await create_timer(0.7).timeout
            if not qa.crouched or qa.transition != "crouched":
                fail("Overhead obstruction did not prevent a partial crouch from standing")
                return
            blocker.queue_free()
            await create_timer(0.8).timeout
            if qa.crouched or sprite.animation != &"idle":
                fail("Crouch did not recover after overhead obstruction was removed")
                return
        print("CROUCH_CANCEL ", NAMES[i], " dash, both reversals and short tap passed")
    qa.select_character(0)
    var runner: CharacterBody2D = qa.get_controlled_body()
    runner.position = Vector2(200, 560)
    await physics_frame
    await physics_frame
    Input.action_press("qa_right")
    Input.action_press("qa_dash")
    await physics_frame
    await physics_frame
    Input.action_release("qa_dash")
    var finished := false
    for tick in range(25):
        await physics_frame
        if qa.transition != "dash":
            finished = true
            if qa.get_selected_sprite().animation != &"move":
                fail("Holding movement left the dash animation locked at the end")
                return
            await physics_frame
            if absf(runner.velocity.x - 180.0) > 0.1:
                fail("Holding movement did not immediately resume walking after dash")
                return
            break
    Input.action_release("qa_right")
    if not finished:
        fail("Dash did not finish in the expected time")
        return
    print("DASH_CONTINUATION held movement resumes on the next physics tick")
    quit()
