extends SceneTree

var qa
var heard: Array[String] = []
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func hold(action: String, seconds: float) -> void:
    Input.action_press(action)
    await create_timer(seconds).timeout
    Input.action_release(action)
    await create_timer(0.06).timeout

func playing(cue: String) -> bool:
    for voice in qa.class_audio.get_children():
        if voice.get_meta("cue", "") == cue and voice.playing:
            return true
    return false

func key(code: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.pressed = true
    qa._input(event)

func check_staff_attack() -> void:
    var enemy = qa.get_node("TestEnemy")
    var enemy_start: Vector2 = enemy.global_position
    var start := Vector2(410, 560)
    qa.body.global_position = start
    enemy.global_position = start + Vector2(70, 0)
    qa.set_attack_aim(Vector2.RIGHT)
    await hold("qa_attack", 0.05)
    await create_timer(0.65).timeout
    check(enemy.hits == 1 and is_equal_approx(enemy.MAX_HEALTH - enemy.health, 8.0), "Tapping attack deals one 8-damage jab")
    check(heard.count("staff_swing") == 1 and heard.count("staff_hit") == 1, "Tapping attack plays swing and contact once")

    qa.set_attack_aim(Vector2.LEFT)
    Input.action_press("qa_attack")
    Input.action_release("qa_attack")
    await create_timer(0.75).timeout
    check(enemy.hits == 1 and heard.count("staff_swing") == 2 and heard.count("staff_hit") == 1, "A same-frame tap still plays the swing on a miss")

    qa.set_attack_aim(Vector2.RIGHT)
    for movement in ["qa_right", "qa_left"]:
        qa.body.global_position = Vector2(490, 560)
        enemy.global_position = qa.body.global_position + Vector2(117 if movement == "qa_right" else 1, 0)
        var hits: int = enemy.hits
        var swings := heard.count("staff_swing")
        var impacts := heard.count("staff_hit")
        Input.action_press(movement)
        await hold("qa_attack", 1.15)
        Input.action_release(movement)
        await create_timer(0.7).timeout
        check(enemy.hits == hits + 2, "Both moving jabs deal damage for " + movement)
        check(heard.count("staff_swing") == swings + 2 and heard.count("staff_hit") == impacts + 2, "Both moving jabs play swing and contact for " + movement)

    qa.body.global_position = start
    enemy.global_position = start + Vector2(70, 0)
    var swings := heard.count("staff_swing")
    var hits: int = enemy.hits
    await hold("qa_attack", 0.05)
    await hold("qa_dash", 0.05)
    await create_timer(0.65).timeout
    check(heard.count("dash") == 2 and heard.count("staff_swing") == swings and enemy.hits == hits, "Dashing before contact cancels the jab")

    qa.set_attack_aim(Vector2.ZERO)
    qa.body.global_position = start
    enemy.global_position = enemy_start

func run() -> void:
    qa = load("res://tests/fixtures/class_qa/FireMageSkillQA.tscn").instantiate()
    root.add_child(qa)
    current_scene = qa
    var audio = qa.get_node("ClassAudio")
    audio.cue_played.connect(func(cue: String): heard.append(cue))
    await create_timer(0.35).timeout
    check(not heard.has("land"), "Spawning on the QA floor must be silent")
    check(audio.cues.size() == 14, "Expected 14 Fire Mage cues")
    for cue in audio.cues:
        var stream := load(audio.cues[cue].path) as AudioStreamWAV
        check(stream != null and stream.get_length() > 0 and not stream.data.is_empty(), "WAV import failed for " + str(cue))
    await hold("qa_right", 0.65)
    check(heard.has("footstep"), "Walking must sound on grounded step frames")
    await hold("qa_jump", 0.08)
    for tick in range(120):
        if heard.has("land"):
            break
        await physics_frame
    check(heard.count("jump") == 1 and heard.count("land") == 1, "Jump and landing should each sound once")
    await hold("qa_dash", 0.08)
    await create_timer(0.5).timeout
    check(heard.count("dash") == 1, "Dash start")
    await check_staff_attack()
    await hold("qa_skill_weapon", 0.15)
    check(heard.count("formation") == 1 and not playing("formation") and heard.count("release") == 0, "Early release cancels formation")
    await hold("qa_skill_weapon", 0.95)
    check(heard.count("release") == 1 and heard.count("fireball") == 0, "Release precedes projectile contact")
    await create_timer(1.0).timeout
    check(heard.count("fireball") == 1, "One Fireball explosion on contact")
    await hold("qa_skill_1", 0.95)
    check(playing("fire_breath"), "Fire Breath starts with the released fan")
    qa.cancel_skill()
    check(playing("fire_breath"), "Interrupted fan begins fading")
    await create_timer(0.4).timeout
    check(not playing("fire_breath"), "Interrupted fan finishes fading")
    key(KEY_R)
    await process_frame
    await hold("qa_skill_1", 0.95)
    await create_timer(4.5).timeout
    check(heard.count("fire_breath") == 2 and not playing("fire_breath"), "Full fan ends without restarting audio on each tick")
    var releases := heard.count("release")
    await hold("qa_skill_2", 0.95)
    check(heard.count("release") == releases + 1 and heard.count("meteor") == 0, "Meteor sounds at contact after release")
    qa.cancel_skill()
    await create_timer(2.4).timeout
    check(heard.count("meteor") == 3, "All three released meteors sound independently")
    var forms := heard.count("formation")
    releases = heard.count("release")
    await hold("qa_skill_3", 0.95)
    await create_timer(0.5).timeout
    qa.body.global_position.x += 120.0
    await hold("qa_skill_3", 0.12)
    check(heard.count("formation") == forms + 1 and heard.count("release") == releases + 1 and heard.count("wall") == 2, "Each wall sounds once, only first uses full cast")
    qa.cancel_skill()
    qa._begin_fire(3)
    qa.fire_target_valid = false
    qa._release_fire(3)
    check(heard.count("wall") == 2 and heard.count("release") == releases + 1, "Invalid placement stays silent")
    for pair in [["qa_down", KEY_T], ["qa_revive", KEY_Y], ["qa_ghost", KEY_U]]:
        var events := InputMap.action_get_events(pair[0])
        check(events.size() == 1 and events[0].physical_keycode == pair[1], "Wrong binding for " + str(pair[0]))
    await hold("qa_down", 0.08)
    await create_timer(1.0).timeout
    await hold("qa_revive", 0.08)
    check(heard.count("down") == 1 and heard.count("revive") == 1, "Accepted down and successful revival each sound once")
    qa.queue_free()
    await process_frame
    await create_timer(0.3).timeout
    print("FIRE_MAGE_AUDIO_QA failures: ", failures)
    quit(1 if failures else 0)
