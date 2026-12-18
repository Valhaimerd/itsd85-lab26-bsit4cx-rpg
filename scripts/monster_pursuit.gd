extends RefCounted

const TARGETING := preload("res://scripts/monster_targeting.gd")
const ACTIVATION_SECONDS := 30.0
const REFRESH_SECONDS := 10.0

var seconds_left := ACTIVATION_SECONDS
var active := false
var refresh_left := 0.0
var samples: Dictionary = {}
# Controllers hold this array by reference throughout the encounter.
var points: Array[Vector2] = []

func advance(delta: float, party: Array) -> bool:
    if not active:
        var time_after_tick := seconds_left - delta
        seconds_left = maxf(0.0, time_after_tick)
        if seconds_left > 0.0:
            return false
        active = true
        refresh_left = REFRESH_SECONDS - fposmod(-time_after_tick, REFRESH_SECONDS)
        sample(party)
        return true

    refresh_left -= delta
    if refresh_left <= 0.0:
        refresh_left = REFRESH_SECONDS - fposmod(-refresh_left, REFRESH_SECONDS)
        sample(party)
    else:
        for id: int in samples.keys():
            if not TARGETING.can_detect_actor(instance_from_id(id)):
                samples.erase(id)
        if points.size() != samples.size():
            points.assign(samples.values())
    return false

func sample(party: Array) -> void:
    var eligible := party.filter(TARGETING.can_detect_actor)
    eligible.sort_custom(func(a: Node, b: Node) -> bool: return TARGETING.target_order(a) < TARGETING.target_order(b))
    samples.clear()
    for actor: Node in eligible:
        samples[actor.get_instance_id()] = actor.body.global_position
    points.assign(samples.values())

func forget(actor: Node) -> void:
    if is_instance_valid(actor) and samples.erase(actor.get_instance_id()):
        points.assign(samples.values())

func reset() -> void:
    seconds_left = ACTIVATION_SECONDS
    active = false
    refresh_left = 0.0
    samples.clear()
    points.clear()
