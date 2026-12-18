extends SceneTree

const ARENA := preload("res://tests/fixtures/set1_mobs_mechanics.tscn")
const ARCHER := preload("res://tests/fixtures/class_qa/ArcherSkillQA.tscn")

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
        quit(1)
    return condition

func run() -> void:
    var arena = ARENA.instantiate()
    root.add_child(arena)
    current_scene = arena
    var player = arena.player
    player.stop_preview()
    var wolf = arena.monster_owner
    wolf.global_position = Vector2(90, 512)
    player.body.global_position = Vector2(858, 512)
    if not check(wolf._sees_actor(player), "The detection boundary should include a player six tiles away"): return
    player.body.global_position.x += 1.0
    if not check(not wolf._sees_actor(player), "A player beyond six tiles should be outside detection"): return
    player.body.global_position = Vector2(90, 512)
    for species in range(10):
        arena._select_monster(species)
        var monster = arena.monster_owner
        monster.global_position = Vector2(595, 512)
        monster.facing = 1.0
        for frame in range(3):
            await physics_frame
        if not check(monster.has_last_seen and monster.last_seen.is_equal_approx(player.body.global_position), "Species %d missed a player in clear sight behind it" % species): return

    arena._select_monster(2)
    var treant = arena.monster_owner
    treant.global_position = Vector2(595, 512)
    for _frame in range(1800):
        if arena.navigation_map.prepare_profile(treant.navigator.profile):
            break
        await physics_frame
    if not check(arena.navigation_map.prepare_profile(treant.navigator.profile), "Treant navigation profile did not become ready"): return
    for frame in range(30):
        await physics_frame
    if not check(treant.global_position.x < 580.0, "Treant did not take a route toward a detected player"): return
    var seen: Vector2 = treant.last_seen
    arena._block(Vector2(320, 430), Vector2(24, 164))
    player.body.global_position = Vector2(130, 512)
    for frame in range(3):
        await physics_frame
    if not check(treant.last_seen == seen and treant.navigator.requested_goal == seen, "Treant updated its route to a player behind solid terrain"): return
    arena._select_monster(2)
    treant = arena.monster_owner
    treant.global_position = Vector2(595, 512)
    for frame in range(3):
        await physics_frame
    if not check(not treant.has_last_seen, "Treant acquired a new target through a solid wall"): return

    var archer = ARCHER.instantiate()
    arena.add_child(archer)
    archer.stop_preview()
    archer.add_to_group("wolf_target_actors")
    archer.body.global_position = Vector2(175, 512)
    var impact_source: Vector2 = archer.body.global_position
    var prior_hp: float = treant.health
    archer.archer_arrow_hit(treant, "basic", 1.0, 1.0)
    if not check(treant.health < prior_hp and treant.target == archer and treant.last_seen == impact_source, "Solo Archer hit was attributed to a different player"): return
    archer.body.global_position = Vector2(145, 512)
    treant.receive_ongoing_test_damage(1.0)
    for frame in range(3):
        await physics_frame
    if not check(treant.last_seen == impact_source and treant.navigator.requested_goal == impact_source, "Treant did not route to the hit-time attacker position"): return
    archer.untargetable_left = 20.0
    treant.lost_time = 9.99
    for frame in range(3):
        await physics_frame
    if not check(not treant.has_last_seen, "Tracking did not expire when the attacker stayed hidden"): return
    if not check_aggro(arena, player, archer): return
    print("FOREST_MONSTER_PERCEPTION_OK")
    arena.queue_free()
    await process_frame
    quit()

func check_aggro(arena: Node, player: Node, archer: Node) -> bool:
    arena._select_monster(0)
    var wolf = arena.monster_owner
    wolf.global_position = Vector2(595, 512)
    player.body.global_position = Vector2(645, 512)
    archer.body.global_position = Vector2(740, 512)
    archer.untargetable_left = 0.0
    if not check(wolf._update_perception(0.01) and wolf.target == player, "Nearest visible player should start with aggro"): return false
    player.body.global_position.x = 700.0
    archer.body.global_position.x = 690.0
    wolf._update_perception(1.1)
    if not check(wolf.target == player, "Crossing distances without a clear lead should not switch aggro"): return false
    player.body.global_position.x = 645.0
    archer.body.global_position.x = 740.0
    wolf.state = "attack"
    wolf.receive_damage_from(archer, 9.0)
    wolf.receive_damage_from(archer, 9.0)
    if not check(wolf.target == player, "Direct hits must not change an attack already in progress"): return false
    wolf._update_perception(1.0)
    if not check(wolf.target == player, "Target must stay committed for the full attack"): return false
    wolf.state = "idle"
    wolf._update_perception(0.21)
    if not check(wolf.target == archer, "Sustained direct damage should win aggro after the current attack"): return false
    archer.mode = "downed"
    wolf._update_perception(0.01)
    if not check(wolf.target == player, "Downing the chosen target should immediately permit valid reacquisition"): return false
    archer.mode = "alive"
    wolf.navigator.requested_goal = player.body.global_position
    wolf.navigator.route_status = "no_route"
    wolf._update_perception(1.1)
    if not check(wolf.target == archer and wolf.target_reason == "reachable alternative", "A reachable challenger should replace a stalled target"): return false
    archer.mode = "downed"
    wolf._update_perception(0.01)
    wolf.navigator.requested_goal = player.body.global_position
    wolf.navigator.route_status = "no_route"
    wolf._update_perception(10.01)
    wolf._update_perception(0.21)
    if not check(wolf.target == null and wolf.target_reason == "unreachable", "A persistently inaccessible target should allow roaming before retry"): return false
    var candidates: Array[Vector2] = [Vector2(400, 512), Vector2(790, 512)]
    var right := 0
    seed(4315)
    for i in range(256):
        if wolf._pick_roam_destination(candidates, Vector2(1500, 512)) == candidates[1]:
            right += 1
    if not check(is_equal_approx(wolf.ROAM_BIAS, 0.35) and right > 155 and right < 205, "Open roaming should use a 35% bias and keep some moves away"): return false

    wolf.global_position = Vector2(90, 400)
    player.body.global_position = Vector2(900, 400)
    if not check(wolf._roam_hint().is_finite() and not wolf._sees_actor(player), "Terrain should block sight but allow a coarse roam hint"): return false
    wolf.global_position.y = 240.0
    player.body.global_position.y = 240.0
    if not check(wolf._roam_hint().is_finite() and not wolf._sees_actor(player), "An unobstructed distant player should bias roaming without acquiring aggro"): return false
    player.body.global_position.x = wolf.global_position.x + 2048.0
    if not check(wolf._roam_hint().is_finite() and not wolf._sees_actor(player), "Clear sight beyond twelve tiles should bias roaming without acquiring aggro"): return false
    player.body.global_position.x = wolf.global_position.x + 2305.0
    if not check(wolf._roam_hint().is_finite() and not wolf._sees_actor(player), "A player beyond eighteen tiles should still bias roaming"): return false
    player.body.global_position.x = 900.0
    player.untargetable_left = 0.3
    if not check(not wolf._roam_hint().is_finite(), "Untargetable players should not provide a roam hint"): return false
    player.untargetable_left = 0.0

    wolf.target = archer
    wolf.target_chosen = true
    wolf.state = "attack"
    archer.free()
    wolf._physics_process(0.25)
    if not check(wolf.state == "attack", "A freed target should leave an attack committed to its own timing"): return false
    return true
