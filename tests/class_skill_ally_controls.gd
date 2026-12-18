extends SceneTree

const ARENA = preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const CATALOG = preload("res://scripts/character_catalog.gd")
const EXPECTED_ARMOR := [2, 1, 0, 2, 0, 0, 0, 0]

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena := ARENA.instantiate()
    arena.initial_class = 0
    root.add_child(arena)
    for index in CATALOG.IDS.size():
        arena.switch_class(index)
        await physics_frame
        await process_frame
        var qa = arena.active
        var starting_health: float = qa.test_health
        var armor: int = EXPECTED_ARMOR[index]
        qa.take_test_damage(10.0)
        check(is_equal_approx(qa.test_health, starting_health - 10.0 + armor),
            "Skill QA damage must respect the active class's Armor")
        var first = qa.get_node_or_null("TestAlly")
        var second = qa.get_node_or_null("TestAlly2")
        if not check(is_instance_valid(first) and is_instance_valid(second), "Class %s needs both ally fixtures" % CATALOG.IDS[index]):
            continue
        check(first.max_health == 100.0 and second.max_health == 100.0, "Both allies must have a 100 HP cap")
        check_health(first, second, 100.0, 100.0, "Both allies must spawn at full health")
        press(KEY_MINUS)
        check_health(first, second, 80.0, 80.0, "The damage key must hit both unprotected allies")
        if index == 0:
            await check_paused_controls(arena, first, second)
            for hit in range(4):
                press(KEY_MINUS)
            check_health(first, second, 0.0, 0.0, "Repeated damage must clamp both allies at zero")
            check(not first.alive and not second.alive, "Zero health must mark both allies inactive")
        press(KEY_EQUAL)
        check_health(first, second, 100.0, 100.0, "The heal key must refill both allies")
        check(first.alive and second.alive, "The heal key must make both allies targetable again")
        if CATALOG.IDS[index] == &"paladin":
            await check_paladin(qa, first, second)
        elif CATALOG.IDS[index] == &"priest":
            check_priest(qa, first, second)

    arena.queue_free()
    await process_frame
    if failures == 0:
        print("CLASS_SKILL_ALLY_CONTROLS_OK")
    quit(0 if failures == 0 else 1)

func check_paused_controls(arena, first: Node2D, second: Node2D) -> void:
    var party = arena.active.get_node("SkillHUD").party_status
    await process_frame
    check(party.party_rows[1].name.text == "Ally 1" and party.party_rows[2].name.text == "Ally 2", "Party HUD must name the two ally fixtures")
    check(party.party_rows[1].value.text == "80 / 100" and party.party_rows[2].value.text == "80 / 100", "Party HUD must show both injured HP values")
    press(KEY_P)
    await process_frame
    check(paused and is_instance_valid(arena.picker), "P must open the picker before testing paused shortcuts")
    press(KEY_MINUS)
    check_health(first, second, 80.0, 80.0, "The damage key must be ignored while the picker is open")
    press(KEY_EQUAL)
    check_health(first, second, 80.0, 80.0, "The heal key must be ignored while the picker is open")
    press(KEY_ESCAPE)
    await process_frame
    check(not paused and not is_instance_valid(arena.picker), "Closing the picker must resume practice")

func check_paladin(qa, first: Node2D, second: Node2D) -> void:
    check(qa.living_allies == [first, second], "Paladin skills must use the on-screen ally fixtures")
    qa._drop_hammer(first)
    await create_timer(0.45, true, true).timeout
    check(first.oath_left > 0.0 and second.oath_left == 0.0, "Divine Oath must protect the chosen ally")
    press(KEY_MINUS)
    check_health(first, second, 84.0, 80.0, "The damage key must honor Divine Oath reduction")
    press(KEY_EQUAL)
    check(first.oath_left > 0.0, "The heal key must preserve Divine Oath")
    press(KEY_MINUS)
    qa._start_banner()
    qa.banner_heal_timer = 0.01
    for frame in range(3):
        await physics_frame
    check_health(first, second, 88.0, 84.0, "A Battle Banner tick must heal both injured allies in range")

func check_priest(qa, first: Node2D, second: Node2D) -> void:
    check(qa.living_allies == [first, second], "Priest skills must use the on-screen ally fixtures")
    qa.penance_impact(first.global_position + Vector2(0, -40), first)
    check(qa._state(first).shield == 4.0 and qa._state(second).shield == 0.0, "Penance must shield the ally hit by the bolt")
    var spawn: Vector2 = qa.body.global_position
    qa.body.global_position = first.global_position + Vector2(-90, 0)
    qa._start_barrier()
    press(KEY_MINUS)
    check_health(first, second, 100.0, 80.0, "Barrier must block the practice hit only inside its area")
    check(qa._state(first).shield == 4.0, "Barrier must block damage before it consumes Penance")
    qa._end_barrier()
    press(KEY_MINUS)
    check_health(first, second, 84.0, 60.0, "The damage key must consume Penance before subtracting HP")
    check(qa._state(first).shield == 0.0, "The hit must spend the four-point shield")

    press(KEY_EQUAL)
    press(KEY_MINUS)
    qa.body.global_position = spawn
    qa._begin_cast(2)
    qa._step_skill(0.81)
    qa._release_cast(2)
    qa._step_skill(0.26)
    check_health(first, second, 95.75, 95.75, "Circle of Healing applies its Focus bonus to both injured allies in range")

func press(keycode: Key) -> void:
    var key := InputEventKey.new()
    key.physical_keycode = keycode
    key.keycode = keycode
    key.pressed = true
    root.push_input(key, true)
    key.pressed = false
    root.push_input(key, true)

func check_health(first: Node2D, second: Node2D, first_hp: float, second_hp: float, message: String) -> void:
    check(is_equal_approx(first.health, first_hp) and is_equal_approx(second.health, second_hp),
        "%s. Expected %.1f and %.1f, got %.1f and %.1f." % [message, first_hp, second_hp, first.health, second.health])

func check(value: bool, message: String) -> bool:
    if not value:
        failures += 1
        push_error(message)
    return value
