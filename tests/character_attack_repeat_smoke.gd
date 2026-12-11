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
        var body: CharacterBody2D = qa.get_controlled_body()
        body.position = Vector2(200, 560)
        await physics_frame
        await physics_frame
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        var cycles := [0]
        sprite.animation_finished.connect(func(): cycles[0] += 1)
        sprite.animation_looped.connect(func(): cycles[0] += 1)
        if i == 2:
            Input.action_press("qa_kick")
        else:
            Input.action_press("qa_attack")
        await create_timer(2.2).timeout
        var expected := &"kick" if i == 2 else &"attack"
        if sprite.animation != expected or cycles[0] < 2:
            fail(NAMES[i] + ": holding action did not repeat, clip=" + str(sprite.animation) + ", cycles=" + str(cycles[0]))
            return
        Input.action_release("qa_kick" if i == 2 else "qa_attack")
        await create_timer(1.1).timeout
        if sprite.animation != &"idle" or qa.transition != "":
            fail(NAMES[i] + ": release did not finish the current action")
            return
        print("ATTACK_REPEAT ", NAMES[i], " held action repeated and released")
    qa.select_character(4)
    qa.get_controlled_body().position = Vector2(200, 560)
    await physics_frame
    await physics_frame
    Input.action_press("qa_right")
    Input.action_press("qa_attack")
    await create_timer(0.15).timeout
    var priest: AnimatedSprite2D = qa.get_selected_sprite()
    if priest.animation != &"attack_move_forward" or qa.get_controlled_body().velocity.x <= 0:
        fail("Priest cannot attack while moving forward")
        return
    Input.action_release("qa_right")
    Input.action_release("qa_attack")
    await create_timer(1.2).timeout
    qa.select_character(2)
    await physics_frame
    await physics_frame
    Input.action_press("qa_attack")
    await create_timer(1.2).timeout
    if qa.get_selected_sprite().animation != &"aim_hold_forward":
        fail("Holding Archer's bow did not stay in the aim hold")
        return
    Input.action_release("qa_attack")
    await create_timer(0.1).timeout
    if qa.get_selected_sprite().animation != &"bow_release":
        fail("Releasing Archer's held bow did not start release")
        return
    print("ATTACK_REPEAT_CHECK priest moving attack and Archer bow behavior passed")
    quit()
