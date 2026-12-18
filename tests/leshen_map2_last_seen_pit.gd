extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a = load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(a)
    a._switch_map()
    a.leshen.global_position = Vector2(1260, 384)
    a.leshen.facing = 1
    a.player.body.global_position = Vector2(1430, 640)
    for i in range(10): await physics_frame
    a._set_ai(true)
    a.boss_ai.encountered = true
    a.boss_ai.last_seen = Vector2(1380, 512)
    a.boss_ai.memory = 10.0
    a.boss_ai.claw_cd = 99.0; a.boss_ai.thorn_cd = 99.0; a.boss_ai.scream_timer = 99.0
    var reached := false
    for i in range(300):
        await physics_frame
        if a.leshen.global_position.y >= 620.0:
            reached = true
            break
    if not reached:
        push_error("Leshen could not search past the last-seen ledge to reach the pit: %s" % a.leshen.global_position); quit(1); return
    print("Leshen searched past the ledge and reached the player in the pit")
    a.free()
    quit(0)
