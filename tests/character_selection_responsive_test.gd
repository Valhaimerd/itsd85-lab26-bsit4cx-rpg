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
    var attribute_skin := attribute_card.get_theme_stylebox("panel") as StyleBoxTexture
    assert(attribute_skin != null)
    assert(attribute_skin.texture_margin_left < scene.leather_panel.texture_margin_left)
    assert(attribute_skin.texture_margin_top < scene.leather_panel.texture_margin_top)
    assert(skins.get_theme_stylebox("panel") == scene.leather_panel)
    var skin_slots := skins.get_node("Slots") as HBoxContainer
    assert(skin_slots.get_child_count() == 3)
    var default_skin := skin_slots.get_child(0) as Button
    var skin_portrait := default_skin.get_node("Icon") as TextureRect
    assert(skin_portrait.position == Vector2.ZERO and skin_portrait.size == default_skin.size)
    assert(skin_portrait.material is ShaderMaterial and skin_portrait.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
    assert(default_skin.button_group.get_pressed_button() == default_skin)
    for i in [1, 2]:
        var future := skin_slots.get_child(i) as Button
        assert(future.disabled and future.get_node_or_null("Icon") == null)
        assert(future.get_node("SlotFrame").get_theme_stylebox("panel") == scene.slot_frame_skin)
    var expected_stats := [
        ["120", "180", "0", "14", "2"], ["90", "180", "0", "6", "1"],
        ["100", "180", "0", "18", "0"], ["130", "180", "10", "8", "2"],
        ["100", "180", "10", "6", "0"], ["100", "180", "14", "6", "0"],
        ["100", "180", "13", "6", "0"], ["100", "180", "14", "6", "0"],
    ]
    var digits := RegEx.create_from_string("[0-9]")
    var decimal := RegEx.create_from_string("[0-9][.][0-9]")
    var full_stack_word := RegEx.create_from_string("(?i)\\bstacks?\\b")
    var stat_names := ["HP", "Movement Speed", "Magic Damage", "Physical Damage", "Armor"]
    var expected_readings := {
        "Swipe": ["14", "130 p", "0.17 s", "3 s"],
        "Wild Charge": ["240 • 6 s", "+6 • 6 s"], "Whirlwind": ["5 / 0.35 s", "5.25 s"], "Throw Weapon": ["8–16", "300–600 p", "2 s"],
        "Berserker": ["2 s", "+1 HP / hit"], "Killing Spree": ["+5% / stk", "5 stks", "1 HP / hit", "0.1 s"],
        "Power Shot": ["5 n", "15 s", "+5% / stk", "5 stks", "5 s", "10 s"], "Barrage": ["12 / hit", "3 n", "8 s"],
        "Rain of Arrows": ["10 / hit", "15 n", "720 p", "260 p"], "Rhythm": ["−10% / stk"],
        "Kick": ["4 s / arrow"], "Purge Heal": ["10", "5 HP", "0.5 s", "0.3 s", "4 s"],
        "Divine Oath": ["14", "+10% • 8 s", "−20% • 8 s", "1 s", "0.4 s", "0.35 s"],
        "Battle Banner": ["+20%", "+25%", "4 HP / 2 s", "16 s"],
        "Penance": ["5 / hit", "+4", "12", "87 p", "9 n", "0.8 s", "3.2 s", "8–12 s"],
        "Healing Focus": ["+5% / stk", "5 stks", "8 s"],
        "Burst Blink": ["12 / hit", "330 p", "87 p", "5 s"],
        "Fireball": ["14", "1 / s • 6 s"], "Icicle": ["13", "50% • 3 s"],
        "Scorching Flames": ["+15%", "8 s"],
        "Winter's Chill": ["2 s", "10 s"],
        "Frost Nova": ["18", "240 p", "0.8 s"],
        "Ice Lance": ["14–28", "0.8 s + 0.8 s", "8 s"],
        "Arcane Blast": ["14", "650 p", "2 s"],
        "Arcane Missiles": ["4 / hit", "12 n", "715 p"], "Arcane Beam": ["760 p"],
        "Fire Breath": ["1 / s • 6 s"], "Meteor": ["16 / hit", "3 n", "1 / s • 6 s"],
        "Blizzard": ["4 / hit"], "Wall of Flames": ["4 n • 6 s", "1 / s • 6 s"],
    }
    var expected_active_cooldowns := {
        "Wild Charge": "Cooldown after buff: 10 s",
        "Berserker": "Cooldown begins after the buff ends: 16 s",
        "Whirlwind": "Cooldown after spin: 6 s",
        "Power Shot": "Cooldown when arrows run out or expire: 10 s",
        "Barrage": "Cooldown after volley: 8 s",
        "Divine Oath": "Cooldown after blessing: 12 s",
        "Battle Banner": "Cooldown after aura: 16 s",
        "Penance": "Cooldown after channel: 8–12 s",
        "Barrier": "Cooldown after field: 20 s",
        "Fire Breath": "Cooldown after fan: 6 s",
        "Wall of Flames": "Cooldown after placement window and walls end: 12 s",
        "Blizzard": "Cooldown after storm: 12 s",
        "Arcane Missiles": "Cooldown after volley: 8 s",
        "Arcane Beam": "Cooldown after beam: 12 s",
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
            if stat_names[stat] == "Armor":
                assert(cell.get_node("Icon").kind == scene.STAT_ICON.Kind.ARMOR)
                assert(is_equal_approx(ink.r, ink.g) and is_equal_approx(ink.g, ink.b))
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
    var framed_panels: Array[Panel] = [scene.left_column, scene.center_column, scene.right_column, scene.preview_stage]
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
        for panel in framed_panels:
            var frame := panel.get_node("BronzeFrame") as Panel
            assert(frame.position.is_zero_approx() and frame.size.is_equal_approx(panel.size))
            assert(frame.mouse_filter == Control.MOUSE_FILTER_IGNORE)
            var trim := frame.get_theme_stylebox("panel") as StyleBoxTexture
            assert(trim == scene.panel_frame_skin and not trim.draw_center)
            assert(trim.texture.get_width() < scene.portrait_frame_skin.texture.get_width())
        assert(scene.forest.material.get_shader_parameter("card_size") == scene.forest.size)
        var preview_bounds := Rect2(Vector2.ZERO, scene.preview_stage.size)
        assert(preview_bounds.encloses(attribute_card.get_rect()))
        assert(attribute_card.position.y >= scene.preview.position.y + 32.0 * scene.preview.scale.y)
        var first := attributes.get_child(0) as Control
        var last := attributes.get_child(attributes.get_child_count() - 1) as Control
        var row_bounds := Rect2(Vector2.ZERO, attributes.size)
        assert(row_bounds.encloses(first.get_rect()) and row_bounds.encloses(last.get_rect()))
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
                    var full_value: String = detail_data[2][i][3]
                    assert(" units" not in reading.text and " count" not in reading.text, skill_name)
                    if full_value.ends_with(" units"):
                        assert(decimal.search(full_value) == null and reading.text.ends_with(" p"), skill_name)
                    assert(tile.tooltip_text.ends_with(": " + reading.text), skill_name)
                    assert(full_stack_word.search(tile.tooltip_text) == null, skill_name)
                    assert(reading.accessibility_name.ends_with(": " + full_value), skill_name)
                    assert(tile.get_node("Icon").ink == reading.get_theme_color("font_color"), skill_name)
                    var reading_caption: String = detail_data[2][i][2]
                    if reading_caption.ends_with(" radius"):
                        assert(tile.get_node("Icon").kind == scene.STAT_ICON.Kind.RADIUS, skill_name)
                    elif reading_caption == "Target range" or reading_caption.ends_with("travel limit"):
                        assert(tile.get_node("Icon").kind == scene.STAT_ICON.Kind.RANGE, skill_name)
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
                if skill_name == "Swipe":
                    assert(tiles[2].tooltip_text == "Dodge hits and effects · Self: 0.17 s")
                    assert("Projectiles pass through" in scene.detail_description.text)
                if skill_name == "Wild Charge":
                    assert(tiles[1].get_node("Icon").kind == scene.STAT_ICON.Kind.ARMOR)
                    assert(tiles[1].tooltip_text == "Self armor: +6 • 6 s")
                if skill_name == "Power Shot":
                    assert(detail_data[0] == ["Buff", "Debuff"])
                    assert(tiles[0].get_node("Icon").kind == scene.STAT_ICON.Kind.STACKS)
                    assert(tiles[0].tooltip_text == "Self prepared arrows: 5 n")
                    assert(tiles[1].get_node("Icon").kind == scene.STAT_ICON.Kind.COOLDOWN)
                    assert(tiles[1].tooltip_text == "Self buff duration: 15 s")
                    assert(not tiles.any(func(tile): return "arrow damage" in tile.tooltip_text))
                if skill_name == "Penance":
                    assert(tiles[5].tooltip_text == "Impact radius: 87 p")
                    assert(tiles[6].tooltip_text == "Max bolt count: 9 n")
                    assert(tiles[7].tooltip_text == "Cast time: 0.8 s")
                    assert(tiles[8].tooltip_text == "Max channel: 3.2 s")
                if skill_name == "Blizzard":
                    assert(not detail_data[2].any(func(row): return " count" in row[3]))
                if skill_name == "Berserker":
                    assert(tiles.any(func(tile): return tile.tooltip_text == "Cast time: 2 s"), "Berserker cast tooltip shows two seconds")
                var active_cooldown: String = expected_active_cooldowns.get(skill_name, "")
                if not active_cooldown.is_empty() and not tiles.any(func(tile): return tile.tooltip_text == active_cooldown):
                    push_error("%s compact readings must show %s" % [skill_name, active_cooldown])
                    quit(1)
                    return
                assert(not scene.detail_name.get_rect().intersects(scene.details_button.get_rect()), skill_name)
                assert(not scene.detail_categories.get_rect().intersects(scene.details_button.get_rect()), skill_name)
                assert(scene.detail_card.get_rect().size.x >= scene.details_button.get_rect().end.x, skill_name)
                if bounds.size.x == 1280:
                    scene.details_button.pressed.emit()
                    assert(scene.popup_kind == "skill_details" and scene.popup_layer.visible, skill_name)
                    assert(scene.skill_popup_title.text == skill_name, skill_name)
                    assert(scene.skill_popup_rows.get_child_count() == tiles.size(), skill_name)
                    await process_frame
                    if not active_cooldown.is_empty() and not scene.skill_popup_rows.get_children().any(func(row): return row.tooltip_text == active_cooldown):
                        push_error("%s Details must show %s" % [skill_name, active_cooldown])
                        quit(1)
                        return
                    for i in range(tiles.size()):
                        var row: HBoxContainer = scene.skill_popup_rows.get_child(i)
                        var caption: Label = row.get_node("Caption")
                        assert(caption.get_line_count() == 1 and row.get_node("Value").get_line_count() == 1, skill_name)
                        assert(row.get_combined_minimum_size().x <= scene.skill_popup_scroll.size.x, skill_name)
                        assert(row.get_node("Value").text == detail_data[2][i][3], skill_name)
                        assert(row.tooltip_text == tiles[i].get_node("Value").accessibility_name, skill_name)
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
                if skill_name in ["Shadowstep", "Mutilate"] and "Grounded only." not in description.text:
                    push_error("%s must show its grounded requirement" % skill_name)
                    quit(1)
                    return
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
