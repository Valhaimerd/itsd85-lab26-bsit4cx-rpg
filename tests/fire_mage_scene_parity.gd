extends SceneTree

const CATALOG := preload("res://scripts/character_catalog.gd")
const WORLD := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const LAN_MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const FIRE_FIXTURE := preload("res://tests/fixtures/class_qa/FireMageSkillQA.tscn")
const PRACTICE_SCENES := [
    "res://scenes/qa/characters/ClassSkillQA.tscn",
    "res://scenes/qa/characters/ClassTerrainQA.tscn",
    "res://scenes/qa/combat/GameTerrainQA.tscn",
]
const MONSTER_SCENES := [
    "res://scenes/qa/monsters/mobs/set1/set1mobs.tscn",
    "res://scenes/qa/monsters/boss/set1/set1boss.tscn",
]

var fire_mage_index := CATALOG.IDS.find(&"fire_mage")
var failures := 0

class Target extends Node2D:
    var damage_taken := 0.0
    var alive := true

    func receive_test_hit(amount: float) -> bool:
        damage_taken += amount
        return true

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var fixture := FIRE_FIXTURE.instantiate()
    root.add_child(fixture)
    verify_damage(fixture, "Stand-alone Fire Mage")
    fixture.queue_free()
    await process_frame

    for path in PRACTICE_SCENES:
        var arena: Node = load(path).instantiate()
        arena.initial_class = fire_mage_index
        root.add_child(arena)
        verify_damage(arena.active, path.get_file())
        arena.queue_free()
        await process_frame

    for path in MONSTER_SCENES:
        var arena: Node = load(path).instantiate()
        root.add_child(arena)
        verify_damage(arena.player, path.get_file() + " map 1")
        arena._switch_map()
        if check(arena.active_map == 1, path.get_file() + " loads the second map"):
            verify_damage(arena.player, path.get_file() + " map 2")
        arena.queue_free()
        await process_frame

    var stage := WORLD.instantiate()
    root.add_child(stage)
    if check(stage.activate_character(fire_mage_index), "Ancient Forest mounts the solo Fire Mage"):
        verify_damage(stage.player, "Ancient Forest solo")
    stage.queue_free()
    await process_frame

    stage = WORLD.instantiate()
    stage.lan_managed = true
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(stage)
    var match_host := LAN_MATCH.new()
    match_host.name = "LanMatch"
    match_host.stage = stage
    match_host.session = root.get_node("LanSession")
    match_host.config = {"attempt_id": 1, "players": [
        {"peer_id": 1, "seat": 0, "locked": 0, "name": "Host"},
        {"peer_id": 12, "seat": 1, "locked": fire_mage_index, "name": "Guest Fire Mage"},
    ]}
    stage.add_child(match_host)
    if check(await match_host.prepare() and match_host.host, "Ancient Forest mounts the host's authoritative Fire Mage"):
        verify_damage(match_host.actors[12], "Ancient Forest LAN")
    stage.queue_free()
    await process_frame

    if failures == 0:
        print("FIRE_MAGE_SCENE_PARITY_OK")
    quit(1 if failures else 0)

func verify_damage(actor: Node, label_text: String) -> void:
    if not check(is_instance_valid(actor) and actor.selected == fire_mage_index and actor.scorching_flames_equipped,
        label_text + " equips Scorching Flames on the Fire Mage"):
        return
    var target := Target.new()
    target.add_to_group("rogue_test_enemies")
    actor.add_child(target)
    target.global_position = actor.body.global_position + Vector2(45, 0)
    actor.facing = 1
    var impact := target.global_position + Vector2(0, -40)
    actor._fireball_impact(impact)
    check(is_equal_approx(target.damage_taken, 14.0), label_text + " uses base damage to ignite a target")
    var burn: Dictionary = actor.fire_status.get(target.get_instance_id(), {})
    check(burn.get("burn_left", 0.0) == 8.0, label_text + " applies the extended burn")
    actor._fireball_impact(impact)
    check(is_equal_approx(target.damage_taken, 30.1), label_text + " boosts the next Fireball by 15%")
    actor._release_daggers(Vector2.RIGHT)
    check(is_equal_approx(target.damage_taken, 36.1), label_text + " uses base staff damage on the same target")
    actor._advance_fire_status(1.0)
    check(is_equal_approx(target.damage_taken, 37.1), label_text + " ticks Burning for one damage")
    target.free()

func check(value: bool, message: String) -> bool:
    if not value:
        failures += 1
        push_error(message)
    return value
