extends SceneTree

const ARENA = preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const CATALOG = preload("res://scripts/character_catalog.gd")
const AIM_CASES := [
    [0, 1, [&"aim_pointer"]],
    [1, 0, [&"aim_pointer"]],
    [2, 2, [&"powder_guide"]],
    [2, 3, [&"area_preview", &"target_cursor"]],
    [3, 1, [&"target_cursor", &"range_preview"]],
    [3, 2, [&"target_cursor", &"range_preview"]],
    [4, 3, [&"area_preview"]],
    [5, 0, [&"powder_guide"]],
    [5, 3, [&"target_cursor", &"range_preview"]],
    [6, 1, [&"area_preview"]],
    [6, 3, [&"target_cursor", &"area_preview"]],
    [7, 3, [&"target_cursor", &"area_preview"]],
]

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena := ARENA.instantiate()
    arena.initial_class = AIM_CASES[0][0]
    root.add_child(arena)
    current_scene = arena
    for aim_case in AIM_CASES:
        arena.switch_class(aim_case[0])
        await create_timer(0.15, true, true).timeout
        await check_drag(arena.active, aim_case[1], aim_case[2])
    arena.switch_class(1)
    await create_timer(0.15, true, true).timeout
    await check_rogue_overlap(arena.active)
    arena.switch_class(7)
    await create_timer(0.15, true, true).timeout
    await check_arcane_overlap(arena.active)
    arena.queue_free()
    await process_frame
    print("SKILL_CANCEL_HOVER failures: ", failures)
    quit(1 if failures else 0)

func check_drag(actor: Node, slot: int, guide_names: Array) -> void:
    var hud = actor.get_node("SkillHUD")
    var label: String = "%s slot %d" % [CATALOG.IDS[actor.selected], slot + 1]
    var origin: Vector2 = hud.slots[slot].frame.get_rect().get_center() + hud.right_controls.position
    var cancel: Vector2 = hud._cancel_hit_rect().get_center()
    var aim := origin + Vector2(-18, 6) if actor.selected in [2, 6] and slot == 3 else origin.lerp(cancel, 0.25)
    var pointer := -1 if actor.selected == 2 else 1
    press_pointer(hud, pointer, origin, true)
    move_pointer(hud, pointer, aim)
    await settle()
    check(hud.cancel_control.visible, "%s must show Cancel Skill during its hold" % label)
    check_overlay(hud, -1, label)
    check_guides(actor, guide_names, false, label)
    var aim_input: Vector2 = actor.pointer_aim if actor.selected == 0 else actor.skill_world[slot]

    move_pointer(hud, pointer, cancel)
    await settle()
    check_overlay(hud, slot, label)
    check_guides(actor, guide_names, true, label)
    var hover_input: Vector2 = actor.pointer_aim if actor.selected == 0 else actor.skill_world[slot]
    check(hover_input.is_equal_approx(aim_input), "%s must keep its last aim over Cancel Skill" % label)

    move_pointer(hud, pointer, aim)
    await settle()
    check_overlay(hud, -1, label)
    check_guides(actor, guide_names, false, label)

    move_pointer(hud, pointer, cancel)
    await settle()
    press_pointer(hud, pointer, cancel, false)
    await settle()
    check_overlay(hud, -1, label)
    for guide_name in guide_names:
        check(not actor.get(guide_name).visible, "%s must stop drawing %s after cancellation" % [label, guide_name])

func check_rogue_overlap(actor: Node) -> void:
    var hud = actor.get_node("SkillHUD")
    var swipe: Vector2 = hud.slots[0].frame.get_rect().get_center() + hud.right_controls.position
    var powder: Vector2 = hud.slots[1].frame.get_rect().get_center() + hud.right_controls.position
    var cancel: Vector2 = hud._cancel_hit_rect().get_center()
    press_pointer(hud, 1, swipe, true)
    press_pointer(hud, 2, powder, true)
    move_pointer(hud, 2, powder + Vector2(-70, -35))
    await settle()
    move_pointer(hud, 2, cancel)
    await settle()
    check_overlay(hud, 1, "Rogue simultaneous skill drags")
    check_guides(actor, [&"aim_pointer"], false, "Rogue Swipe still aiming")
    check_guides(actor, [&"powder_guide", &"area_preview"], true, "Rogue Shock Powder hovering")
    hud.cancel_pointer_inputs()
    await settle()
    check_overlay(hud, -1, "Rogue canceled pointer input")
    check(not actor.aim_pointer.visible and not actor.powder_guide.visible and not actor.area_preview.visible,
        "Canceling pointer inputs must clear both held skills' guides")

