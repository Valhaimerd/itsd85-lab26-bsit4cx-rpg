extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if not ResourceLoader.exists("res://scenes/qa/characters/ClassTerrainQA.tscn"):
        push_error("Warrior terrain scene is missing")
        quit(1)
        return
    var manager = load("res://scenes/qa/characters/ClassTerrainQA.tscn").instantiate()
    manager.initial_class = 0
    root.add_child(manager)
    await physics_frame
    var qa = manager.active
    if qa.get_node_or_null("TerrainVisuals") == null or qa.get_node_or_null("WarriorAudio") == null:
        push_error("Terrain visuals or updated Warrior audio missing")
        quit(1)
        return
    if qa.get_node_or_null("TerrainVisuals/HillSoilBacking") == null:
        push_error("Hill soil must back transparent slope edges")
        quit(1)
        return
    if qa.get_node_or_null("NearForest") == null or qa.get_node_or_null("PitBackWall") == null:
        push_error("Near forest or non-colliding pit wall is missing")
        quit(1)
        return
    if qa.get_node_or_null("FarForest") == null or qa.get_node("FarForest").texture == null:
        push_error("Far forest background is missing")
        quit(1)
        return
    var hud = qa.get_node("SkillHUD")
    if not is_instance_valid(hud.party_status) or not is_equal_approx(hud.charge_bar.position.y, 519.0):
        push_error("Warrior party HUD or charge bar placement missing")
        quit(1)
        return
    var b: CharacterBody2D = qa.body
    b.position = Vector2(1500, 400)
    qa._update_camera()
    if absf(qa.get_node("Camera2D").position.y - 350.0) > 0.01:
        push_error("Camera must follow Warrior with the terrain QA vertical offset")
        quit(1)
        return
    b.position = Vector2(3742,432)
    b.velocity = Vector2.ZERO
    await physics_frame
    await physics_frame
    if not b.is_on_floor() or qa.get_node("Camera2D").position.x < 2900:
        push_error("Extended right ground or camera is missing")
        quit(1)
        return
    b.position = Vector2(128,432)
    b.velocity = Vector2.ZERO
    await physics_frame
    Input.action_press("qa_right")
    var top := b.position.y
    for i in range(280):
        await physics_frame
        top = minf(top, b.position.y)
        if b.position.x > 610:
            break
    Input.action_release("qa_right")
    if b.position.x <= 610 or top > 320:
        push_error("Warrior failed to traverse hill")
        quit(1)
        return
    b.position = Vector2(768,415)
    b.velocity = Vector2.ZERO
    for i in range(60):
        await physics_frame
        if b.is_on_floor() and absf(b.position.y - 432) < 2:
            break
    if absf(b.position.y - 432) > 2:
        push_error("Warrior failed to land on platform")
        quit(1)
        return
    Input.action_press("qa_crouch")
    await physics_frame
    Input.action_release("qa_crouch")
    await physics_frame
    Input.action_press("qa_crouch")
    await physics_frame
    Input.action_release("qa_crouch")
    for i in range(100):
        await physics_frame
        if b.is_on_floor() and b.position.y > 540:
            break
    if absf(b.position.y - 560) > 2:
        push_error("Warrior failed to drop into pit")
        quit(1)
        return
    Input.action_press("qa_jump")
    await physics_frame
    await physics_frame
    Input.action_release("qa_jump")
    for i in range(120):
        await physics_frame
        if b.is_on_floor() and b.position.y < 450:
            break
    if absf(b.position.y - 432) > 2:
        push_error("Warrior failed to jump out of pit")
        quit(1)
        return
    print("WARRIOR_TERRAIN_REBUILD hill, platform, drop and jump passed")
    manager.queue_free()
    await process_frame
    quit(0)
