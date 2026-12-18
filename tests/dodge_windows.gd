extends SceneTree

const ARENA := preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const CATALOG := preload("res://scripts/character_catalog.gd")
const POISON := preload("res://scripts/monster_qa_player_poison.gd")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(passed: bool, message: String) -> void:
    if not passed:
        failures += 1
        push_error(message)

func run() -> void:
    var arena := ARENA.instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    for index in CATALOG.IDS.size():
        arena.switch_class(index)
        var actor = arena.active
        for frame in range(60):
            await physics_frame
            if actor.body.is_on_floor():
                break
        var label: String = CATALOG.NAMES[index]
        Input.action_press("qa_dash")
        await physics_frame
        await physics_frame
        Input.action_release("qa_dash")
        check(actor.transition == "dash", label + " must start a shared dash")
        var hp: float = actor.test_health
        actor.receive_stage_damage(10.0, true)
        check(actor.test_health == hp and actor.is_targetable(), label + " must dodge without losing aggro")
        actor.dash_left = 0.081
        actor.take_test_damage(10.0)
        check(actor.test_health == hp, label + " must dodge at 0.169 s")
        actor.dash_left = 0.079
        actor.receive_stage_damage(10.0, false)
        check(actor.test_health < hp, label + " must be vulnerable at 0.171 s")
        if index == 1:
            for frame in range(12):
                await physics_frame
                if actor.transition != "dash":
                    break
            actor.skill_cooldowns[0] = 0.0
            check_swipe(actor)
    arena.free()
    # Allow the audio thread to release the last dash cue.
    await create_timer(0.5).timeout
    if failures == 0:
        print("DODGE_WINDOWS_OK")
    quit(0 if failures == 0 else 1)

func check_swipe(actor) -> void:
    var poison := POISON.new()
    actor.add_child(poison)
    poison.apply_poison()
    var hp: float = actor.test_health
    var started: bool = actor._commit_skill(0, Vector2.RIGHT, actor.body.global_position)
    check(started, "Swipe must start")
    if not started:
        return
    actor._set_animation_rate(1.25)
    actor._step_skill(0.16)
    actor.receive_stage_damage(10.0)
    check(actor.test_health == hp, "Faster attacks must not shorten Swipe's dodge window")
    poison._physics_process(1.0)
    check(actor.test_health == hp - 1.0, "An existing poison stack still ticks during Swipe")
    actor._step_skill(0.02)
    actor.receive_stage_damage(10.0)
    check(actor.test_health == hp - 10.0, "Swipe's final movement must take a new hit after armor")
    actor.cancel_skill()
    actor.skill_cooldowns[0] = 0.0
    check(actor._commit_skill(0, Vector2.RIGHT, actor.body.global_position), "Swipe must restart")
    actor.cancel_skill()
    actor.receive_stage_damage(10.0)
    check(actor.test_health == hp - 19.0, "Canceling Swipe must immediately end its dodge")
    actor.mutilate_immunity_left = 0.2
    check(not actor.is_dodging() and actor.receive_stage_damage(10.0) and actor.test_health == hp - 19.0,
        "Mutilate prevents damage but still registers contact")
    actor.mutilate_immunity_left = 0.0
    actor.untargetable_left = 0.3
    check(not actor.is_targetable() and not actor.is_dodging(), "Shadowstep only changes targeting")
    actor.untargetable_left = 0.0
    actor.mode = "downed"
    check(not actor.receive_stage_damage(10.0) and actor.test_health == hp - 19.0,
        "A downed actor with remaining practice HP must reject hostile contact")
