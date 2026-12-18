extends SceneTree

const PROGRESS := preload("res://scripts/solo_stage_progress.gd")
const BIOMES = preload("res://scripts/biome_catalog.gd")
const STAGE_DETAILS = preload("res://scripts/stages/ancient_forest/map_details_data.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.get_node("UISound").name = "UnusedUISound"
    root.size = Vector2i(1584, 720)
    var packed := load("res://scenes/ui/map_selection/MapSelectionPreview.tscn") as PackedScene
    if packed == null:
        push_error("Map selection preview scene missing")
        quit(1)
        return
    var progress_path := "user://map-selection-test-%d.cfg" % OS.get_process_id()
    var screen := packed.instantiate()
    screen.progress_path = progress_path
    root.add_child(screen)
    await process_frame
    assert(screen.page == "selection")
    var selector := screen.content.find_child("ForestSelector", true, false) as Control
    assert(selector != null, "Missing Forest selector")
    var scroll := screen.content.get_node("BiomeScroll") as ScrollContainer
    var back_button := screen.content.get_node("Back") as Button
    var down := screen.content.get_node("NextBiomeIndicator") as TextureRect
    var up := screen.content.get_node("PreviousBiomeIndicator") as TextureRect
    var scrollbar := scroll.get_v_scroll_bar()
    var map_rail := scrollbar.get_theme_stylebox("scroll") as StyleBoxTexture
    var map_thumb := scrollbar.get_theme_stylebox("grabber") as StyleBoxTexture
    assert(is_equal_approx(back_button.get_global_rect().position.x, scroll.get_global_rect().position.x))
    assert(down.visible and not up.visible)
    assert(down.mouse_filter == Control.MOUSE_FILTER_IGNORE and up.mouse_filter == Control.MOUSE_FILTER_IGNORE)
    assert(screen.content.find_children("*", "Button", true, false).size() == 2)
    var progression := selector.get_node("ProgressionArrow") as TextureRect
    assert(progression.texture.resource_path.ends_with("/RENDERED_MAP_DIRECTION_TRIANGLE_V1.png"))
    var back_icon := back_button.icon
    var left_triangle := progression.texture.get_image().duplicate() as Image
    left_triangle.flip_x()
    assert(back_icon.get_image().get_data() == left_triangle.get_data())
    var back_frame := back_button.get_theme_stylebox("normal") as StyleBoxTexture
    assert(back_frame.texture.get_height() < screen.button_skin.texture.get_height())
    var indicator := progression.texture.get_image().duplicate() as Image
    indicator.rotate_90(CLOCKWISE)
    assert(down.texture.get_image().get_data() == indicator.get_data())
    indicator.rotate_180()
    assert(up.texture.get_image().get_data() == indicator.get_data())

    var active_card := selector.get_node("AncientForestCard") as Panel
    var border := active_card.get_theme_stylebox("panel") as StyleBoxTexture
    for stage in range(2, 7):
        var placeholder := scroll.find_child("Stage%dCard" % stage, true, false) as Panel
        assert(placeholder != null and placeholder.size == active_card.size)
        assert(placeholder.get_theme_stylebox("panel") == border)
        assert(placeholder.find_children("*", "Button", true, false).is_empty())
    assert(active_card.size == Vector2(512, 370))
    var stage_preview := active_card.get_node("StagePreview") as TextureRect
    var stage_title := active_card.get_node("StageTitle") as Label
    assert(stage_preview.get_rect() == Rect2(Vector2(5, 5), active_card.size - Vector2(10, 10)))
    assert(stage_preview.get_rect().encloses(stage_title.get_rect()))
    assert(stage_title.text == "Ancient Forest" and active_card.find_children("*", "Label", false, false).size() == 1)
    assert(selector.get_node("Stage2Card/StageTitle").text == "Stage 2")
    assert(selector.get_node("Stage2Card/StageStatus").text == "Planned")

    var stage_button := selector.find_child("AncientForest", true, false) as Button
    stage_button.grab_focus()
    scroll.scroll_vertical = 536
    assert(up.visible and down.visible and stage_button.focus_mode == Control.FOCUS_NONE)
    assert(root.gui_get_focus_owner() == scrollbar)
    scroll.scroll_vertical = roundi(scrollbar.max_value - scrollbar.page)
    assert(up.visible and not down.visible)
    scroll.scroll_vertical = 0
    assert(not up.visible and down.visible and stage_button.focus_mode == Control.FOCUS_ALL)

    var step := InputEventAction.new()
    step.action = "ui_down"
    step.pressed = true
    root.push_input(step, true)
    assert(scroll.scroll_vertical > 0, "Focused scrollbar must support the keyboard")
    step.pressed = false
    root.push_input(step, true)
    scroll.scroll_vertical = 0
    var wheel := InputEventMouseButton.new()
    wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
    wheel.position = scroll.get_global_rect().get_center()
    wheel.pressed = true
    root.push_input(wheel, true)
    assert(scroll.scroll_vertical == 0, "Wheel input should ease into motion")
    assert(screen.wheel_tween != null)
    await screen.wheel_tween.finished
    assert(scroll.scroll_vertical == 96)
    wheel.pressed = false
    root.push_input(wheel, true)
    scroll.scroll_vertical = 0
    await process_frame
    await process_frame
    assert(selector.find_child("ClearedBadge", true, false) == null)
    var view := root.get_visible_rect().size
    var safe := Rect2(48, 14, view.x - 103.0, view.y - 31.0)
    screen._apply_layout(safe, view)
    var card := screen.find_child("AncientForest", true, false) as Button
    assert(card != null and safe.encloses(card.get_global_rect()))
    assert(safe.encloses(selector.get_global_rect()))
    assert(safe.encloses(back_button.get_global_rect()))
    assert(safe.encloses(down.get_global_rect()))
    card.pressed.emit()
    assert(screen.page == "details")
    await check_scenario_unlocks(screen, progress_path)
    screen._apply_layout(safe, view)
    var details := screen.content.get_node("MapDetailsCard") as Control
    assert(screen.content.get_child_count() == 1)
    assert(details.has_node("Back") and details.has_node("Select"))
    var details_back := details.get_node("Back") as Button
    var details_back_frame := details_back.get_theme_stylebox("normal") as StyleBoxTexture
    assert(details_back.icon == back_icon and details_back_frame.texture == back_frame.texture)
    assert(Rect2(Vector2.ZERO, screen.content.size).encloses(details.get_rect()))
    assert(details.position.y <= 16.0 and screen.content.size.y - details.get_rect().end.y <= 16.0)
    assert((details.get_node("WaveCount") as Label).text == "8 waves")
    assert(not details.get_node("StageDescription").text.contains("defeat"))
    var sections: Array[Panel] = [
        details.get_node("MapPreview"),
        details.get_node("Monsters"),
        details.get_node("Boss"),
    ]
    for section in sections:
        assert(section.size.is_equal_approx(sections[0].size), "Map Details cards must share one size")
        assert(section.get_theme_stylebox("panel") == sections[0].get_theme_stylebox("panel"))
        for child in section.get_children():
            if child is Control:
                assert(Rect2(Vector2.ZERO, section.size).encloses(child.get_rect()))
    for i in range(1, sections.size()):
        var previous_rect := sections[i - 1].get_rect()
        var current := sections[i].get_rect()
        assert(is_equal_approx(current.position.x - previous_rect.end.x, 12.0))
        assert(current.position.y == previous_rect.position.y)
    for child in details.get_children():
        if child is Control:
            assert(Rect2(Vector2.ZERO, details.size).encloses(child.get_rect()))
    for label in sections[2].find_children("*", "Label", true, false):
        assert(not label.text.begins_with("Wave "))
    var difficulty := details.get_node("DifficultySlider") as HSlider
    assert(difficulty.min_value == 0 and difficulty.max_value == 2 and difficulty.step < 1)
    assert(details.get_node("DifficultyCaption").text == "Scenario")
    for tier_name in ["Dim", "Dark", "Pitch Black"]:
        var tier := details.get_node(tier_name.replace(" ", "")) as Button
        assert(tier.text.is_empty() and tier.icon.get_size() == Vector2(24, 24))
        var suffix: String = tier_name.to_upper().replace(" ", "_") + "_ICON_V1.png"
        assert(tier.icon.resource_path.ends_with(suffix))
        assert(tier.tooltip_text == "View %s scenario details." % tier_name)
        assert(tier.accessibility_name == tier.tooltip_text)
    var rail := details.get_node("DifficultyRail").get_theme_stylebox("panel") as StyleBoxTexture
    assert(rail.texture.resource_path.ends_with("RENDERED_MAP_DIFFICULTY_RAIL_V1.png"))
    assert(rail.get_texture_margin(SIDE_LEFT) > 0.0 and rail.get_texture_margin(SIDE_RIGHT) > 0.0)
    var thumb := difficulty.get_theme_icon("grabber")
    assert(thumb.resource_path.ends_with("RENDERED_MAP_DIFFICULTY_THUMB_V1.png"))
    assert(thumb.get_size() == Vector2(28, 28))
    await check_difficulty_drag(difficulty)
    check_scenario_popup(screen, details.get_node("PitchBlack"), 2)
    assert(screen.difficulty_tier == 1)
    screen._snap_difficulty(2)
    await settle_difficulty(difficulty, 2.0)
    assert(details.get_node("PitchBlack").get_theme_stylebox("normal") == screen.difficulty_selected_style)
    assert(details.get_node("WaveCount").text == "15 waves")
    screen._snap_difficulty(0)
    await settle_difficulty(difficulty, 0.0)
    var roster := sections[1].find_children("*", "Button", true, false)
    assert(roster.size() == 5)
    var expected_stats := ["35 HP", "50 HP", "25 HP", "30 HP", "25 HP", "600 HP"]
    var sample_stats := VBoxContainer.new()
    screen._monster_details_stats(sample_stats, {"hp": 50, "speed": 110.5, "attack": "Sweep", "cooldown": "3 s"})
    var fractional_speed: Label = sample_stats.get_child(2).get_node("Value")
    assert(fractional_speed.text == "110.5" and fractional_speed.accessibility_name == "Move speed: 110.5")
    sample_stats.free()
    var portraits := roster.duplicate()
    portraits.append(sections[2].get_node("Leshen"))
    for index in range(portraits.size()):
        var portrait = portraits[index]
        var frame := portrait.get_node("PortraitFrame") as Panel
        assert(frame.size.x == frame.size.y and frame.get_theme_stylebox("panel") == border)
        assert(frame.mouse_filter == Control.MOUSE_FILTER_IGNORE)
        portrait.grab_focus()
        portrait.pressed.emit()
        var modal := screen.canvas.get_node("MonsterDetailsOverlay") as Control
        assert(modal.get_node("Backdrop").material is ShaderMaterial)
        assert(modal.find_child("Preview", true, false) is TextureRect)
        var sheet := modal.get_node("MonsterDetails") as Panel
        var stats := sheet.find_child("Stats", true, false) as VBoxContainer
        assert(stats != null, "Combat stats require four distinct icon rows")
        await process_frame
        await process_frame
        var rows := stats.find_children("*", "HBoxContainer", false, false)
        assert(rows.size() == 4)
        assert(rows[0].get_node("Value").text == expected_stats[index])
        var speed: Label = rows[1].get_node("Value")
        assert(speed.text.is_valid_int() and speed.accessibility_name == "Move speed: " + speed.text)
        for row in rows:
            assert(row.get_child_count() == 2, "Combat stat rows show only an icon and a value")
            assert(row.has_node("Icon"))
            var value := row.get_node("Value") as Label
            assert(value.get_line_height() * value.get_line_count() <= value.size.y + 1.0)
            assert(sheet.get_global_rect().encloses(value.get_global_rect()))
        if index == portraits.size() - 1:
            assert(not stats.has_node("Mechanics"), "Leshen's sheet omits phase and immunity notes")
            var attacks := rows[2].get_node("Value") as Label
            var cooldowns := rows[3].get_node("Value") as Label
            assert(attacks.text == "Claw · 14\nThorn Throw · 10\nRoot Eruption · 20")
            assert(cooldowns.text == "Claw · 3 s\nThorn Throw · 5 s\nRoot Eruption · 12 s\nCharge · 14 s")
            assert(attacks.get_line_count() == 3 and cooldowns.get_line_count() == 4)
            var boss_information := sheet.get_node("MonsterInformation") as ScrollContainer
            assert(not boss_information.get_v_scroll_bar().visible, "Leshen's standard profile should fit without scrolling")
        var lore := sheet.find_child("Lore", true, false) as Label
        assert(not lore.text.is_empty())
        assert(sheet.get_global_rect().encloses(lore.get_global_rect()))
        assert(not lore.get_global_rect().intersects(stats.get_global_rect()))
        assert(difficulty.focus_mode == Control.FOCUS_NONE)
        var close := modal.get_node("MonsterDetails/CloseMonsterDetails") as Button
        assert(root.gui_get_focus_owner() == close and close.text == "X")
        var escape := InputEventAction.new()
        escape.action = "ui_cancel"
        escape.pressed = true
        root.push_input(escape, true)
        assert(not screen.canvas.has_node("MonsterDetailsOverlay"))
        assert(root.gui_get_focus_owner() == portrait)
        assert(difficulty.value == 0 and difficulty.focus_mode == Control.FOCUS_ALL)
    var first_portrait := roster[0] as Button
    first_portrait.pressed.emit()
    var overlay := screen.canvas.get_node("MonsterDetailsOverlay") as Control
    var outside := InputEventMouseButton.new()
    outside.button_index = MOUSE_BUTTON_LEFT
    outside.pressed = true
    outside.position = overlay.get_global_rect().position + Vector2(5, 5)
    root.push_input(outside, true)
    assert(not screen.canvas.has_node("MonsterDetailsOverlay"))
    assert(root.gui_get_focus_owner() == first_portrait)
    screen._snap_difficulty(2)
    await settle_difficulty(difficulty, 2.0)
    screen._snap_difficulty(1)
    assert(screen.difficulty_tier == 1 and difficulty.value > 1.0, "Tier selection should ease the thumb to the stop")
    await settle_difficulty(difficulty, 1.0)
    difficulty.grab_focus()
    var right := InputEventAction.new()
    right.action = "ui_right"
    right.pressed = true
    root.push_input(right, true)
    await settle_difficulty(difficulty, 2.0)
    var difficulty_wheel := InputEventMouseButton.new()
    difficulty_wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
    difficulty_wheel.position = difficulty.get_global_rect().get_center()
    difficulty_wheel.pressed = true
    root.push_input(difficulty_wheel, true)
    await settle_difficulty(difficulty, 1.0)
    for viewport in [Vector2(640, 360), Vector2(1200, 1600), Vector2(3200, 900)]:
        var inset := Rect2(Vector2(17, 13), viewport - Vector2(39, 29))
        screen._apply_layout(inset, viewport)
        assert(screen.content.size.x <= 1584.01 and screen.content.size.y <= 864.01)
        assert(inset.grow(0.01).encloses(details.get_global_rect()))
        assert(not details.get_node("Back").get_global_rect().intersects(difficulty.get_global_rect()))
        assert(not details.get_node("Select").get_global_rect().intersects(difficulty.get_global_rect()))
        for section in sections:
            assert(details.get_global_rect().encloses(section.get_global_rect()))
    screen._apply_layout(safe, view)
    var selected := []
    screen.map_selected.connect(func(id: String, tier: int): selected.append([id, tier]))
    var select := screen.find_child("Select", true, false) as Button
    assert(select != null)
    select.pressed.emit()
    assert(selected == [["ancient_forest", 1]])
    var back := screen.find_child("Back", true, false) as Button
    assert(back != null)
    back.pressed.emit()
    assert(screen.page == "selection")
    var returned := screen.find_child("AncientForest", true, false) as Button
    assert(root.gui_get_focus_owner() == returned, "Back should restore stage focus")
    var future := BIOMES.describe(BIOMES.get_entry(BIOMES.DEFAULT_ID))
    future.erase("details")
    future.erase("scenarios")
    future.title = "The Heart of the Forest"
    future.wave_count = 1
    future.monsters = STAGE_DETAILS.forest_roster([range(10)])
    var balance := [
        [35, 120, 8, 3], [60, 90, 10, 3], [50, 110, 10, 3], [30, 80, 6, 6],
        [25, 95, 8, 5], [25, 150, 9, 8], [180, 80, 22, 3], [140, 85, 18, 1],
        [160, 85, 14, 3], [25, 160, 6, 1],
    ]
    for index in range(balance.size()):
        var profile: Dictionary = future.monsters[index]
        var expected: Array = balance[index]
        assert(profile.hp == expected[0] and profile.speed == expected[1])
        assert(profile.attack.ends_with(" · %d" % expected[2]))
        assert(profile.cooldown == "%d s" % expected[3])
    future.monsters[0].lore = ("The forest tracker crosses the old paths. ").repeat(20)
    screen.show_details(future)
    await process_frame
    await process_frame
    var future_details := screen.content.get_node("MapDetailsCard") as Control
    var future_roster := future_details.get_node("Monsters/MonsterRoster") as ScrollContainer
    assert(future_details.get_node("WaveCount").text == "1 wave")
    assert(not future_details.has_node("DifficultySlider"), "Maps need their own scenario data")
    assert(future_roster.find_children("*", "Button", true, false).size() == 10)
    var roster_bar := future_roster.get_v_scroll_bar()
    assert(roster_bar.max_value > roster_bar.page, "Expanded rosters must scroll")
    var roster_rail := roster_bar.get_theme_stylebox("scroll") as StyleBoxTexture
    var roster_thumb := roster_bar.get_theme_stylebox("grabber") as StyleBoxTexture
    assert(roster_rail != null and roster_rail.texture == map_rail.texture, "Roster rail must reuse the map scrollbar art")
    assert(roster_thumb != null and roster_thumb.texture == map_thumb.texture, "Roster thumb must reuse the map scrollbar art")
    roster_bar.grab_focus()
    step.pressed = true
    root.push_input(step, true)
    assert(future_roster.scroll_vertical > 0, "The roster scrollbar must support keyboard scrolling")
    step.pressed = false
    root.push_input(step, true)
    future_roster.scroll_vertical = 0
    future_roster.find_child("Wolf", true, false).pressed.emit()
    await process_frame
    await process_frame
    var information := screen.canvas.find_child("MonsterInformation", true, false) as ScrollContainer
    var story_scroll := information.get_v_scroll_bar()
    assert(story_scroll.max_value > story_scroll.page, "Long lore must scroll without expanding the popup")
    assert(not information.get_h_scroll_bar().visible)
    information.scroll_vertical = roundi(story_scroll.max_value - story_scroll.page)
    await process_frame
    var long_lore := information.find_child("Lore", true, false) as Label
    assert(long_lore.get_global_rect().end.y <= information.get_global_rect().end.y + 1.0)
    screen._close_detail_popup()
    screen.show_selection()
    assert(PROGRESS.record_ancient_forest_clear(progress_path) == OK)
    var cleared := packed.instantiate()
    cleared.progress_path = progress_path
    root.add_child(cleared)
    await process_frame
    assert(cleared.find_child("ClearedBadge", true, false).text == "Cleared")
    var second := cleared.find_child("Stage2Card", true, false)
    assert(second.get_node("StageTitle").text == "Stage 2")
    assert(second.get_node("StageStatus").text == "Planned")
    assert(cleared.content.find_child("ForestSelector", true, false).find_children("*", "Button", true, false).size() == 1)
    assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(progress_path)) == OK)
    cleared.free()
    screen.free()
    print("Map selection navigation and progress states passed")
    quit(0)

