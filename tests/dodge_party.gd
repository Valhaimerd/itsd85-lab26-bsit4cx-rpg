extends SceneTree

const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const DAMAGE := preload("res://scripts/stage_damage.gd")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error(reason)

func run() -> void:
    var stage := STAGE.instantiate()
    stage.lan_managed = true
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(stage)
    var game := MATCH.new()
    game.name = "LanMatch"
    game.stage = stage
    game.session = root.get_node("LanSession")
    game.config = {"attempt_id": 1, "players": [
        {"peer_id": 1, "seat": 0, "locked": 4, "name": "Priest"},
        {"peer_id": 12, "seat": 1, "locked": 1, "name": "Rogue"},
        {"peer_id": 42, "seat": 2, "locked": 3, "name": "Paladin"},
    ]}
    stage.add_child(game)
    if not await game.prepare() or not game.host:
        push_error("The host must prepare the party.")
        quit(1)
        return
    stage.process_mode = Node.PROCESS_MODE_INHERIT
    game.begin_play()
    var priest: Node = game.player
    var rogue: Node = game.actors[12]
    var paladin: Node = game.actors[42]
    rogue.body.global_position = Vector2(1100, 1280)
    paladin.body.global_position = Vector2(1300, 1280)
    rogue.test_health = 40.0
    for frame in range(30):
        await physics_frame
        if rogue.body.is_on_floor():
            break
    var dash := 1 << MATCH.ACTIONS.find("qa_dash")
    var aim := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
    game._receive_controls(12, 1, dash, Vector2.ZERO, aim, dash, 0, -2)
    for frame in range(4):
        await physics_frame
        if rogue.transition == "dash":
            break
    check(rogue.transition == "dash" and rogue.is_dodging() and not rogue.lan_replica,
        "The host must execute the guest's dash input.")
    game._receive_controls(12, 2, 0, Vector2.ZERO, aim, 0, dash, -2)

    # Resolve the incoming bolt during this exact dodge frame.
    priest.set_skill_aim(1, Vector2.RIGHT * 100.0, rogue.body.global_position)
    var bolt: Node = priest._launch_bolt()
    bolt._physics_process(0.3)
    var shield := game.party_shield(12)
    check(shield > 0.0 and is_zero_approx(game.party_shield(42)), "Penance must hit the dodging ally and miss the distant ally.")
    check(not DAMAGE.try_hit(rogue, 10.0, true), "The host must reject hostile contact during the guest's dodge.")
    check(is_equal_approx(game.party_shield(12), shield) and rogue.test_health == 40.0, "A dodge must spend neither shield nor HP.")
    check(DAMAGE.try_hit(paladin, 10.0, true) and paladin.test_health < paladin.max_health,
        "A teammate remains vulnerable in the same frame.")

    paladin._start_banner()
    check(rogue.in_battle_banner(), "A dodge must preserve Battle Banner's benefit.")
    check(priest.heal_recipient(rogue.body, 5.0) == 5.0 and rogue.test_health == 45.0,
        "The host must apply friendly healing to the dodging guest.")
    var status: Dictionary = game._owner_skill_state(12, rogue)[5]
    check(status.has("battle_banner") and status.has("penance_absorption"), "The guest's outgoing status view must keep both buffs.")
    var manager: Node = game.encounter._manager(game.encounter.routes)
    var orb: Node2D = manager._create_health_orb(stage, rogue.body.global_position)
    stage.add_child(orb)
    orb.global_position = rogue.body.global_position + Vector2(0, -45)
    orb._physics_process(orb.PICKUP_DELAY)
    check(orb.collected and is_equal_approx(rogue.test_health, 45.0 + 0.1 * rogue.max_health),
        "The orb must heal the nearest injured guest during dodge.")

    for frame in range(30):
        await physics_frame
        if not rogue.is_dodging():
            break
    var hp: float = rogue.test_health
    check(rogue.transition == "dash", "The dodge window must finish before dash movement ends.")
    check(DAMAGE.try_hit(rogue, 3.0, false), "A fully shielded hit still counts as contact after dodge.")
    check(is_equal_approx(game.party_shield(12), shield - 2.0) and rogue.test_health == hp,
        "Armor reduces the fresh hit before Penance absorbs the rest.")
    stage.queue_free()
    await process_frame
    await process_frame
    if failures == 0:
        print("DODGE_PARTY_OK")
    quit(0 if failures == 0 else 1)
