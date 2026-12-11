extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.get_node("UISound").name = "UnusedUISound"
    var scene: Control = load("res://scenes/ui/character_selection/CharacterSelectionPreview.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await process_frame
    var first_slot: Button = scene.rows[0]
    var normal := first_slot.get_theme_stylebox("normal") as StyleBoxFlat
    if normal == null or normal.get_border_width(SIDE_LEFT) != 0:
        push_error("Skill slots must not show a plain rectangular border")
        quit(1)
        return
    if not first_slot.get_node("Icon").material is ShaderMaterial:
        push_error("Skill icons must be clipped to their stepped frames")
        quit(1)
        return
    if not first_slot.get_theme_stylebox("focus") is StyleBoxEmpty:
        push_error("Skill focus must use the stepped frame")
        quit(1)
        return
    var slots := get_nodes_in_group("character_skill_slot")
    if slots.size() != 15:
        push_error("All filled and empty skill slots must be styled")
        quit(1)
        return
    for slot in slots:
        for state in ["normal", "disabled"]:
            var style := slot.get_theme_stylebox(state) as StyleBoxFlat
            assert(style != null and style.get_border_width(SIDE_LEFT) == 0)
        assert(slot.get_theme_stylebox("focus") is StyleBoxEmpty)
        var slot_border := slot.get_node("SlotFrame").get_theme_stylebox("panel") as StyleBoxTexture
        assert(slot_border.texture_margin_left <= 10.0)
    var attribute_card := scene.preview_stage.get_node_or_null("AttributeCard") as Panel
    var skins := scene.content.get_node_or_null("Skins") as Panel
    if attribute_card == null or skins == null:
        push_error("Character selection needs one shared attribute card and a Skins row")
        quit(1)
        return
    var attributes := attribute_card.get_node_or_null("Attributes") as HBoxContainer
    var lore := scene.character_details.get_node_or_null("LoreText") as Label
    if attributes == null or lore == null:
        push_error("The character preview needs the attribute row above the lore panel")
        quit(1)
        return
    assert(attribute_card.get_theme_stylebox("panel") == scene.leather_panel)
    assert(skins.get_theme_stylebox("panel") == scene.leather_panel)
    var skin_slots := skins.get_node("Slots") as HBoxContainer
    assert(skin_slots.get_child_count() == 3)
    var default_skin := skin_slots.get_child(0) as Button
    var skin_portrait := default_skin.get_node("Icon") as TextureRect
    assert(default_skin.button_group.get_pressed_button() == default_skin)
    for i in [1, 2]:
        var future := skin_slots.get_child(i) as Button
        assert(future.disabled and future.get_node_or_null("Icon") == null)
        assert(future.get_node("SlotFrame").get_theme_stylebox("panel") == scene.slot_frame_skin)
    var expected_stats := [
        ["120", "180", "0", "14"], ["90", "180", "0", "6"],
        ["100", "180", "0", "18"], ["130", "180", "10", "8"],
        ["100", "180", "10", "6"], ["100", "180", "14", "6"],
        ["100", "180", "13", "6"], ["100", "180", "14", "6"],
    ]
    var digits := RegEx.create_from_string("[0-9]")
    var stat_names := ["HP", "Movement Speed", "Magic Damage", "Physical Damage"]
    var expected_readings := {
        "Wild Charge": ["240 • 6 s"], "Whirlwind": ["5 / 0.35 s"], "Throw Weapon": ["8–16", "300–600", "2 s"],
        "Berserker": ["1.5 s", "+1 HP / hit"], "Killing Spree": ["1 HP / hit", "0.1 s"],
        "Power Shot": ["5 stacks"], "Barrage": ["12 / arrow", "8 s"],
        "Rain of Arrows": ["720 units", "130 units"], "Rhythm": ["−10% / stack"],
        "Kick": ["4 s / arrow"], "Purge Heal": ["10", "5 HP", "0.5 s", "0.3 s", "4 s"],
        "Divine Oath": ["14", "+10% • 8 s", "−20% • 8 s", "1 s", "0.4 s"],
        "Battle Banner": ["+20%", "+25%", "4 HP / 2 s", "16 s"],
        "Penance": ["5", "+4", "12", "3 s", "8–12 s"],
        "Burst Blink": ["12", "330 units", "86.6 units", "5 s"],
        "Fireball": ["14", "1 / s • 8 s"], "Icicle": ["13", "50% • 3 s"],
        "Arcane Blast": ["14", "2 s"],
    }
    var lore_seen: Array[String] = []
    assert(attributes.get_child_count() == stat_names.size())
    for index in range(8):
        scene._select(index)
        var shown_portrait := scene.portraits[index].get_node("Portrait").texture as AtlasTexture
        if shown_portrait == null or shown_portrait.atlas.get_size() != Vector2(64, 64):
            push_error("Character Selection must use a face crop from the dedicated default portrait for %s" % scene.NAMES[index])
            quit(1)
            return
        assert(shown_portrait.filter_clip and shown_portrait.region.size.x == shown_portrait.region.size.y)
        assert(shown_portrait.region.size.x >= 39.0 and shown_portrait.region.size.x <= 46.0)
        assert(skin_portrait.texture == shown_portrait)
        assert(default_skin.button_pressed and scene.NAMES[index] in default_skin.accessibility_name)
        for stat in range(stat_names.size()):
            var cell := attributes.get_child(stat) as HBoxContainer
            assert(cell != null, "Attributes must be plain icon-and-value pairs")
            var value := cell.get_node("Value") as Label
            assert(cell.has_node("Icon") and cell.get_child_count() == 2)
            if index == 2 and stat == 3:
                assert("9–18" in cell.tooltip_text and "full charge" in cell.tooltip_text)
                assert("9–18" in value.accessibility_name)
            else:
                assert(cell.tooltip_text == stat_names[stat])
            var ink: Color = scene.ATTRIBUTE_COLORS[stat]
            assert(cell.get_node("Icon").ink == ink and value.get_theme_color("font_color") == ink)
            assert(cell.get_node("Icon").custom_minimum_size.x <= 18.0)
            assert(value.get_theme_font_size("font_size") <= 16)
            assert(value.text == expected_stats[index][stat])
            assert(value.accessibility_name.begins_with(stat_names[stat]))
        assert(lore.text.ends_with(".") and lore.text.count(".") == 1 and not lore_seen.has(lore.text))
        lore_seen.append(lore.text)
        for row in scene.rows:
            assert(row.get_node("Icon").texture != null)
            assert(row.get_node("Icon").material is ShaderMaterial)
    first_slot.grab_focus()
    await process_frame
    assert(first_slot.has_focus())
    assert(first_slot.get_node("SlotFrame").modulate.r > 1.0)
    var original_portrait: Texture2D = scene.portraits[0].get_node("Portrait").texture
    assert(scene.background.texture != null and scene.background.material is ShaderMaterial)
    var previous_card_width := 0.0
    for bounds in [Rect2(0, 0, 1280, 720), Rect2(0, 0, 1584, 720), Rect2(0, 0, 960, 720), Rect2(0, 0, 960, 540), Rect2(45, 10, 1494, 700)]:
        scene._apply_layout(bounds)
        var content_bounds := Rect2(scene.content.position, scene.content.size * scene.content.scale)
        assert(bounds.encloses(content_bounds))
        assert(scene.left_column.get_rect().end.x <= scene.class_label.position.x)
        assert(scene.right_column.get_rect().end.x <= scene.content.size.x)
        assert(scene.center_column.size.x > scene.left_column.size.x)
        assert(scene.center_column.size.x >= scene.right_column.size.x - 2.0)
        assert(scene.left_column.position.x > 0 and scene.right_column.get_rect().end.x < scene.content.size.x)
        assert(scene.forest.size.x == scene.preview_stage.size.x - 4.0)
        assert(is_equal_approx(scene.preview.position.x, scene.preview_stage.size.x / 2.0))
        await process_frame
        var preview_bounds := Rect2(Vector2.ZERO, scene.preview_stage.size)
        assert(preview_bounds.encloses(attribute_card.get_rect()))
        assert(attribute_card.position.y >= scene.preview.position.y + 32.0 * scene.preview.scale.y)
        var first := attributes.get_child(0) as Control
        var last := attributes.get_child(attributes.get_child_count() - 1) as Control
        var center_x := attribute_card.position.x + attributes.position.x + (first.position.x + last.get_rect().end.x) / 2.0
        assert(absf(center_x - preview_bounds.get_center().x) <= 1.0)
        var details_bounds := Rect2(Vector2.ZERO, scene.character_details.size)
        assert(details_bounds.encloses(lore.get_rect()))
        assert(not attributes.get_global_rect().intersects(lore.get_global_rect()))
        assert(scene.center_column.get_rect().encloses(skins.get_rect()))
        assert(scene.character_details.get_rect().end.y < skins.position.y and skins.get_rect().end.y < scene.back_button.position.y)
        assert(Rect2(Vector2.ZERO, skins.size).encloses(skin_slots.get_rect()))
        for index in range(8):
            scene._select(index)
            assert(lore.get_line_count() <= 2)
            assert(lore.get_line_height() * lore.get_line_count() <= lore.size.y)
            for slot in range(scene.rows.size()):
                var skill_name: String = scene.LOADOUTS[index][slot]
                scene._inspect(slot)
                await process_frame
                assert(scene.detail_name.text == skill_name)
                assert(scene.detail_icon.texture == scene.rows[slot].get_node("Icon").texture)
                assert(scene.detail_categories.get_child_count() > 0, skill_name)
                var columns: int = scene.detail_grid.columns
                assert(columns in [2, 3], skill_name)
                var values: Array[String] = []
                var tiles: Array[Node] = scene.detail_grid.get_children()
                assert(tiles.size() >= 2, skill_name)
                var detail_data: Array = scene.SKILL_DETAILS.for_slot(scene.CLASS_IDS[index], slot)
                assert(tiles.size() == detail_data[2].size(), skill_name)
                assert(scene.detail_categories.get_child_count() == detail_data[0].size(), skill_name)
                assert(scene.detail_scroll.scroll_vertical == 0, skill_name)
                assert(scene.right_column.get_rect().encloses(scene.detail_card.get_rect()))
                assert(scene.detail_card.get_rect().end.y < scene.rows[0].position.y)
                var scroll_content: Control = scene.detail_grid.get_parent()
                assert(scroll_content.size.x <= scene.detail_scroll.size.x)
                for i in range(tiles.size()):
                    var tile: HBoxContainer = tiles[i]
                    var reading: Label = tile.get_node("Value")
                    assert(tile.get_child_count() == 2 and not reading.text.is_empty(), skill_name)
                    assert(not reading.accessibility_name.is_empty() and not tile.tooltip_text.is_empty(), skill_name)
                    assert(tile.get_node("Icon").ink == reading.get_theme_color("font_color"), skill_name)
                    assert(scene.detail_grid.get_rect().size.x + 0.1 >= tile.get_rect().end.x, skill_name)
                    if i > 0 and i % columns != 0:
                        assert(tile.position.x > tiles[i - 1].position.x, skill_name)
                        assert(is_equal_approx(tile.position.y, tiles[i - 1].position.y), skill_name)
                    var width := reading.get_theme_font("font").get_string_size(reading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
                    assert(reading.get_line_count() == 1 and reading.size.x + 1 >= width, skill_name)
                    values.append(reading.text)
                if skill_name in ["Penance", "Divine Oath", "Throw Weapon", "Battle Banner", "Berserker"]:
                    assert(not scene.detail_scroll.get_v_scroll_bar().visible, skill_name + " should fit")
                if skill_name in ["Penance", "Divine Oath", "Purge Heal"]:
                    assert(tiles[0].get_node("Icon").ink == Color("f49b96"), skill_name)
                    assert(tiles[2 if skill_name != "Penance" else 1].get_node("Icon").ink == Color("b8db9f"), skill_name)
                    assert(tiles[-1].get_node("Icon").ink == Color("f4d5a0"), skill_name)
                for value in expected_readings.get(skill_name, []):
                    assert(value in values, skill_name + " missing " + value)
                assert(not scene.detail_name.get_rect().intersects(scene.details_button.get_rect()), skill_name)
                assert(not scene.detail_categories.get_rect().intersects(scene.details_button.get_rect()), skill_name)
                assert(scene.detail_card.get_rect().size.x >= scene.details_button.get_rect().end.x, skill_name)
                if bounds.size.x == 1280:
                    scene.details_button.pressed.emit()
                    assert(scene.popup_kind == "skill_details" and scene.popup_layer.visible, skill_name)
                    assert(scene.skill_popup_title.text == skill_name, skill_name)
                    assert(scene.skill_popup_rows.get_child_count() == tiles.size(), skill_name)
                    await process_frame
                    for i in range(tiles.size()):
                        var row: HBoxContainer = scene.skill_popup_rows.get_child(i)
                        var caption: Label = row.get_node("Caption")
                        assert(caption.get_line_count() == 1 and row.get_node("Value").get_line_count() == 1, skill_name)
                        assert(row.get_combined_minimum_size().x <= scene.skill_popup_scroll.size.x, skill_name)
                        assert(row.get_node("Value").text == values[i], skill_name)
                        assert(not row.get_node("Caption").text.is_empty(), skill_name)
                        assert(row.get_node("Icon").kind == tiles[i].get_node("Icon").kind, skill_name)
                        assert(row.get_node("Icon").ink == tiles[i].get_node("Icon").ink, skill_name)
                    if skill_name == "Berserker":
                        assert(scene.skill_popup_rows.get_child(1).get_node("Icon").kind != scene.skill_popup_rows.get_child(5).get_node("Icon").kind)
                        assert("Basic attack speed" in scene.skill_popup_rows.get_child(1).get_node("Caption").text)
                        assert("drawback" in scene.skill_popup_rows.get_child(4).get_node("Caption").text)
                    scene.skill_popup_close.pressed.emit()
                    assert(scene.detail_name.text == skill_name and not scene.popup_layer.visible)
                    assert(root.gui_get_focus_owner() == scene.details_button)
                var description: Label = scene.detail_description
                assert(not description.text.strip_edges().is_empty() and digits.search(description.text) == null, skill_name + " needs a plain-language description")
                assert(description.get_line_height() * description.get_line_count() <= description.size.y + 1, skill_name)
        if bounds.size.x == 1280:
            previous_card_width = scene.portraits[0].size.x
            if previous_card_width < 88.0:
                push_error("Portrait cards have not been enlarged")
                quit(1)
                return
        if bounds.size.x == 1584:
            assert(scene.portraits[0].size.x > previous_card_width)
        for portrait in scene.portraits:
            assert(scene.left_column.get_global_rect().encloses(portrait.get_global_rect()))
            assert(portrait.get_node("PortraitBorder").size == portrait.size)
            assert(portrait.get_node("PortraitBorder").position == Vector2.ZERO)
            assert(portrait.get_node("PortraitBorder").get_index() > portrait.get_node("Portrait").get_index())
            var border_style := portrait.get_node("PortraitBorder").get_theme_stylebox("panel") as StyleBoxTexture
            assert(border_style != null)
            var border_image := border_style.texture.get_image()
            assert(border_image.get_pixel(border_image.get_width() / 2, border_image.get_height() / 2).a == 0.0)
            assert(portrait.get_node("Portrait").position == Vector2.ZERO)
            assert(portrait.get_node("Portrait").size == portrait.size)
            if not portrait.get_node("Portrait").material is ShaderMaterial:
                push_error("Portrait corners must be masked to the stepped frame")
                quit(1)
                return
            assert(portrait.get_theme_stylebox("normal") is StyleBoxEmpty)
        var badge: Panel = scene.badge_groups[0][0]
        if not is_equal_approx(badge.size.x, scene.portraits[0].size.x * 0.75) or not is_equal_approx(badge.position.x, (scene.portraits[0].size.x - badge.size.x) * 0.5):
            push_error("Player badge must be centered and three quarters of the card width")
            quit(1)
            return
        if not is_equal_approx(scene.portrait_scroll.position.x - scene.left_column.position.x, 10.0):
            push_error("Portrait grid must align to the left padding")
            quit(1)
            return
        for row in scene.rows:
            assert(scene.right_column.get_rect().encloses(row.get_rect()))
        assert(scene.portraits[0].get_node("Portrait").texture == original_portrait)
        scene._choose(3)
        assert(scene.selected == 3 and scene.preview.sprite_frames != null)
        scene._inspect(2)
        assert(not scene.detail_description.text.is_empty())
    scene._apply_layout(Rect2(Vector2.ZERO, scene.size))
    scene._select(0)
    await process_frame
    var click := InputEventMouseButton.new()
    click.position = scene.rows[1].get_global_rect().get_center()
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    root.push_input(click, true)
    click.pressed = false
    root.push_input(click, true)
    assert(scene.detail_name.text == "Wild Charge")
    scene.rows[2].grab_focus()
    var keyboard := InputEventKey.new()
    keyboard.keycode = KEY_ENTER
    keyboard.pressed = true
    root.push_input(keyboard, true)
    keyboard.pressed = false
    root.push_input(keyboard, true)
    assert(scene.detail_name.text == "Berserker")
    await process_frame
    await process_frame
    assert(not scene.detail_scroll.get_v_scroll_bar().visible)
    click.position = scene.details_button.get_global_rect().get_center()
    click.pressed = true
    root.push_input(click, true)
    click.pressed = false
    root.push_input(click, true)
    assert(scene.popup_kind == "skill_details")
    keyboard.keycode = KEY_TAB
    keyboard.pressed = true
    root.push_input(keyboard, true)
    keyboard.pressed = false
    root.push_input(keyboard, true)
    var popup_focus := root.gui_get_focus_owner()
    assert(popup_focus != null and scene.skill_popup.is_ancestor_of(popup_focus), "Tab stays in the Details panel")
    var small_bounds := Rect2(35, 12, 775, 272)
    scene._apply_layout(small_bounds)
    await process_frame
    await process_frame
    assert(small_bounds.encloses(scene.skill_popup.get_global_rect()))
    assert(scene.skill_popup_scroll.get_v_scroll_bar().visible)
    scene.skill_popup_scroll.grab_focus()
    keyboard.keycode = KEY_DOWN
    keyboard.pressed = true
    root.push_input(keyboard, true)
    keyboard.pressed = false
    root.push_input(keyboard, true)
    await process_frame
    assert(scene.skill_popup_scroll.scroll_vertical > 0, "Overflow can be read with the keyboard")
    var scroll_gamepad := InputEventJoypadButton.new()
    scroll_gamepad.button_index = JOY_BUTTON_DPAD_UP
    scroll_gamepad.pressed = true
    root.push_input(scroll_gamepad, true)
    scroll_gamepad.pressed = false
    root.push_input(scroll_gamepad, true)
    assert(scene.skill_popup_scroll.scroll_vertical == 0, "Overflow can be read with the controller")
    keyboard.keycode = KEY_ESCAPE
    keyboard.pressed = true
    root.push_input(keyboard, true)
    keyboard.pressed = false
    root.push_input(keyboard, true)
    assert(not scene.popup_layer.visible and root.gui_get_focus_owner() == scene.details_button)
    scene._apply_layout(Rect2(Vector2.ZERO, scene.size))
    scene.rows[2].grab_focus()
    var gamepad := InputEventJoypadButton.new()
    gamepad.button_index = JOY_BUTTON_DPAD_DOWN
    gamepad.pressed = true
    root.push_input(gamepad, true)
    gamepad.pressed = false
    root.push_input(gamepad, true)
    assert(root.gui_get_focus_owner() == scene.rows[3], "Controller can move focus between skill tiers")
    keyboard.keycode = KEY_ENTER
    keyboard.pressed = true
    root.push_input(keyboard, true)
    keyboard.pressed = false
    root.push_input(keyboard, true)
    assert(scene.detail_name.text == "Killing Spree")
    assert(scene.detail_scroll.scroll_vertical == 0)
    # Extra buttons exercise roster overflow without registering new classes.
    var rail: ScrollContainer = scene.portrait_scroll
    var grid: GridContainer = scene.portrait_grid
    for index in scene.CATALOG.DISPLAY_ORDER.size():
        assert(grid.get_child(index).get_meta("class_id") == scene.CATALOG.DISPLAY_ORDER[index])
    for index in range(4):
        var filler := Button.new()
        filler.mouse_filter = Control.MOUSE_FILTER_PASS
        filler.custom_minimum_size = scene.portraits[0].custom_minimum_size
        grid.add_child(filler)
    await process_frame
    await process_frame
    assert(rail.get_v_scroll_bar().visible)
    var rail_bounds := rail.get_global_rect()
    var last_portrait := grid.get_child(grid.get_child_count() - 1) as Button
    (grid.get_child(grid.get_child_count() - 4) as Button).grab_focus()
    keyboard.keycode = KEY_DOWN
    keyboard.pressed = true
    root.push_input(keyboard, true)
    keyboard.pressed = false
    root.push_input(keyboard, true)
    await process_frame
    assert(root.gui_get_focus_owner() == last_portrait and rail.scroll_vertical > 0)
    assert(rail.get_global_rect().is_equal_approx(rail_bounds))
    rail.scroll_vertical = 0

    # This Godot version feeds emulated mouse gestures to ScrollContainer.
    var finger := InputEventMouseButton.new()
    finger.button_index = MOUSE_BUTTON_LEFT
    finger.pressed = true
    finger.position = rail_bounds.get_center() + Vector2(-8, 40)
    root.push_input(finger, true)
    await process_frame
    var drag := InputEventMouseMotion.new()
    drag.button_mask = MOUSE_BUTTON_MASK_LEFT
    drag.relative = Vector2(0, -95)
    drag.position = finger.position + drag.relative
    root.push_input(drag, true)
    await process_frame
    finger.pressed = false
    finger.position = drag.position
    root.push_input(finger, true)
    assert(rail.scroll_vertical > 0, "A touch drag must scroll an overflowing roster")
    assert(not rail.is_ancestor_of(scene.ready_button) and not rail.is_ancestor_of(scene.detail_card))

    scene._choose(3)
    scene.loading_requested.connect(func(_assignments: Dictionary): pass)
    scene._toggle_ready()
    assert(scene.selection_state.players[scene.local_player_id].locked == 3)
    print("CHARACTER_SELECTION_RESPONSIVE_OK")
    scene.queue_free()
    await process_frame
    quit()
