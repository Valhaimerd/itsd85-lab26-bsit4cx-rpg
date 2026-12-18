extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func hold_first_status(hud, touch: InputEventScreenTouch) -> void:
    var display = hud.party_status
    var slot: Control = display.status_slots[0].frame
    touch.position = slot.get_global_transform_with_canvas() * (slot.size / 2.0)
    touch.pressed = true
    hud._input(touch)
    assert(display.detail_panel.visible)

func run() -> void:
    var scene: Node = load("res://tests/fixtures/class_qa/WarriorSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await process_frame
    var hud = scene.get_node("SkillHUD")
    var charge: Control = hud.charge_bar
    var icon_frame: Control = hud.charge_icon.get_parent()
    var charge_bounds := charge.get_global_rect().merge(icon_frame.get_global_rect())
    assert(root.get_visible_rect().grow(1.0).encloses(charge_bounds))
    assert(not charge_bounds.intersects(hud.bases.attack.get_global_rect()))
    for button in hud.buttons.values():
        assert(not charge_bounds.intersects(button.frame.get_global_rect()))
    scene.body.position.y = 400.0
    scene._update_camera()
    assert(is_equal_approx(scene.get_node("Camera2D").position.y, 350.0))
    var display = hud.party_status
    assert(is_instance_valid(display))
    scene.test_health = 40.0
    scene.wild_left = 2.4
    scene.berserk_left = 5.8
    scene.passive_stacks = 2
    scene.passive_stack_left = 0.04
    hud._process(0.0)
    assert(display.party_rows[0].value.text == "40 / %d" % scene.max_health)
    assert(display.party_rows[0].health.color == Color("355d38"))
    assert(is_equal_approx(display.party_rows[0].health.size.x, (display.party_rows[0].track.size.x - 4.0) * (40.0 / scene.max_health)))
    assert(Rect2(Vector2.ZERO, display.party_rows[0].track.size).encloses(display.party_rows[0].health.get_rect()))
    var warrior := display.party_rows[0].portrait.texture as AtlasTexture
    var rogue := display.party_rows[1].portrait.texture as AtlasTexture
    assert(warrior.atlas.resource_path == scene.catalog.Warrior.default_portrait.path)
    assert(rogue.atlas.resource_path == scene.catalog.Rogue.default_portrait.path)
    assert(display.party_rows[0].value.get_parent() == display.party_rows[0].track)
    assert(display.party_rows[0].shield.get_parent() == display.party_rows[0].track)
    assert(display.party_rows[0].value.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER)
    assert(display.party_rows[0].value.vertical_alignment == VERTICAL_ALIGNMENT_CENTER)
    assert(is_equal_approx(display.status_slots[0].frame.size.x, 49.0 * 1.4))
    assert(display.status_slots[0].frame.position.x > display.status_slots[1].frame.position.x)
    assert(display.party_rows[1].value.text == "DOWNED")
    assert(not display.party_rows[2].row.visible and not display.party_rows[3].row.visible)
    assert(not display.party_rows[1].health.visible)
    assert(display.status_slots[0].frame.visible and display.status_slots[2].frame.visible)
    assert(not display.status_slots[3].frame.visible)
    assert(display.status_slots[0].label.text == "3s")
    assert(display.status_slots[1].label.text == "6s")
    assert(display.status_slots[2].label.text == "2 1s")
    assert(display.status_slots[0].label.get_theme_font_size("font_size") == 16)
    var touch := InputEventScreenTouch.new()
    touch.index = 12
    hold_first_status(hud, touch)
    assert(display.detail_panel.visible and display.detail_title.text == "Wild Charge")
    assert(display.detail_icon.texture != null and display.detail_time.text == "3s")
    assert(is_equal_approx(display.detail_panel.size.x, 350.0))
    assert(display.detail_title.get_theme_font_size("font_size") == 20)
    assert(display.detail_body.get_theme_font_size("font_size") == 17)
    assert(display.detail_time.get_theme_font_size("font_size") == 18)
    var panel := Rect2(Vector2.ZERO, display.detail_panel.size)
    var icon: Rect2 = display.detail_icon.get_rect()
    var title: Rect2 = display.detail_title.get_rect()
    var timer: Rect2 = display.detail_time.get_rect()
    var description: Rect2 = display.detail_body.get_rect()
    assert(title.position.x > icon.end.x and is_equal_approx(title.position.y, icon.position.y))
    assert(timer.position.x > title.end.x and is_equal_approx(timer.position.y, icon.position.y))
    assert(display.detail_time.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT)
    assert(is_equal_approx(description.position.x, icon.position.x) and description.position.y > icon.end.y)
    assert(is_equal_approx(description.end.x, timer.end.x))
    for bounds: Rect2 in [icon, title, timer, description]:
        assert(panel.encloses(bounds))
    var popup: Rect2 = display.detail_panel.get_global_rect()
    assert(root.get_visible_rect().grow(0.01).encloses(popup))
    assert(popup.end.x < display.status_slots[1].frame.get_global_rect().position.x)
    scene.wild_left = 1.8
    hud._process(0.0)
    assert(display.status_slots[0].label.text == "2s" and display.detail_time.text == "2s")
    var wave: CanvasLayer = scene.get_node("EncounterQA")
    var view := root.get_visible_rect()
    var narrower_view := Rect2(0, 0, 1280, 720)
    hud._apply_layout(narrower_view, narrower_view)
    wave.panel.position.x = (narrower_view.size.x - wave.panel.size.x) * 0.5
    wave.show()
    hud._process(0.0)
    # A layout change releases the previous touch. Check the popup at the new slot.
    hold_first_status(hud, touch)
    assert(not display.detail_panel.get_global_rect().intersects(wave.panel.get_global_rect()),
        "The wide details card must clear the encounter banner.")
    var inset_view := Rect2(0, 0, 1343, 720)
    var safe := Rect2(68, 36, 1206, 630)
    hud._apply_layout(inset_view, safe)
    hud._process(0.0)
    hold_first_status(hud, touch)
    assert(safe.encloses(display.party_rows[0].row.get_global_rect()), "The health row must honor the top and left insets.")
    assert(safe.encloses(display.status_slots[0].frame.get_global_rect()), "The status strip must honor the top and right insets.")
    assert(safe.encloses(display.detail_panel.get_global_rect()), "The held status detail must stay inside the safe area.")
    hud._apply_layout(view, view)
    wave._layout()
    var window_size := root.size
    for resolution in [Vector2i(1343, 720), Vector2i(960, 540), Vector2i(1600, 720), Vector2i(1024, 768)]:
        root.size = resolution
        await process_frame
        await process_frame
        assert(root.size == resolution)
        scene.wild_left = 1.8
        hud._process(0.0)
        hold_first_status(hud, touch)
        var resized := root.get_visible_rect()
        var factor: float = hud.canvas.scale.x
        var health_bounds: Rect2 = display.party_rows[0].row.get_global_rect()
        var status_bounds: Rect2 = display.status_slots[0].frame.get_global_rect()
        assert(absf(health_bounds.position.x - resized.position.x - 14.0 * factor) < 0.2)
        assert(absf(health_bounds.position.y - resized.position.y - 8.0 * factor) < 0.2)
        assert(absf(resized.end.x - status_bounds.end.x - 4.0 * factor) < 0.2)
        assert(absf(status_bounds.position.y - resized.position.y - 10.0 * factor) < 0.2)
        assert(resized.grow(0.01).encloses(display.detail_panel.get_global_rect()))
        assert(not display.detail_panel.get_global_rect().intersects(wave.panel.get_global_rect()))
    root.size = window_size
    await process_frame
    await process_frame
    hud._process(0.0)
    hold_first_status(hud, touch)
    touch.pressed = false
    hud._input(touch)
    assert(not display.detail_panel.visible)
    touch.pressed = true
    hud._input(touch)
    scene.wild_left = 0.0
    hud._process(0.0)
    assert(not display.detail_panel.visible)
    scene.get_node("TestAlly").revive_fixture()
    scene.mode = "downed"
    scene.wild_left = 0.0
    scene.berserk_left = 0.0
    scene.passive_stacks = 0
    hud._process(0.0)
    assert(display.party_rows[1].value.text == "HP unavailable")
    assert(display.party_rows[0].value.text == "DOWNED")
    assert(not display.party_rows[0].health.visible)
    assert(not display.status_slots[0].frame.visible)
    display.set_party(0, {"name": "QA", "health": 100.0, "max_health": 100.0, "shield": 34.0})
    assert(display.party_rows[0].portrait.texture == null)
    assert(display.party_rows[0].value.text == "100 / 100 + 34")
    assert(display.party_rows[0].shield.visible and is_equal_approx(display.party_rows[0].shield.size.x, (display.party_rows[0].track.size.x - 4.0) * 0.34))
    assert(is_equal_approx(display.party_rows[0].shield.position.x + display.party_rows[0].shield.size.x, display.party_rows[0].track.size.x - 2.0))
    assert(is_equal_approx(display.party_rows[0].health.position.x + display.party_rows[0].health.size.x, display.party_rows[0].track.size.x - 2.0))
    display.set_party(0, {"name": "QA", "health": 100.0, "max_health": 100.0, "shield": 0.0})
    assert(not display.party_rows[0].shield.visible and display.party_rows[0].value.text == "100 / 100")
    var guard := {"id": "guard", "name": "Guard", "description": "Guard is active.",
        "icon": "res://assets/ui/phase2/Paladin/Guard.png"}
    display.set_effects([guard])
    display.begin_status_hold(14, touch.position, [guard])
    assert(display.detail_panel.visible and display.detail_title.text == "Guard")
    assert(display.status_slots[0].label.text.is_empty() and display.detail_time.text.is_empty())
    display.end_status_hold(14)
    var effects: Array = []
    for i in range(10):
        effects.append({"icon": "res://assets/ui/phase2/Warrior/Wild Charge.png"})
    display.set_effects(effects)
    assert(display.status_slots[7].label.text == "+3")
    assert(display.status_slots[7].icon.texture == null)
    var status_icons := preload("res://scripts/player_status_icons.gd")
    var debuffs := status_icons.describe({"poison": [2.4, 2], "root": [1.2, 0], "stun": [0.9, 0], "web_slow": [1.5, 0]})
    display.set_effects(debuffs)
    for index in debuffs.size():
        var slot: Dictionary = display.status_slots[index]
        var texture: Texture2D = slot.icon.texture
        assert(slot.frame.visible and not slot.symbol.visible)
        assert(texture != null and texture.get_size() == Vector2(16, 16))
        assert(texture.resource_path == debuffs[index].icon)
        assert(slot.icon.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
        assert(root.get_visible_rect().grow(0.01).encloses(slot.frame.get_global_rect()))
    display.begin_status_hold(15, touch.position, debuffs)
    assert(display.detail_panel.visible and display.detail_title.text == "Root")
    assert(display.detail_time.text == "2s" and display.detail_icon.texture != null)
    display.end_status_hold(15)
    display.set_effects([])
    assert(not display.status_slots[0].frame.visible)
    print("WARRIOR_PARTY_STATUS_OK")
    scene.queue_free()
    await process_frame
    quit()
