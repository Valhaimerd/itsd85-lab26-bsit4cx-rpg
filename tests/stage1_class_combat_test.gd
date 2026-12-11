extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        var enemies: Array = []
        for enemy_index in range(2):
            var manager = load("res://scripts/game_terrain_monsters.gd").new()
            stage.add_child(manager)
            manager.spawn(0, stage.player, false)
            manager._finish_appearance()
            manager.monster_owner.global_position = stage.player.body.global_position + Vector2(70 + enemy_index * 25, 0)
            enemies.append(manager.monster_owner)
        for frame in range(8): await physics_frame
        var health: float = enemies[0].health + enemies[1].health
        if index in [1, 2]:
            stage.player.set_attack_aim(Vector2(1.0, 0.5))
        Input.action_press("qa_attack")
        for frame in range(45): await physics_frame
        Input.action_release("qa_attack")
        for frame in range(45): await physics_frame
        if enemies[0].health + enemies[1].health >= health:
            printerr("No basic attack damage for class ", index)
            stage.free()
            quit(1)
            return
        stage.free()
    if not await check_penance_on_leshen():
        quit(1)
        return
    print("STAGE1_CLASS_COMBAT_OK")
    quit()

func check_penance_on_leshen() -> bool:
    var stage := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    root.add_child(stage)
    if not stage.activate_character(4):
        stage.queue_free()
        return false
    var priest: Node = stage.player
    priest.set_physics_process(false)
    var manager := preload("res://scripts/game_terrain_monsters.gd").new()
    manager.stage_world = stage
    stage.add_child(manager)
    var rules := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd").get_rules(0)
    manager.spawn(10, priest, false, Vector2(1152, 1279), false, rules)
    var boss: Node = manager.monster_owner
    boss.set_physics_process(false)
    manager._finish_appearance()
    boss.facing = 1
    boss._update_damage_area()
    var horn: Vector2 = boss.damage_area.get_child(0).global_position
    priest.facing = -1
    for start_inside: bool in [false, true]:
        priest.body.global_position = horn - priest._staff_tip_offset() if start_inside else Vector2(1450, 1279)
        await physics_frame
        await physics_frame
        var origin: Vector2 = priest.body.global_position + priest._staff_tip_offset()
        priest._begin_cast(1)
        priest.skill_aim[1] = Vector2.LEFT * 100.0 if start_inside else (horn - origin).normalized() * 100.0
        priest._update_camera_and_pointer(0.01)
        var predicted: Vector2 = priest.powder_guide.impact_position
        var guide_hit: bool = priest.powder_guide.impact_found
        var health: float = boss.health
        var shield: float = priest._state(priest.body).shield
        var contacts: Array[Vector2] = []
        var bolt: Node = priest._launch_bolt()
        bolt.impacted.connect(func(point: Vector2, collider: Object):
            if collider == boss.damage_area: contacts.append(point))
        for frame in range(45):
            await physics_frame
            if not is_instance_valid(bolt): break
        if contacts.size() != 1 or not is_equal_approx(boss.health, health - 5.0) or not is_equal_approx(priest._state(priest.body).shield, shield + 4.0):
            push_error("Penance on Leshen, inside=%s: %d hurtbox contacts, damage %.1f, absorption %.1f" % [start_inside, contacts.size(), health - boss.health, priest._state(priest.body).shield - shield])
            stage.queue_free()
            return false
        if not guide_hit or contacts[0].distance_to(predicted) >= 1.0:
            push_error("Penance guide disagreed with Leshen contact, inside=%s" % start_inside)
            stage.queue_free()
            return false
        priest._cancel_cast()
    print("STAGE1_PENANCE_LESHEN_OK")
    stage.queue_free()
    await process_frame
    return true
