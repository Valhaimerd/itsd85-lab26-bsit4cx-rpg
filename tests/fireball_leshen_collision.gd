extends SceneTree
const FIRE = preload("res://scripts/fire_test_effect.gd")
const BASE_STATS = preload("res://scripts/character_base_stats.gd")
func _initialize() -> void: run.call_deferred()
func fire(a, origin: Vector2, dir: Vector2) -> Node:
    var shot = FIRE.new()
    a.player.add_child(shot)
    shot.launch(a.player, "fireball", origin, dir)
    shot.set_physics_process(false)
    return shot
func advance(shot, count: int) -> void:
    for i in range(count):
        if not is_instance_valid(shot) or shot.is_queued_for_deletion(): return
        shot._physics_process(1.0 / 60.0)
func run() -> void:
    var a = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(a)
    a.leshen.global_position = Vector2(700,512)
    a.leshen.facing = 1
    a.leshen._update_damage_area()
    for i in range(5): await physics_frame
    var guide = preload("res://scripts/ui/projectile_trajectory_guide.gd").new()
    a.add_child(guide)
    guide.update_trajectory(a.get_world_2d().direct_space_state, Vector2(600,268), Vector2(650,0), 0.0, 3.0, 1.0/60.0, [], 1 | 4, 1, FIRE.FIREBALL_COLLISION.trace)
    if not guide.impact_found:
        push_error("Fireball guide did not predict the grazing impact"); quit(1); return
    var shot = fire(a, Vector2(700,400), Vector2.RIGHT)
    advance(shot, 7)
    if a.leshen.health >= a.leshen.MAX_HEALTH or not shot.is_queued_for_deletion():
        push_error("Fireball starting inside Leshen passed through"); quit(1); return
    if not is_equal_approx(a.leshen.health, a.leshen.MAX_HEALTH - BASE_STATS.FIREBALL_DAMAGE):
        push_error("Fireball should apply one direct hit"); quit(1); return
    a.leshen.health = a.leshen.MAX_HEALTH
    shot = fire(a, Vector2(600,268), Vector2.RIGHT)
    advance(shot, 20)
    if a.leshen.health >= a.leshen.MAX_HEALTH:
        push_error("Fireball head grazing Leshen's hitbox did not hit"); quit(1); return
    a.leshen.health = a.leshen.MAX_HEALTH
    shot = fire(a, Vector2(600,240), Vector2.RIGHT)
    advance(shot, 20)
    if a.leshen.health < a.leshen.MAX_HEALTH:
        push_error("Fireball hit outside its flight head"); quit(1); return
    a.leshen.facing = -1
    a.leshen._update_damage_area()
    for i in range(3): await physics_frame
    shot = fire(a, Vector2(800,268), Vector2.LEFT)
    advance(shot, 20)
    if a.leshen.health >= a.leshen.MAX_HEALTH:
        push_error("Leftward fireball head did not hit"); quit(1); return
    a.leshen.health = a.leshen.MAX_HEALTH
    a.leshen.facing = 1
    a.leshen._update_damage_area()
    a._block(Vector2(620,400), Vector2(16,100))
    for i in range(3): await physics_frame
    shot = fire(a, Vector2(500,400), Vector2.RIGHT)
    advance(shot, 20)
    if not shot.is_queued_for_deletion() or a.leshen.health < a.leshen.MAX_HEALTH:
        push_error("Fireball ignored the nearer solid terrain"); quit(1); return
    print("Fireball overlap, grazing and terrain priority passed")
    a.free()
    quit(0)
