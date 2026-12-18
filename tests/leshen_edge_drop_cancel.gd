extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var a=load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
    root.add_child(a)
    a.leshen.global_position=Vector2(1000,512)
    a.player.body.global_position=Vector2(1003,640)
    for i in range(30): await physics_frame
    a._set_ai(true)
    var ai=a.boss_ai
    ai.set_physics_process(false)
    ai.encountered=true; ai.memory=10; ai.last_seen=a.player.body.global_position
    ai.thorn_cd=99;ai.claw_cd=99;ai.scream_timer=99
    if not ai._try_platform_drop(1.0/60.0) or not is_instance_valid(ai.drop_align_platform):
        push_error("Could not start edge alignment"); quit(1); return
    a.player.body.global_position=Vector2(900,512)
    ai._physics_process(1.0/60.0)
    if is_instance_valid(ai.drop_align_platform) or is_instance_valid(ai.drop_platform):
        push_error("Drop alignment persisted after the player moved to the same level"); quit(1); return
    print("Edge alignment cancels when the target leaves the lower level")
    a.free();quit(0)
