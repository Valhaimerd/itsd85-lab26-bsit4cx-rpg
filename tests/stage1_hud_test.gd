extends SceneTree

var failures := 0

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for index in range(8):
        var stage = load("res://scenes/stages/Stage1/Stage1QA.tscn").instantiate()
        root.add_child(stage)
        await process_frame
        assert(stage.activate_character(index))
        await process_frame
        var actor = stage.player
        assert(actor.has_node("SkillHUD"))
        await physics_frame
        await physics_frame
        match index:
            0:
                actor._begin_skill(0)
                check_skill_slot(actor, 0, true, "")
                actor.cancel_skill()
                check_skill_slot(actor, 0, false, "6s")
                actor.skill_cooldowns[0] = 0.1
                check_skill_slot(actor, 0, false, "1s")
            2:
                actor._activate_power_shot()
                check_skill_slot(actor, 1, true, "")
                actor._finish_power_shot()
                check_skill_slot(actor, 1, false, "10s")
            3:
                actor._begin_paladin(2)
                actor.locked_recipient = actor.body
                actor._deliver_cast()
                check_skill_slot(actor, 2, true, "")
                actor._cancel_active()
                await create_timer(0.4).timeout
                check_skill_slot(actor, 2, true, "")
                actor.self_oath_remaining = 0.0
                actor._advance_oath_cast(0.0)
                check_skill_slot(actor, 2, false, "12s")
            4:
                actor._start_barrier()
                check_skill_slot(actor, 3, true, "")
                actor.barrier_left = 0.001
                await physics_frame
                await physics_frame
                check_skill_slot(actor, 3, false, "20s")
            5:
                actor._begin_fire(1)
                check_skill_slot(actor, 1, true, "")
                actor.skill_time = actor.FIRE_PREP
                actor._release_fire(1)
                assert(actor.transition == "rogue_fire_fan")
                check_skill_slot(actor, 1, true, "")
                actor._step_skill(actor.BREATH_DURATION)
                Input.action_press("qa_skill_1")
                check_skill_slot(actor, 1, false, "6s")
                Input.action_release("qa_skill_1")
                assert(actor._place_wall(actor.body.global_position + Vector2(-400, 0)))
                var skill_hud = actor.get_node("SkillHUD")
                skill_hud._process(0.0)
                assert(skill_hud.window_track.visible and skill_hud.wall_count.text == "3" and skill_hud.slots[3].timer.text == "6s")
                actor._advance_wall_window(actor.wall_window)
                check_skill_slot(actor, 3, true, "")
                var wall = actor.walls[0]
                wall._physics_process(wall.remaining)
                actor._advance_wall_window(0.0)
                check_skill_slot(actor, 3, false, "12s")
            7:
                actor._begin_arcane(2)
                actor._step_skill(0.81)
                assert(actor.transition == "rogue_arcane_channel")
                check_skill_slot(actor, 2, true, "")
                actor.cancel_skill()
                check_skill_slot(actor, 2, false, "12s")
        stage.queue_free()
        await process_frame
    if failures == 0:
        print("STAGE1_HUD_OK")
    quit(1 if failures else 0)

func check_skill_slot(actor: Node, index: int, active: bool, cooldown: String) -> void:
    var skill_hud = actor.get_node("SkillHUD")
    skill_hud._process(0.0)
    var slot: Dictionary = skill_hud.slots[index]
    var caption := "%s slot %d" % [actor.get_script().resource_path, index]
    var correct: bool = slot.highlight.visible == active and slot.icon.modulate.r < 1.0 and slot.timer.text == cooldown
    if not correct:
        failures += 1
        push_error("Expected %s highlight=%s, dimmed icon and timer '%s'" % [caption, active, cooldown])
