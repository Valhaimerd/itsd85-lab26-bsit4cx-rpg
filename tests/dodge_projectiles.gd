extends SceneTree

const STAGE = preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const WEB = preload("res://scripts/monster_spider_web.gd")
const THORN = preload("res://scripts/monsters/bosses/leshen/leshen_arena_projectile.gd")
const ORIGIN := Vector2(0, -1200)

var stage: Node
var front: Node
var rear: Node
var boss: Node
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        push_error(message)
        failures += 1

func run() -> void:
    stage = STAGE.instantiate()
    stage.lan_managed = true
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(stage)
    # Deliberately register the farther target first.
    rear = stage.create_party_actor(5, false)
    front = stage.create_party_actor(6, false)
    rear.body.global_position = ORIGIN + Vector2(290, 45)
    front.body.global_position = ORIGIN + Vector2(100, 45)
    boss = preload("res://scripts/monsters/bosses/leshen/leshen_controlled.gd").new()
    stage.add_child(boss)
    var party := preload("res://scripts/multiplayer/lan_match.gd").new()
    party.actors = {1: rear, 2: front}
    boss.lan_match = party
    await physics_frame

    for kind in ["spark", "web", "thorn"]:
        check_passage(kind, true)
        check_passage(kind, false)
    rear.body.global_position.y -= 300.0
    for kind in ["web", "thorn"]:
        var shot := launch(kind)
        shot._physics_process(0.3)
        var lifetime := 8.0 if kind == "web" else 3.0
        shot._physics_process(lifetime - 0.31)
        check(not shot.is_queued_for_deletion(), "%s should keep flying after a dodge" % kind)
        shot._physics_process(0.02)
        check(shot.is_queued_for_deletion(), "%s should still expire after a dodge" % kind)
    rear.body.global_position.y += 300.0

    var wall := StaticBody2D.new()
    wall.position = ORIGIN + Vector2(200, 0)
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(10, 90)
    collider.shape = shape
    wall.add_child(collider)
    root.add_child(wall)
    await physics_frame
    for kind in ["web", "thorn"]:
        var shot := launch(kind)
        advance(shot, 360.0)
        check(shot.is_queued_for_deletion() and rear.test_health == rear.max_health and front.test_health == front.max_health,
            "%s should stop at the wall after passing a dodging player" % kind)
    for kind in ["web", "thorn"]:
        var shot := launch(kind)
        front.transition = ""
        front.dash_left = 0.0
        var health: float = front.test_health
        advance(shot, 360.0)
        check(shot.is_queued_for_deletion() and front.test_health == health - shot.damage and rear.test_health == rear.max_health,
            "%s should hit the exposed player before the wall" % kind)
    wall.free()
    # Both centers are beyond this frame's end. The nearer hurtbox is touched first.
    front.body.global_position = ORIGIN + Vector2(56, 45)
    rear.body.global_position = ORIGIN + Vector2(64, 45)
    var thorn := launch("thorn")
    front.transition = ""
    var before: float = front.test_health
    advance(thorn, 10.0)
    check(front.test_health == before - thorn.damage and rear.test_health == rear.max_health,
        "Thorn must hit the first hurtbox crossed, independent of party order")
    stage.free()
    party.free()
    if failures == 0:
        print("DODGE_PROJECTILES_OK")
    quit(0 if failures == 0 else 1)

func launch(kind: String) -> Node2D:
    front.transition = "dash"
    front.dash_left = front.DASH_MOVE_SECONDS
    rear.test_health = rear.max_health
    rear.get_node("MossRoot").clear_root()
    rear.get_node("MonsterQASlow").effects.clear()
    if kind == "thorn":
        var thorn := THORN.new()
        thorn.target = front
        thorn.source = boss
        thorn.position = ORIGIN
        stage.add_child(thorn)
        return thorn
    var web := WEB.new()
    if kind == "spark":
        web.applies_web_slow = false
        web.damage = 8.0
        web.flight_asset = "wisp_spark_flight"
        web.impact_asset = "wisp_spark_impact"
    stage.add_child(web)
    var caster := preload("res://scripts/monster_spider_ai.gd").new()
    web.launch(ORIGIN, Vector2.RIGHT, caster)
    caster.free()
    return web

func advance(shot: Node2D, distance: float) -> void:
    shot._physics_process(distance / (600.0 if shot is THORN else shot.speed))

func check_passage(kind: String, split: bool) -> void:
    var shot := launch(kind)
    var children: int = front.body.get_child_count()
    if split:
        advance(shot, 100.0)
        check(not shot.is_queued_for_deletion(), "%s should pass through an immune player" % kind)
        front.transition = ""
        front.dash_left = 0.0
        advance(shot, 10.0)
        check(not shot.is_queued_for_deletion(), "%s must remember the dodge after expiry" % kind)
    advance(shot, 250.0 if split else 360.0)
    check(front.test_health == front.max_health and front.body.get_child_count() == children,
        "%s should cause no damage or impact effect on dodge" % kind)
    check(front.get_node("MossRoot").remaining == 0.0 and front.get_node("MonsterQASlow").effects.is_empty(),
        "%s should cause no root or slow on dodge" % kind)
    check(shot.is_queued_for_deletion() and rear.test_health == rear.max_health - shot.damage,
        "%s should hit the next player in the swept segment" % kind)
    check(rear.get_node("MonsterQASlow").effects.has("spider_web") == (kind == "web"),
        "%s should preserve its normal slow behavior" % kind)
    check(rear.get_node("MossRoot").remaining == (1.0 if kind == "thorn" else 0.0),
        "%s should preserve its normal root behavior" % kind)
