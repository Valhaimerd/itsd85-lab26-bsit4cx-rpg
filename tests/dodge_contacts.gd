extends SceneTree

const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MONSTERS := preload("res://scripts/game_terrain_monsters.gd")
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")
const CONTACT := Vector2(1152, 1279)
# Seconds to the first damaging frame for each regular attack.
const ATTACKS := {
    "wolf": [0, 0.21], "boar": [1, 0.0], "treant": [2, 0.34],
    "mushroom": [5, 0.51], "golem": [6, 0.61], "troll": [7, 0.51],
    "moss": [8, 0.51], "goblin": [9, 0.31], "claw": [10, 0.0], "roots": [10, 0.0],
}

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for attack in ATTACKS:
        var stage := STAGE.instantiate()
        root.add_child(stage)
        current_scene = stage
        stage.activate_character(6)
        var player: Node = stage.player
        player.set_physics_process(false)
        var ally: Node = stage.create_party_actor(1, false)
        ally.set_physics_process(false)
        var manager := MONSTERS.new()
        manager.stage_world = stage
        stage.add_child(manager)
        manager.spawn(ATTACKS[attack][0], player, false, CONTACT, false, SCENARIOS.get_rules(0))
        manager._finish_appearance()
        var enemy: Node2D = manager.monster_owner
        enemy.set_physics_process(false)
        await physics_frame
        enemy.global_position = CONTACT
        enemy.facing = 1
        enemy.target = player
        check_attack(attack, enemy, player, ally)
        stage.queue_free()
        await process_frame
    # Allow audio playback references from the last freed stage to drain.
    await create_timer(0.2).timeout
    if failures == 0:
        print("DODGE_CONTACTS_OK")
    quit(1 if failures else 0)

func check_attack(attack: String, enemy: Node2D, player: Node, ally: Node) -> void:
    var position := CONTACT + Vector2(45, 0)
    if attack == "wolf":
        position.x = enemy._bite_hitbox().get_center().x + 10
    elif attack in ["moss", "claw"]:
        position.x += 20
    player.body.global_position = position
    ally.body.global_position = position
    var hp: float = player.test_health
    var ally_hp: float = ally.test_health
    player._begin_dash()
    check(player.is_dodging(), attack + " starts during Dash protection")
    start_attack(attack, enemy)
    check(player.test_health == hp and not affected(attack, player), attack + " dodged contact")
    if attack not in ["wolf", "claw", "roots"]:
        check(ally.test_health < ally_hp, attack + " still hits the other player")
    ally_hp = ally.test_health

    # Keep the attack active through the unprotected tail of Dash, then exit and reenter.
    player.dash_left = 0.05
    check(not player.is_dodging(), attack + " protection expired")
    for point in [position, position + Vector2(600, 0), position]:
        player.body.global_position = point
        sample_attack(attack, enemy)
    check(player.test_health == hp and not affected(attack, player), attack + " spent contact")
    check(ally.test_health == ally_hp, attack + " no repeat on the other player")
    if attack == "wolf":
        check(not player.body.has_node("WolfBiteImpact"), "Dodged bite creates no impact")

    enemy.global_position = CONTACT
    start_attack(attack, enemy)
    check(player.test_health < hp, attack + " fresh attack deals damage")
    if attack != "goblin":
        check(affected(attack, player), attack + " fresh attack applies its effect")
    if attack == "wolf":
        check(player.body.has_node("WolfBiteImpact"), "Landed bite creates an impact")

func start_attack(attack: String, enemy: Node2D) -> void:
    match attack:
        "boar":
            enemy.charge_hits.clear()
        "claw":
            enemy._start("claw")
            enemy.sprite.frame = 4
        "roots":
            enemy.root_hit_players.clear()
            enemy.root_eruptions.clear()
            var eruption: AnimatedSprite2D = enemy._effect("RENDERED_LESHEN_ROOT_ERUPTION_V1.png",
                enemy.ROOT_HITBOXES.size(), enemy.target.body.global_position + Vector2(0, -36), false, 13.0)
            eruption.scale *= 0.72
            eruption.frame = 3
            enemy.root_eruptions.append(eruption)
        _:
            enemy.elapsed = 0.0
            enemy.hit = false
            enemy._begin_attack()
    sample_attack(attack, enemy, ATTACKS[attack][1])

func sample_attack(attack: String, enemy: Node2D, delta := 0.01) -> void:
    match attack:
        "boar": enemy._charge_hits(CONTACT, CONTACT)
        "claw": enemy._on_frame()
        "roots": enemy._hit_root_contacts()
        _: enemy._advance_attack(delta)

func affected(attack: String, actor: Node) -> bool:
    match attack:
        "wolf", "boar", "treant": return actor.body.velocity.x != 0.0
        "mushroom": return not actor.get_node("MonsterQAPoison").stacks.is_empty()
        "golem": return actor.get_node("MonsterQAStun").remaining > 0.0
        "troll", "claw": return actor.get_node("TrollKnockback").remaining > 0.0
        "moss", "roots": return actor.get_node("MossRoot").remaining > 0.0
    return false

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
