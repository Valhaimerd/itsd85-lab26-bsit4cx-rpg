extends SceneTree
class ReverseRoute:
    extends RefCounted
    var called := false
    func find_route(start: Vector2, _destination: Vector2) -> Array[Dictionary]:
        called = true
        return [{"position": start + Vector2(-128, 0), "kind": "walk"}]
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    arena._set_ai(true)
    arena.leshen.global_position = Vector2(300, 512)
    arena.player.body.global_position = Vector2(800, 512)
    for i in range(5): await physics_frame
    var ai = arena.boss_ai
    ai.set_physics_process(false)
    var reverse := ReverseRoute.new()
    ai.routes = reverse
    ai.route_timer = 0.0
    ai.route.clear()
    ai._pursue(Vector2(800, 512), 1.0 / 60.0, false, true)
    if arena.leshen.ai_axis <= 0.0 or reverse.called:
        push_error("Same-level pursuit followed a waypoint behind the target"); quit(1); return
    ai._pursue(Vector2(800, 384), 1.0 / 60.0, false, true)
    if not reverse.called:
        push_error("Different-level pursuit skipped its route"); quit(1); return
    reverse.called = false
    arena.leshen.global_position = Vector2(300, 0)
    ai.route_timer = 0.0
    ai.route.clear()
    ai._pursue(Vector2(800, 0), 1.0 / 60.0, false, true)
    if not reverse.called:
        push_error("Pursuit ignored the missing ground ahead"); quit(1); return
    print("Same-level pursuit approaches target and different-level pursuit uses routes")
    arena.free()
    quit(0)
