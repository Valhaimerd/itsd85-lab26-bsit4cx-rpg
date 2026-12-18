extends SceneTree

const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MONSTERS := preload("res://scripts/game_terrain_monsters.gd")
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const TARGET := preload("res://scripts/projectile_enemy_target.gd")
const HIT := preload("res://scripts/class_hit_knockback.gd")
const CONTACT := Vector2(1152, 1279)
const PROJECTILES := [
    [0, "axe", 16.0],
    [1, "dagger", 6.0],
    [2, "basic", 10.0],
    [2, "barrage", 12.0],
    [2, "power", 10.0],
    [2, "rain", 10.0],
    [4, "penance", 5.0],
    [5, "fireball", 14.0],
    [6, "icicle", 13.0],
    [6, "lance", 28.0],
    [6, "shard", 4.0],
    [7, "missile", 4.0],
]
const NAMES := ["Wolf", "Boar", "Treant", "Giant Spider", "Wisp", "Mushroom Folk", "Golem",
    "Troll", "Moss Monster", "Goblin", "Leshen"]

var failures := 0
var shots_checked := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for index in [0, 1, 2, 4, 5, 6, 7]:
        var stage := make_stage(index)
        var actor: Node = stage.player
        for species in NAMES.size():
            var manager := spawn(stage, species)
            var enemy: Node2D = manager.monster_owner
            var area: Area2D = enemy.get_node("DamageArea" if species == 10 else "WolfHurtbox")
            check(area.collision_layer == 0, NAMES[species] + " is protected during appearance")
            manager._finish_appearance()
            enemy.set_physics_process(false)
            await physics_frame
            await physics_frame
            var part: CollisionShape2D = area.get_child(0)
            if index == 0:
                check_receiving_shapes(enemy, area)
                if species == 3:
                    check_guest_spider_facing(enemy)
            for shot in PROJECTILES:
                if shot[0] == index:
                    enemy.global_position = CONTACT
                    prep_hit(actor, enemy)
                    await projectile_hit(actor, enemy, part.global_position, shot[1], shot[2], species)
            manager.queue_free()
            await process_frame
        stage.queue_free()
        await process_frame
    await check_edges()
    print("STAGE1_MONSTER_SKILL_CONTACTS shots=", shots_checked, " failures=", failures)
    quit(1 if failures else 0)

func make_stage(index: int) -> Node:
    var stage := STAGE.instantiate()
    root.add_child(stage)
    current_scene = stage
    stage.activate_character(index)
    stage.player.set_physics_process(false)
    stage.player.body.global_position = CONTACT - Vector2(170, 0)
    return stage

func spawn(stage: Node, species: int) -> Node2D:
    var manager := MONSTERS.new()
    manager.stage_world = stage
    stage.add_child(manager)
    manager.spawn(species, stage.player, false, CONTACT, false, SCENARIOS.get_rules(0))
    return manager

func prep_hit(actor: Node, enemy: Node2D) -> void:
    enemy.health = 1000.0
    enemy.statuses.clear_all()
    var movement := enemy.get_node_or_null("ClassHitKnockback")
    if movement: movement.free()
    if actor.selected == 2:
        actor.marked.clear()
    if actor.selected == 7:
        actor.fissile_cooldown = 3.0

func check_receiving_shapes(enemy: Node2D, area: Area2D) -> void:
    check(area.collision_layer == 4 and area.get_child_count() > 0, "Active monster exposes its receiving area")
    var space := area.get_world_2d().direct_space_state
    for part in area.get_children():
        var query := PhysicsPointQueryParameters2D.new()
        query.position = part.global_position
        query.collision_mask = 4
        query.collide_with_areas = true
        check(space.intersect_point(query).any(func(hit: Dictionary): return TARGET.enemy_from_collider(hit.collider) == enemy),
            "Each receiving shape resolves to the owning monster")

func check_guest_spider_facing(enemy: Node2D) -> void:
    var game := preload("res://scripts/multiplayer/lan_match.gd").new()
    game.mobs[2] = enemy
    var sprite: AnimatedSprite2D = enemy.sprite
    game._apply_monster([2, enemy.global_position, sprite.animation, sprite.frame, sprite.frame_progress, true,
        Color.WHITE, Color.WHITE, true, false, enemy.health, 0.0, sprite.position, sprite.scale])
    check(enemy.get_node("WolfHurtbox/SpiderHead").position.x == -52.0, "A LAN guest mirrors Giant Spider's head hurtbox")
    game.free()