func check_scenario_unlocks(screen: Control, progress_path: String) -> void:
    var dim_names := ["Wolf", "Treant", "Goblin", "GiantSpider", "MushroomFolk"]
    var names := [
        dim_names,
        dim_names + ["Boar", "Wisp"],
        ["Goblin", "Treant", "GiantSpider", "Wolf", "MushroomFolk", "Boar", "Wisp", "Golem", "Troll", "MossMonster"],
    ]
    var attacks := [
        "Claw · 14\nThorn Throw · 10\nRoot Eruption · 20",
        "Claw · 17\nThorn Throw · 12\nRoot Eruption · 24",
        "Claw · 20\nThorn Throw · 14\nRoot Eruption · 28",
    ]
    for tier in range(3):
        var details := screen.find_child("MapDetailsCard", true, false) as Control
        var slider := details.get_node("DifficultySlider") as HSlider
        assert(slider.value == 0)
        for higher in range(tier + 1, 3):
            var locked := details.get_node(["Dim", "Dark", "PitchBlack"][higher]) as Button
            var requirement := "Clear %s to unlock." % ["Dim", "Dark"][higher - 1]
            assert(locked.disabled and locked.focus_mode == Control.FOCUS_NONE and locked.has_node("LockedMarker"))
            assert(locked.tooltip_text.contains(requirement))
            click_scenario_stop(locked)
            locked.pressed.emit()
            assert(not screen.canvas.has_node("ScenarioDetailsOverlay"))
            assert(slider.value == 0 and screen.difficulty_tier == 0)
        check_scenario_popup(screen, details.get_node(["Dim", "Dark", "PitchBlack"][tier]), tier)
        if tier < 2:
            var rail := slider.get_global_rect()
            var click := InputEventMouseButton.new()
            click.button_index = MOUSE_BUTTON_LEFT
            click.position = Vector2(rail.end.x - 5.0, rail.get_center().y)
            click.pressed = true
            root.push_input(click, true)
            click.pressed = false
            root.push_input(click, true)
            assert(slider.value == 0 and screen.difficulty_tier == 0, "Clicking the rail at a locked stop must keep the current tier")
            click.position.x = rail.position.x + 14.0
            click.pressed = true
            root.push_input(click, true)
            var drag := InputEventMouseMotion.new()
            drag.button_mask = MOUSE_BUTTON_MASK_LEFT
            drag.position = Vector2(rail.end.x - 5.0, rail.get_center().y)
            drag.relative = drag.position - click.position
            root.push_input(drag, true)
            click.pressed = false
            click.position = drag.position
            root.push_input(click, true)
            await settle_difficulty(slider, float(tier))
            assert(screen.difficulty_tier == tier, "A drag that reaches locked stops must stay within the available range")
        slider.grab_focus()
        var right := InputEventAction.new()
        right.action = "ui_right"
        right.pressed = true
        for attempt in range(3): root.push_input(right, true)
        await settle_difficulty(slider, float(tier))
        slider.value = 2.0
        assert(slider.value == tier and screen.difficulty_tier == tier)
        assert(details.get_node("WaveCount").text == "%d waves" % [8, 12, 15][tier])
        var roster := details.get_node("Monsters/MonsterRoster").find_children("*", "Button", true, false)
        assert(roster.map(func(button): return String(button.name)) == names[tier])
        if tier == 2:
            await process_frame
            await process_frame
            var roster_scroll := details.get_node("Monsters/MonsterRoster") as ScrollContainer
            var scrollbar := roster_scroll.get_v_scroll_bar()
            assert(scrollbar.max_value > scrollbar.page)
            roster_scroll.scroll_vertical = roundi(scrollbar.max_value - scrollbar.page)
            await process_frame
            var moss := roster_scroll.find_child("MossMonster", true, false)
            var caption := moss.find_children("*", "Label", false, false)[0] as Label
            assert(roster_scroll.get_global_rect().grow(1.0).encloses(caption.get_global_rect()),
                "The roster scrollbar must reveal the full last caption")
            var updated_hp := {"Wisp": "25 HP", "Golem": "180 HP", "Troll": "140 HP", "MossMonster": "160 HP"}
            for monster: String in updated_hp:
                roster_scroll.find_child(monster, true, false).pressed.emit()
                var monster_stats := screen.canvas.find_child("Stats", true, false) as VBoxContainer
                var health_row := monster_stats.find_children("*", "HBoxContainer", false, false)[0]
                assert(health_row.get_node("Value").text == updated_hp[monster], "%s preview has outdated HP" % monster)
                if monster == "Wisp":
                    var mechanics := monster_stats.get_node_or_null("Mechanics") as Label
                    assert(mechanics != null and mechanics.text == "Projectile speed · 691.2 units/s",
                        "Wisp's preview must show its current projectile speed")
                screen._close_detail_popup()
        details.get_node("Boss/Leshen").pressed.emit()
        var stats := screen.canvas.find_child("Stats", true, false) as VBoxContainer
        var rows := stats.find_children("*", "HBoxContainer", false, false)
        assert(rows[0].get_node("Value").text == "%d HP" % (600 + 200 * tier))
        assert(rows[2].get_node("Value").text == attacks[tier])
        screen._close_detail_popup()
        if tier < 2:
            assert(PROGRESS.record_ancient_forest_clear(progress_path, tier) == OK)
        screen.show_details()
        await process_frame

