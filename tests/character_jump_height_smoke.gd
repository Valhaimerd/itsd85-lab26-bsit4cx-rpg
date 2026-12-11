extends SceneTree

const SCENE_PATH := "res://tests/fixtures/character_action_fixture.tscn"
const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]
const TARGET_NATIVE_PIXELS := 70.0
const TOLERANCE_NATIVE_PIXELS := 0.75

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
        if not qa.select_character(i):
            fail("Could not select " + NAMES[i])
            return
        await physics_frame
        await physics_frame
        var body: CharacterBody2D = qa.get_controlled_body()
        var sprite: AnimatedSprite2D = qa.get_selected_sprite()
        if not body.is_on_floor():
            fail(NAMES[i] + ": not grounded before jump")
            return
        var start_y := body.global_position.y
        var min_y := start_y
        var airborne := false
        Input.action_press("qa_jump")
        await physics_frame
        await physics_frame
        Input.action_release("qa_jump")
        for tick in range(180):
            await physics_frame
            min_y = minf(min_y, body.global_position.y)
            airborne = airborne or not body.is_on_floor()
            if airborne and body.is_on_floor():
                break
        if not airborne or not body.is_on_floor():
            fail(NAMES[i] + ": jump or landing failed")
            return
        var rise_native := (start_y - min_y) / sprite.scale.y
        print("JUMP_HEIGHT ", NAMES[i], " ", rise_native, " native pixels")
        if absf(rise_native - TARGET_NATIVE_PIXELS) > TOLERANCE_NATIVE_PIXELS:
            fail(NAMES[i] + ": expected 70 native pixels ± 0.75, got " + str(rise_native))
            return
    qa.select_character(0)
    await physics_frame
    await physics_frame
    var body: CharacterBody2D = qa.get_controlled_body()
    var was_airborne := false
    var takeoffs := 0
    Input.action_press("qa_jump")
    for tick in range(145):
        await physics_frame
        var is_airborne := not body.is_on_floor()
        if is_airborne and not was_airborne:
            takeoffs += 1
        was_airborne = is_airborne
    Input.action_release("qa_jump")
    if takeoffs < 2:
        fail("Holding jump must repeat after landing; observed " + str(takeoffs))
        return
    print("JUMP_HEIGHT_CHECK all eight classes reached 70 native pixels; held jump repeated; physics Hz=", Engine.physics_ticks_per_second)
    quit()
