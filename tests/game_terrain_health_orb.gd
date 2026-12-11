extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var scene = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    scene.initial_class = 0
    root.add_child(scene)
    await process_frame
    scene.select_monster(0)
    var manager = scene.monster_manager
    manager._finish_appearance()
    manager.health_orb_drop_chance = 1.0
    var ground_y: float = manager.monster_owner.global_position.y
    manager.monster_owner.receive_test_hit(1000)
    await process_frame
    await process_frame
    var orb = scene.get_node_or_null("HealthOrb")
    assert(orb != null, "Defeat should drop one orb")
    assert(absf(orb.launch_position.y - (ground_y - orb.RADIUS - 1.0)) < 2.0, "Orb starts on the ground")
    assert(is_equal_approx(orb.get_node("OrbLight").energy, 0.4) and is_equal_approx(orb.get_node("OrbLight").texture_scale, 0.6) and orb.velocity.y < 0.0, "Orb launches with red light")
    scene.active.test_health = 85.0
    scene.active.body.global_position = orb.global_position + Vector2(0, 45)
    var launch_y: float = orb.global_position.y
    for i in range(15): await physics_frame
    assert(is_instance_valid(orb) and scene.active.test_health == 85.0, "Pickup is locked during launch")
    assert(orb.global_position.y < launch_y and orb.pickup_delay > 0.0, "Orb rises during pickup delay")
    scene.active.body.global_position.x -= 1000.0
    for i in range(180): await physics_frame
    assert(orb.bounce_count == 3 and orb.is_on_floor(), "Orb should settle after three bounces")
    scene.active.test_health = 85.0
    scene.active.body.global_position = orb.global_position + Vector2(-150, 45)
    var outside_x: float = orb.global_position.x
    for i in range(4): await physics_frame
    assert(is_equal_approx(orb.global_position.x, outside_x), "Player outside attraction range must not attract orb")
    scene.active.body.global_position = orb.global_position + Vector2(-55, 45)
    var start_x: float = orb.global_position.x
    for i in range(8): await physics_frame
    assert(orb.global_position.x < start_x, "Nearby injured player should attract orb")
    orb.global_position = scene.active.body.global_position + Vector2(0,-45)
    await physics_frame
    await process_frame
    assert(is_equal_approx(scene.active.max_health, 140.0), "Arena Warrior uses his new max HP")
    assert(is_equal_approx(scene.active.test_health, 99.0), "Pickup should heal 10 percent of Warrior’s max HP")
    assert(not is_instance_valid(orb) or orb.is_queued_for_deletion())
    var heal_fx = scene.active.body.get_node_or_null("HealthOrbHealEffect")
    assert(is_instance_valid(heal_fx) and heal_fx.sprite_frames.get_frame_count("default") == 8, "Pickup shows the Purge Heal visual")
    assert(heal_fx.position == Vector2(0, -52) and heal_fx.get_parent() == scene.active.body, "Healing visual follows the character")
    heal_fx.animation_finished.emit()
    await process_frame
    assert(not is_instance_valid(heal_fx), "Healing visual cleans itself up")
    scene.select_monster(0)
    scene.monster_manager._finish_appearance()
    scene.monster_manager.health_orb_drop_chance = 0.0
    scene.monster_manager.monster_owner.receive_test_hit(1000)
    await process_frame
    await process_frame
    assert(scene.get_node_or_null("HealthOrb") == null)
    var expiry_orb = load("res://scripts/game_terrain_health_orb.gd").new()
    expiry_orb.arena = weakref(scene)
    scene.add_child(expiry_orb)
    expiry_orb.set_physics_process(false)
    scene.active.test_health = scene.active.max_health
    expiry_orb.age = 6.9
    expiry_orb._physics_process(0.1)
    assert(is_equal_approx(expiry_orb.self_modulate.a, 1.0), "Orb is opaque until 7 seconds")
    expiry_orb._physics_process(1.5)
    assert(is_equal_approx(expiry_orb.self_modulate.a, 0.5) and is_equal_approx(expiry_orb.get_node("OrbLight").energy, 0.2), "Orb and light fade together")
    expiry_orb._physics_process(1.5)
    assert(expiry_orb.is_queued_for_deletion(), "Orb disappears at 10 seconds")
    print("Health orb drop, bounces and pickup passed")
    scene.free()
    quit()
