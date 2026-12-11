extends SceneTree

const NAMES := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]

func _initialize() -> void:
    run_test.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func run_test() -> void:
    var qa := (load("res://tests/fixtures/character_action_fixture.tscn") as PackedScene).instantiate()
    root.add_child(qa)
    current_scene = qa
    await process_frame
    if qa.get_node_or_null("SoftPlatform") == null or qa.get_node_or_null("Elevation") == null:
        fail("QA terrain requires both a one-way platform and a solid elevation")
        return
    for i in range(NAMES.size()):
        qa.select_character(i)
        var body: CharacterBody2D = qa.get_controlled_body()
        body.global_position = Vector2(795, 560)
        await physics_frame
        await physics_frame
        Input.action_press("qa_jump")
        await physics_frame
        await physics_frame
        Input.action_release("qa_jump")
        var crossed := false
        for tick in range(100):
            await physics_frame
            crossed = crossed or body.global_position.y < 432
            if crossed and body.is_on_floor():
                break
        if not crossed or not body.is_on_floor() or absf(body.global_position.y - 432) > 2:
            fail(NAMES[i] + ": failed to jump through and land on one-way platform")
            return
        Input.action_press("qa_crouch")
        await physics_frame
        Input.action_release("qa_crouch")
        await physics_frame
        if not body.is_on_floor() or absf(body.global_position.y - 432) > 2:
            fail(NAMES[i] + ": a single down press dropped through the platform")
            return
        Input.action_press("qa_crouch")
        await physics_frame
        Input.action_release("qa_crouch")
        for tick in range(90):
            await physics_frame
            if body.global_position.y > 540 and body.is_on_floor():
                break
        if not body.is_on_floor() or absf(body.global_position.y - 560) > 2:
            fail(NAMES[i] + ": double-down did not drop to solid ground")
            return
        print("TERRAIN_PLATFORM ", NAMES[i], " passed")
        qa.select_character(i)
        body.global_position = Vector2(960, 560)
        await physics_frame
        await physics_frame
        Input.action_press("qa_jump")
        Input.action_press("qa_right")
        await physics_frame
        await physics_frame
        Input.action_release("qa_jump")
        for tick in range(100):
            await physics_frame
            if body.global_position.x >= 1040:
                Input.action_release("qa_right")
            if body.is_on_floor() and body.global_position.y < 500:
                break
        Input.action_release("qa_right")
        if not body.is_on_floor() or absf(body.global_position.y - 448) > 2:
            fail(NAMES[i] + ": solid elevation could not be reached by jumping")
            return
        print("TERRAIN_ELEVATION ", NAMES[i], " passed")
    quit()
