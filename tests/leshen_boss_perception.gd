extends SceneTree
const PERCEPTION = preload("res://scripts/monsters/bosses/leshen/leshen_boss_perception.gd")
const AI = preload("res://scripts/monsters/bosses/leshen/leshen_boss_ai.gd")
const NAVIGATOR = preload("res://scripts/monster_navigator.gd")

class BossBody extends CharacterBody2D:
    var target: Node

func _initialize() -> void:
    var origin := Vector2.ZERO
    assert(PERCEPTION.overlaps(origin, 1, Rect2(896, -10, 20, 20)))
    assert(not PERCEPTION.overlaps(origin, 1, Rect2(897, -10, 20, 20)))
    # The current boss design gives two tiles of all-around awareness.
    assert(PERCEPTION.overlaps(origin, 1, Rect2(-276, -10, 20, 20)))
    assert(not PERCEPTION.overlaps(origin, 1, Rect2(-277, -10, 20, 20)))
    assert(PERCEPTION.overlaps(origin, -1, Rect2(-896, -10, 20, 20)))
    assert(not PERCEPTION.overlaps(origin, -1, Rect2(410, -10, 10, 20)))
    check_idle_pursuit_route()
    print("Leshen boss perception geometry passed")
    quit()

func check_idle_pursuit_route() -> void:
    var boss := BossBody.new()
    var ai := AI.new()
    var navigator := NAVIGATOR.new()
    ai.boss = boss
    ai.navigator = navigator
    var sample := Vector2(960, 1280)
    navigator.requested_goal = sample
    ai._assign_target(null)
    assert(navigator.requested_goal == sample, "An already empty combat target must leave the pursuit route intact")
    ai.free()
    navigator.free()
    boss.free()
