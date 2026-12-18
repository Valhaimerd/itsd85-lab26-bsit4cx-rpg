extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var aligned_cases := 0
    for layout in [[0, 650.0, 661.0], [0, 1000.0, 1003.0], [1, 1418.0, 1429.0], [1, 1900.0, 1899.0]]:
        var a=load("res://scenes/qa/monsters/boss/set1/set1boss.tscn").instantiate()
        root.add_child(a)
        if layout[0]==1: a._switch_map()
        a.leshen.global_position=Vector2(layout[1],512)
        a.leshen.facing=1
        a.player.body.global_position=Vector2(layout[2],640)
        a.player.test_health=1000
        for i in range(30): await physics_frame
        a._set_ai(true)
        var ai=a.boss_ai
        ai.encountered=true; ai.memory=10; ai.last_seen=a.player.body.global_position
        ai.thorn_cd=0.05; ai.claw_cd=99; ai.scream_timer=99
        var started_align:=false
        var dropped:=false
        for i in range(100):
            await physics_frame
            if a.leshen.ai_axis!=0 and a.leshen.global_position.y<520: started_align=true
            if a.leshen.global_position.y>=620: dropped=true;break
        if started_align: aligned_cases += 1
        if not dropped:
            push_error("Map %d edge alignment did not complete a timely drop: aligned=%s dropped=%s pos=%s action=%s" % [layout[0],started_align,dropped,a.leshen.global_position,a.leshen.action]); quit(1); return
        a.free()
        await physics_frame
    if aligned_cases == 0:
        push_error("No edge case exercised drop alignment"); quit(1); return
    print("Edge alignment continues to a drop on both maps")
    quit(0)