func check_scenario_popup(screen: Control, stop: Button, tier: int) -> void:
    var selected: int = screen.difficulty_tier
    var slider: HSlider = screen.difficulty_slider
    var value := slider.value
    click_scenario_stop(stop)
    var sheet := screen.canvas.get_node("ScenarioDetailsOverlay/ScenarioDetails") as Panel
    assert(root.gui_get_focus_owner() == sheet.get_node("CloseScenarioDetails"))
    assert(slider.focus_mode == Control.FOCUS_NONE and slider.value == value and screen.difficulty_tier == selected)
    assert(sheet.get_theme_stylebox("panel") == screen.details_card.get_theme_stylebox("panel"))
    var preview := sheet.find_child("Preview", true, false) as TextureRect
    assert(preview.texture.resource_path.ends_with(["DIM_ICON_V1.png", "DARK_ICON_V1.png", "PITCH_BLACK_ICON_V1.png"][tier]))
    var stats := sheet.find_child("Stats", true, false)
    var rows := stats.find_children("*", "Label", false, false)
    assert(rows.size() == 7, "Scenario effects should show seven rows")
    assert(rows[0].text == "Scenario effects")
    assert(rows[1].text == "%d waves · %d regular enemies" % [[8, 12, 15][tier], [52, 90, 120][tier]])
    assert(rows[2].text == ["5 enemy types", "7 enemy types · Adds Boar, Wisp", "10 enemy types · Adds Golem, Troll, Moss Monster"][tier])
    assert(rows[3].text.contains("%d HP" % [600, 800, 1000][tier]))
    assert(rows[4].text.contains("%d°" % [140, 134, 128][tier]))
    var outside_light := "Dim baseline" if tier == 0 else "%d%% darker than Dim" % [0, 40, 90][tier]
    assert(rows[5].text == "Outside perception · " + outside_light)
    assert(rows[6].text == "Inside perception · Dim lighting")
    var lore := sheet.find_child("Lore", true, false) as Label
    var lore_species := [["treants", "wolves", "goblins"], ["boars", "wisps"], ["golems", "trolls", "moss monsters"]]
    for species: String in lore_species[tier]:
        assert(lore.text.to_lower().contains(species))
    sheet.get_node("CloseScenarioDetails").pressed.emit()
    assert(not screen.canvas.has_node("ScenarioDetailsOverlay"))
    assert(root.gui_get_focus_owner() == stop and slider.focus_mode == Control.FOCUS_ALL)
    assert(slider.value == value and screen.difficulty_tier == selected)

