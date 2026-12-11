extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    scene.switch_class(3)
    scene.select_monster(4)
    if is_instance_valid(scene.monster_manager.leshen_ai):
        for phase in range(3): scene.monster_manager.monster_owner._on_finished()
    else:
        scene.monster_manager._finish_appearance()
    await physics_frame
    var wisp = scene.monster_manager.monster_owner
    wisp.global_position = scene.active.body.global_position + Vector2(60,0)
    scene.active.active_slot = 1
    scene.active.locked_recipient = wisp
    var before: float = wisp.health
    scene.active._deliver_cast()
    assert(wisp.health < before, "Paladin purge must still damage wisp")
    assert(wisp.statuses.has_status("stun"), "Paladin purge must stun Wisp")
    scene.select_monster(5)
    if is_instance_valid(scene.monster_manager.leshen_ai):
        for phase in range(3): scene.monster_manager.monster_owner._on_finished()
    else:
        scene.monster_manager._finish_appearance()
    var mushroom = scene.monster_manager.monster_owner
    mushroom.get_node("WolfHurtbox").add_child(AnimatedSprite2D.new())
    await physics_frame
    assert(mushroom.get_damage_bounds().size.x > 0)
    mushroom._hold_attack_range(Vector2(60,0))
    scene.select_monster(3)
    if is_instance_valid(scene.monster_manager.leshen_ai):
        for phase in range(3): scene.monster_manager.monster_owner._on_finished()
    else:
        scene.monster_manager._finish_appearance()
    var spider = scene.monster_manager.monster_owner
    spider.get_node("WolfHurtbox").add_child(AnimatedSprite2D.new())
    assert(spider.get_damage_bounds().size.x > 0)
    print("Paladin hit and hurtbox effect children passed")
    scene.free()
    quit()