func projectile_hit(actor: Node, enemy: Node2D, point: Vector2, kind: String, damage: float, species: int) -> void:
    var origin := point - Vector2(100, 7)
    var shot: Node2D
    match kind:
        "axe":
            shot = preload("res://scripts/warrior_test_projectile.gd").new()
            actor.add_child(shot)
            shot.launch(actor, origin, Vector2.RIGHT * 700.0, 1.0)
        "dagger":
            shot = preload("res://scripts/rogue_test_projectile.gd").new()
            actor.add_child(shot)
            shot.launch(actor, origin, Vector2.RIGHT * 700.0, "dagger")
        "basic", "barrage", "power":
            shot = preload("res://scripts/archer_test_projectile.gd").new()
            actor.add_child(shot)
            shot.launch(actor, origin, Vector2.RIGHT * 700.0, kind)
        "rain":
            shot = preload("res://scripts/archer_test_projectile.gd").new()
            actor.add_child(shot)
            shot.launch(actor, CONTACT - Vector2(0, 235), Vector2.DOWN * 1000.0, kind, CONTACT.y + 1.0)
        "penance":
            shot = preload("res://scripts/priest_penance_bolt.gd").new()
            actor.add_child(shot)
            shot.launch(actor, point - Vector2(100, 0), Vector2.RIGHT)
        "fireball":
            shot = preload("res://scripts/fire_test_effect.gd").new()
            actor.add_child(shot)
            shot.launch(actor, "fireball", point - Vector2(100, 0), Vector2.RIGHT)
        "icicle", "lance":
            shot = preload("res://scripts/frost_projectile.gd").new()
            actor.add_child(shot)
            shot.launch(actor, kind, 0 if kind == "icicle" else 2, point - Vector2(100, 0), Vector2.RIGHT, 1.0)
        "shard":
            shot = preload("res://scripts/frost_projectile.gd").new()
            actor.add_child(shot)
            shot.launch_shard(actor, CONTACT - Vector2(0, 220), actor._storm_area(CONTACT + Vector2(0, 1)), {"active": true}, 1)
        "missile":
            shot = preload("res://scripts/arcane_missile.gd").new()
            actor.add_child(shot)
            shot.launch(actor, point - Vector2(90, 0), enemy, Vector2.RIGHT)
    for step in range(31):
        await physics_frame
        if not is_instance_valid(shot): break
    check(is_equal_approx(1000.0 - enemy.health, damage),
        "%s on %s expected %.1f damage, got %.1f" % [kind, NAMES[species], damage, 1000.0 - enemy.health])
    shots_checked += 1
    if is_instance_valid(shot): shot.queue_free()