func click_scenario_stop(stop: Button) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = stop.get_global_rect().get_center()
    event.pressed = true
    root.push_input(event, true)
    event.pressed = false
    root.push_input(event, true)

func check_difficulty_drag(slider: HSlider) -> void:
    var track := slider.get_global_rect()
    var pointer := InputEventMouseButton.new()
    pointer.button_index = MOUSE_BUTTON_LEFT
    pointer.pressed = true
    pointer.position = Vector2(lerpf(track.position.x, track.end.x, 0.25), track.get_center().y)
    root.push_input(pointer, true)
    assert(slider.value > 0.2 and slider.value < 0.8, "Dragging must allow fractional progress")
    var motion := InputEventMouseMotion.new()
    motion.button_mask = MOUSE_BUTTON_MASK_LEFT
    motion.position = Vector2(lerpf(track.position.x, track.end.x, 0.66), track.get_center().y)
    motion.relative = motion.position - pointer.position
    root.push_input(motion, true)
    assert(slider.value > 1.1 and slider.value < 1.5, "The thumb should track pointer movement")
    pointer.pressed = false
    pointer.position = motion.position
    root.push_input(pointer, true)
    await settle_difficulty(slider, 1.0)

func settle_difficulty(slider: HSlider, tier: float) -> void:
    for frame in range(30):
        if slider.value == tier:
            return
        await process_frame
    assert(false, "The slider did not settle on tier %s" % tier)
