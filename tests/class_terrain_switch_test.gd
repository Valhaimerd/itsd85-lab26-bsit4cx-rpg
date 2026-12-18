extends SceneTree

class UnavailableBody extends "res://scripts/characters/shared/character_action_qa.gd":
    func prepare_practice_body(_index: int) -> bool:
        return false

class MissingFixtureArena extends "res://scripts/qa/characters/class_qa_arena.gd":
    func _instantiate_class(index: int) -> Node2D:
        if index == 1:
            return null
        if index == 2:
            return UnavailableBody.new()
        return super._instantiate_class(index)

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
        if path.ends_with("ClassSkillQA.tscn"):
            var warrior: Node2D = arena.active
            var encounter = warrior.get_node("EncounterQA")
            for key in [KEY_B, KEY_M, KEY_G, KEY_N, KEY_L]:
                press(key)
            Input.action_press(&"qa_previous")
            await physics_frame
            await physics_frame
            Input.action_release(&"qa_previous")
            assert(not encounter.is_processing_input() and not encounter.boss_mode and encounter.wave_remaining == 10)
            assert(warrior.preview_index == 0 and not warrior.previewing)
        await check_character_shortcut(arena)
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
            var selected_face: AtlasTexture = preview.portraits[index].get_node("Portrait").texture
            choose(arena, index)
            preview.practice_confirmed.emit(CATALOG.IDS[index])
            await process_frame
            assert(arena.selected == index and arena.active.selected == index and not paused)
            assert(arena.active.current == arena.active.sprites[index])
            var face: TextureRect = arena.active.get_node("SkillHUD").party_status.party_rows[0].portrait
            var shown := face.texture as AtlasTexture
            assert(shown != null and shown.atlas == selected_face.atlas and shown.region == selected_face.region,
                "%s must show the selected %s portrait and crop" % [path, CATALOG.NAMES[index]])
            assert(face.get_rect() == Rect2(12, 12, 64, 61) and face.material is ShaderMaterial)
            assert(face.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and shown.filter_clip)
            assert(arena.active.sprites.count(null) == CATALOG.IDS.size() - 1,
                "The picker must load only the selected class's body")
            assert(absf(arena.active.body.global_position.x - position.x) < 2.0)
            assert(absf(arena.active.body.global_position.y - position.y) < 40.0)
            assert(arena.active.facing == facing and arena.active.body.has_node("CharacterLight"))
            if CATALOG.IDS[index] == &"archer":
                await process_frame
                var archer_status: String = arena.active.get_node("SkillHUD").status.text
                assert("ARCHER QA" in archer_status and "arrows 16" in archer_status)
                assert("P Character Selection" in archer_status and "P preview" not in archer_status)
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
    await check_character_shortcut(game)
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
    broken.picker._dismiss_popup()
    choose(broken, 0)
    await process_frame
    var retained: Node2D = broken.active
    assert(is_instance_valid(retained) and broken.selected == 0 and not paused)
    press(KEY_F3)
    await process_frame
    choose(broken, 2)
    await process_frame
    assert(broken.active == retained and broken.selected == 0 and paused,
        "A body that fails preparation must keep the current actor")
    assert(broken.picker.popup_kind == "notice")
    broken.free()
    assert(not paused)

    var standalone = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(standalone)
    Input.action_press(&"qa_preview")
    await physics_frame
    await physics_frame
    Input.action_release(&"qa_preview")
    assert(standalone.previewing and not paused, "The standalone fixture must retain animation preview")
    standalone.free()

    print("CLASS_QA_SWITCH_OK")
    quit()

func check_character_shortcut(arena: Node) -> void:
    var actor: Node2D = arena.active
    var status: String = actor.get_node("SkillHUD").status.text
    assert("P Character Selection" in status and "clips" not in status, "The practice HUD must advertise Character Selection")
    press(KEY_P)
    await process_frame
    assert(is_instance_valid(arena.picker) and paused and not actor.previewing, "P must open Character Selection instead of an animation clip")
    var picker: Control = arena.picker
    press(KEY_P)
    await process_frame
    assert(arena.picker == picker, "Pressing P twice must keep the same picker")
    press(KEY_ESCAPE)
    await process_frame
    assert(arena.picker == null and not paused and arena.active == actor and not actor.previewing)
