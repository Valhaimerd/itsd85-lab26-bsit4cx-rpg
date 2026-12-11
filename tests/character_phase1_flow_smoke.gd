extends SceneTree

const SCENE_PATH := "res://tests/fixtures/character_action_fixture.tscn"
const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func run_test() -> void:
    var qa := (load(SCENE_PATH) as PackedScene).instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    for i in range(NAMES.size()):
        qa.select_character(i)
        await physics_frame
        await physics_frame
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        var body: CharacterBody2D = qa.get_controlled_body()
        var x0 := body.position.x
        Input.action_press("qa_right")
        await create_timer(0.15).timeout
        if body.position.x <= x0 or sprite.animation != &"move":
            fail(NAMES[i] + ": movement or move animation failed")
            return
        Input.action_release("qa_right")
        await create_timer(0.08).timeout
        Input.action_press("qa_jump")
        await create_timer(0.10).timeout
        Input.action_release("qa_jump")
        if body.is_on_floor() or sprite.animation != &"jump":
            fail(NAMES[i] + ": jump failed")
            return
        await create_timer(1.0).timeout
        if not body.is_on_floor():
            fail(NAMES[i] + ": landing failed")
            return
        Input.action_press("qa_crouch")
        await create_timer(1.15).timeout
        if sprite.animation != &"sneak" or not qa.crouched:
            fail(NAMES[i] + ": crouch did not hold")
            return
        var crouch_x := body.position.x
        Input.action_press("qa_right")
        await create_timer(0.12).timeout
        Input.action_release("qa_right")
        if absf(body.position.x - crouch_x) > 0.01:
            fail(NAMES[i] + ": crouched character moved horizontally")
            return
        Input.action_release("qa_crouch")
        await create_timer(1.15).timeout
        if qa.crouched or sprite.animation != &"idle":
            fail(NAMES[i] + ": stand-up did not recover")
            return
        Input.action_press("qa_attack")
        await create_timer(0.12).timeout
        if sprite.animation != (&"bow_draw" if i == 2 else &"attack"):
            fail(NAMES[i] + ": basic attack did not start")
            return
        if i == 2:
            await create_timer(0.85).timeout
            if sprite.animation != &"aim_hold_forward":
                fail("Archer: full draw did not enter aim hold")
                return
            Input.action_press("qa_jump")
            await create_timer(0.08).timeout
            Input.action_release("qa_jump")
            if sprite.animation != &"aim_hold_up":
                fail("Archer: upward aim pose failed")
                return
            Input.action_press("qa_crouch")
            await create_timer(0.08).timeout
            Input.action_release("qa_crouch")
            if sprite.animation != &"aim_hold_down":
                fail("Archer: downward aim pose failed")
                return
            Input.action_release("qa_attack")
            await create_timer(0.08).timeout
            if sprite.animation != &"bow_release":
                fail("Archer: held shot did not release")
                return
        else:
            Input.action_release("qa_attack")
        await create_timer(1.0).timeout
        Input.action_press("qa_dash")
        await create_timer(0.1).timeout
        Input.action_release("qa_dash")
        if sprite.animation != &"dash":
            fail(NAMES[i] + ": dash did not start")
            return
        await create_timer(0.9).timeout
        if not qa.request_down():
            fail(NAMES[i] + ": grounded down was rejected")
            return
        await create_timer(0.9).timeout
        if sprite.animation != &"downed_loop" or not qa.request_revive():
            fail(NAMES[i] + ": downed loop or revive entry failed")
            return
        await create_timer(0.9).timeout
        if sprite.animation != &"idle":
            fail(NAMES[i] + ": revive did not return to idle")
            return
        print("PHASE1_FLOW ", NAMES[i], " movement, jump, crouch, attack, dash, down and revive passed")
    qa.select_character(1)
    await physics_frame
    await physics_frame
    Input.action_press("qa_attack")
    await create_timer(0.3).timeout
    var rogue: AnimatedSprite2D = qa.get_selected_sprite()
    var old_frame := rogue.frame
    Input.action_press("qa_left")
    await create_timer(0.05).timeout
    if rogue.animation != &"attack_move_backward" or rogue.flip_h or rogue.frame < old_frame:
        fail("Rogue: backward attack phase/facing was not preserved")
        return
    Input.action_release("qa_left")
    Input.action_release("qa_attack")
    qa.select_character(4)
    await physics_frame
    await physics_frame
    Input.action_press("qa_right")
    Input.action_press("qa_attack")
    await create_timer(0.08).timeout
    var priest: AnimatedSprite2D = qa.get_selected_sprite()
    if priest.animation != &"attack_move_forward":
        fail("Priest: forward moving attack did not start")
        return
    Input.action_release("qa_attack")
    Input.action_release("qa_right")
    print("PHASE1_FLOW_CHECK all eight classes; Rogue phase/facing and Priest forward attack passed")
    quit()