func check_edges() -> void:
    var hurtbox := preload("res://scripts/combat_hurtbox.gd")
    check(hurtbox.overlaps_fan(Rect2(100, 35, 80, 30), Vector2.ZERO, Vector2.RIGHT, 360.0, 0.30),
        "Fire Breath detects a rectangle crossing the side of its fan")
    check(not hurtbox.overlaps_fan(Rect2(100, 65, 80, 30), Vector2.ZERO, Vector2.RIGHT, 360.0, 0.30),
        "Fire Breath misses fully outside the fan")
    var stage := make_stage(5)
    var actor: Node = stage.player
    var manager := spawn(stage, 3)
    manager._finish_appearance()
    var enemy: Node2D = manager.monster_owner
    enemy.set_physics_process(false)
    enemy.get_node("WolfHurtbox/SpiderHead").position.x = 52
    await physics_frame
    actor._fireball_impact(CONTACT + Vector2(65, -130))
    check(enemy.health == 30.0, "Fireball must not splash the gap above Giant Spider's head")
    var wall := preload("res://scripts/fire_test_effect.gd").new()
    actor.add_child(wall)
    wall.launch(actor, "wall", CONTACT + Vector2(80, -68))
    await physics_frame
    await physics_frame
    check(enemy.health == 30.0, "Wall of Flames must not damage the gap above Giant Spider's head")
    wall.queue_free()
    actor.body.global_position = CONTACT + Vector2(50, -72)
    check(not HIT.overlaps(actor.body, enemy, 1, 0, 12, -6, 0), "A melee swing must miss above Giant Spider's head")
    manager.queue_free()
    await process_frame
    manager = spawn(stage, 6)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    await physics_frame
    var initial_health: float = enemy.health
    actor._meteor_impact(CONTACT + Vector2(170, -65))
    check(is_equal_approx(initial_health - enemy.health, 16.0), "Meteor must damage the near edge of Golem's hurtbox")
    var staff_offset: Vector2 = actor._staff_tip_global() - actor.body.global_position
    actor.body.global_position = CONTACT + Vector2(-390, -65) - staff_offset
    actor.fire_direction = Vector2.RIGHT
    actor.fire_fan_tick = 0.0
    actor.fire_emission_timer = 1.0
    actor.skill_time = 0.0
    actor.transition = "rogue_fire_fan"
    actor._clear_burning()
    var before: float = enemy.health
    actor._step_skill(1.0 / 60.0)
    check(is_equal_approx(enemy.health, before - 4.0), "Fire Breath reaches the edge of Golem's hurtbox")
    manager.queue_free()
    await process_frame
    manager = spawn(stage, 4)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    actor.body.global_position = CONTACT - Vector2(70, 0)
    check(not HIT.overlaps(actor.body, enemy, 1, 35, 100, -6, 0),
        "A ground-level attack must miss below Wisp's receiving shape")
    stage.queue_free()
    await process_frame

    stage = make_stage(4)
    actor = stage.player
    manager = spawn(stage, 7)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    await physics_frame
    var troll_health: float = enemy.health
    actor.penance_impact(CONTACT + Vector2(120, -115), null)
    check(is_equal_approx(troll_health - enemy.health, 5.0), "Penance splash must hit the upper edge of Troll's hurtbox for five damage")
    stage.queue_free()
    await process_frame

    stage = make_stage(3)
    actor = stage.player
    manager = spawn(stage, 7)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    actor.body.global_position = CONTACT + Vector2(155, -115)
    initial_health = enemy.health
    actor._drop_hammer(actor.body)
    await create_timer(0.44, true, true).timeout
    check(is_equal_approx(initial_health - enemy.health, 14.0), "Divine Oath must hit the upper edge of Troll's hurtbox")
    stage.queue_free()
    await process_frame

    stage = make_stage(7)
    actor = stage.player
    manager = spawn(stage, 6)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    await physics_frame
    var missile := preload("res://scripts/arcane_missile.gd").new()
    actor.add_child(missile)
    actor.fissile_cooldown = 3.0
    initial_health = enemy.health
    missile.launch(actor, CONTACT + Vector2(0, -58), enemy, Vector2.RIGHT)
    await physics_frame
    await physics_frame
    check(is_equal_approx(initial_health - enemy.health, 4.0), "Arcane Missiles must register a launch inside Golem's hurtbox")
    manager.queue_free()
    await process_frame
    manager = spawn(stage, 10)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    actor.fissile_cooldown = 3.0
    var horn: Vector2 = enemy.damage_area.get_child(0).global_position
    actor.body.global_position = horn + Vector2(65.0, 40.0)
    actor._perform_blink(Vector2.RIGHT)
    check(enemy.health == 588.0, "Burst Blink must hit Leshen's upper hurtbox once at the departure point")
    var primary := spawn(stage, 0)
    primary._finish_appearance()
    primary.monster_owner.set_physics_process(false)
    primary.monster_owner.global_position = horn + Vector2(65.0, 40.0)
    actor.fissile_cooldown = 0.0
    var before_fissile: float = enemy.health
    actor._arcane_hit(primary.monster_owner, 14.0)
    check(enemy.health == before_fissile - 8.0, "Fissile Magic splash must hit Leshen's upper hurtbox")
    stage.queue_free()
    await process_frame

    stage = make_stage(1)
    actor = stage.player
    manager = spawn(stage, 6)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    actor.body.global_position = CONTACT - Vector2(110.0, 0)
    await physics_frame
    actor.body.move_and_collide(Vector2(0, 2))
    actor.body.velocity.y = 1.0
    actor.body.move_and_slide()
    initial_health = enemy.health
    check(actor._commit_skill(0, Vector2.RIGHT, Vector2.ZERO), "Rogue can start Swipe on flat ground")
    actor._step_skill(1.0 / 60.0)
    check(is_equal_approx(initial_health - enemy.health, 14.0), "Swipe hits the edge of Golem one time")
    stage.queue_free()
    await process_frame

    stage = make_stage(0)
    actor = stage.player
    manager = spawn(stage, 6)
    manager._finish_appearance()
    enemy = manager.monster_owner
    enemy.set_physics_process(false)
    actor.body.global_position = CONTACT + Vector2(20, 0)
    actor.facing = 1
    await physics_frame
    initial_health = enemy.health
    actor._deliver_basic_hit()
    check(is_equal_approx(initial_health - enemy.health, 14.0), "Warrior axe must hit Golem's hurtbox in front of the swing")
    stage.queue_free()
    await process_frame

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
