extends SceneTree

class MissingFixtureArena extends "res://scripts/qa/characters/class_qa_arena.gd":
    func _instantiate_class(index: int) -> Node2D:
        return null if index == 1 else super._instantiate_class(index)

const CATALOG = preload("res://scripts/character_catalog.gd")

func _initialize() -> void:
    run.call_deferred()

func press(keycode: Key, shift := false) -> void:
    var key := InputEventKey.new()
    key.keycode = keycode
    key.physical_keycode = keycode
    key.shift_pressed = shift
    key.pressed = true
    root.push_input(key, true)
    key.pressed = false
    root.push_input(key, true)

func choose(arena, index: int) -> void:
    arena.picker.portraits[index].pressed.emit()
    arena.picker.ready_button.pressed.emit()

func run() -> void:
    for path in ["res://scenes/qa/characters/ClassSkillQA.tscn", "res://scenes/qa/characters/ClassTerrainQA.tscn"]:
        var arena = load(path).instantiate()
        root.add_child(arena)
        await process_frame
        assert(arena.active == null and arena.picker != null and paused)
        press(KEY_ESCAPE)
        await process_frame
        assert(arena.active == null and arena.picker == null and arena.choose_button.visible and not paused)
        arena.choose_button.pressed.emit()
        await process_frame
        choose(arena, 0)
        await process_frame
        assert(arena.selected == 0 and arena.active != null and not paused)
        var first_menu = arena.active.get_node("InGameOverlayQA")
        first_menu.open_menu()
        for menu_button in first_menu.modal.find_children("*", "Button", true, false):
            if menu_button.text == "Change Class":
                menu_button.pressed.emit()
                break
        await process_frame
        assert(arena.picker != null and paused and not first_menu.paused_by_menu)
        press(KEY_ESCAPE)
        await process_frame
        assert(arena.picker == null and not paused)
        Input.action_press(&"qa_skill_1")
        arena.active._begin_skill(1)
        assert(arena.active.throw_aiming)
        press(KEY_F3)
        await process_frame
        assert(not arena.active.throw_aiming and not Input.is_action_pressed(&"qa_skill_1"))
        press(KEY_ESCAPE)
        await process_frame
        assert(not paused)

        for index in range(CATALOG.IDS.size()):
            var position := Vector2(1500 + index * 10, 350)
            var facing := -1 if index % 2 == 0 else 1
            arena.active.body.global_position = position
            arena.active.facing = facing
            var previous: WeakRef = weakref(arena.active)
            Input.action_press(&"qa_attack")
            press(KEY_F3)
            await process_frame
            assert(is_instance_valid(arena.picker) and paused and not Input.is_action_pressed(&"qa_attack"))
            assert(arena.picker.selected == arena.selected and arena.picker.ready_button.text == "Play Class")
            press(KEY_2)
            await process_frame
            assert(arena.active == previous.get_ref())
            var preview = arena.picker
            choose(arena, index)
            preview.practice_confirmed.emit(CATALOG.IDS[index])
            await process_frame
            assert(arena.selected == index and arena.active.selected == index and not paused)
            assert(absf(arena.active.body.global_position.x - position.x) < 2.0)
            assert(absf(arena.active.body.global_position.y - position.y) < 40.0)
            assert(arena.active.facing == facing and arena.active.body.has_node("CharacterLight"))
            if index == 0:
                assert(arena.active == previous.get_ref(), "Reconfirming the same class must keep the actor")
            else:
                assert(previous.get_ref() == null, "Class switch must release the previous actor")

        var active: Node2D = arena.active
        for index in [-1, arena.selected, CATALOG.IDS.size()]:
            arena.switch_class(index)
            assert(arena.active == active)
        var menu = active.get_node("InGameOverlayQA")
        menu.open_menu()
        assert(paused and menu.paused_by_menu)
        press(KEY_F3)
        await process_frame
        assert(arena.picker != null and not menu.can_process())
        press(KEY_ESCAPE)
        await process_frame
        assert(arena.active == active and arena.picker == null and paused and menu.paused_by_menu and menu.can_process())
        menu.close_overlay()
        arena.free()
        await process_frame

    var game = load("res://scenes/qa/combat/GameTerrainQA.tscn").instantiate()
    root.add_child(game)
    await process_frame
    choose(game, 0)
    await physics_frame
    var generation: int = game.navigation_map.generation
    press(KEY_1)
    await process_frame
    var monster: Node2D = game.monster_manager.monster_owner
    var health: float = monster.health
    press(KEY_F)
    assert(game.ai_enabled)
    press(KEY_F3)
    await process_frame
    press(KEY_F)
    press(KEY_2)
    press(KEY_2, true)
    assert(game.selected_monster == 0 and game.selected == 0 and game.ai_enabled)
    game.picker.practice_confirmed.emit(&"missing_class")
    await process_frame
    assert(game.picker != null and not game.picker.popup_kind.is_empty() and game.selected == 0)
    game.picker._dismiss_popup()
    choose(game, 1)
    await physics_frame
    assert(game.selected == 1 and game.navigation_map.generation > generation)
    assert(game.monster_manager.monster_owner == monster and monster.target == game.active and monster.health == health)
    assert(game.selected_monster == 0 and game.ai_enabled)
    for index in [game.selected, -1, CATALOG.IDS.size()]:
        var current_generation: int = game.navigation_map.generation
        game.switch_class(index)
        assert(game.navigation_map.generation == current_generation)
    game.free()

    var broken := MissingFixtureArena.new()
    root.add_child(broken)
    await process_frame
    choose(broken, 1)
    await process_frame
    assert(broken.active == null and broken.picker.popup_kind == "notice" and paused)
    broken.free()
    assert(not paused)
    print("CLASS_QA_SWITCH_OK")
    quit()