func check_arcane_overlap(actor: Node) -> void:
    var hud = actor.get_node("SkillHUD")
    var blink: Vector2 = hud.slots[3].frame.get_rect().get_center() + hud.right_controls.position
    var beam: Vector2 = hud.slots[2].frame.get_rect().get_center() + hud.right_controls.position
    var cancel: Vector2 = hud._cancel_hit_rect().get_center()
    press_pointer(hud, 1, blink, true)
    move_pointer(hud, 1, blink + Vector2(-65, 0))
    await settle()
    press_pointer(hud, 2, beam, true)
    move_pointer(hud, 2, beam + Vector2(-60, 0))
    await settle()
    check(actor.blink_aiming and actor.active_slot == 2, "Beam must be held alongside Blink")
    move_pointer(hud, 2, cancel)
    await settle()
    check_overlay(hud, 2, "Arcane Beam hovering while Blink is held")
    check_guides(actor, [&"powder_guide"], true, "Arcane Beam while Blink is held")
    move_pointer(hud, 2, beam + Vector2(-60, 0))
    move_pointer(hud, 1, cancel)
    await settle()
    check_overlay(hud, 3, "Blink hovering while Arcane Beam is held")
    check_guides(actor, [&"powder_guide"], false, "Arcane Beam while Blink is hovering")
    var position_before: Vector2 = actor.body.global_position
    press_pointer(hud, 1, cancel, false)
    await settle()
    check(not actor.blink_aiming and actor.body.global_position.is_equal_approx(position_before) and actor.active_slot == 2,
        "Canceling Blink must leave the held Beam intact and avoid teleporting")
    hud.cancel_pointer_inputs()

func check_overlay(hud, expected_slot: int, label: String) -> void:
    for slot in range(4):
        var overlay: ColorRect = hud.slots[slot].cancel_overlay
        check(overlay.visible == (slot == expected_slot),
            "%s cancel overlay visibility mismatch for slot %d" % [label, slot + 1])

func check_guides(actor: Node, guide_names: Array, red: bool, label: String) -> void:
    for guide_name in guide_names:
        var guide := actor.get(guide_name) as CanvasItem
        check(guide.visible, "%s must show %s while held" % [label, guide_name])
        var tint := guide.self_modulate
        var is_red := tint.r > tint.g and tint.r > tint.b
        check(is_red == red, "%s %s must have the expected cancel-hover color" % [label, guide_name])

func press_pointer(hud, id: int, point: Vector2, pressed: bool) -> void:
    var in_viewport: Vector2 = hud.canvas.get_global_transform() * point
    if id < 0:
        var mouse := InputEventMouseButton.new()
        mouse.button_index = MOUSE_BUTTON_LEFT
        mouse.pressed = pressed
        mouse.position = in_viewport
        root.push_input(mouse, true)
    else:
        var touch := InputEventScreenTouch.new()
        touch.index = id
        touch.pressed = pressed
        touch.position = in_viewport
        root.push_input(touch, true)

func move_pointer(hud, id: int, point: Vector2) -> void:
    var in_viewport: Vector2 = hud.canvas.get_global_transform() * point
    if id < 0:
        var mouse := InputEventMouseMotion.new()
        mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
        mouse.position = in_viewport
        root.push_input(mouse, true)
    else:
        var touch := InputEventScreenDrag.new()
        touch.index = id
        touch.position = in_viewport
        root.push_input(touch, true)

func settle() -> void:
    for frame in range(3):
        await physics_frame
    await process_frame
    await process_frame

func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
