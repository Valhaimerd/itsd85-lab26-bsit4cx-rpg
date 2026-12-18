extends SceneTree

const ARENA := preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const FORMATION := &"blizzard_mini_formation"
const MIN_OPAQUE := 0.5

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena := ARENA.instantiate()
    arena.initial_class = 6
    root.add_child(arena)
    current_scene = arena
    arena.switch_class(6)
    await create_timer(0.18).timeout
    var frost: Node = arena.active
    Input.action_press("qa_skill_3")
    await create_timer(0.65).timeout
    var miniature: AnimatedSprite2D = frost.frost_fx
    check(is_instance_valid(miniature), "Holding Blizzard must display its miniature")
    if not is_instance_valid(miniature):
        Input.action_release("qa_skill_3")
        finish(arena)
        return
    var frames := miniature.sprite_frames
    var count := frames.get_frame_count(FORMATION)
    var fps := frames.get_animation_speed(FORMATION)
    check(count == 12 and is_equal_approx(fps, 15.0) and not frames.get_animation_loop(FORMATION),
        "Blizzard must play the approved 12-frame formation once at 15 fps")
    check(is_equal_approx(float(count) / fps, frost.FROST_PREP),
        "The formation must finish at the Blizzard hold transition")
    for index in range(count):
        var cell: AtlasTexture = frames.get_frame_texture(FORMATION, index)
        check(cell.region == Rect2(index * 64, 0, 64, 64), "Formation must use the approved frame order")
    var formation: AtlasTexture = frames.get_frame_texture(FORMATION, count - 1)
    var staff_head := Callable(frost, "_staff_head_global")
    var formation_top := top_above_attachment(miniature, formation, first_visible_row(formation), staff_head)
    var hold_tops := await sample_loop(miniature, &"blizzard_mini_hold", staff_head)
    Input.action_release("qa_skill_3")
    check(hold_tops.size() == 9, "Blizzard must play all eight hold frames and its loop seam")
    if not hold_tops.is_empty():
        check(hold_tops.max() - hold_tops.min() <= 1.0,
            "Blizzard miniature bobbed across its hold or loop seam: %s" % [hold_tops])
        check(absf(hold_tops[0] - formation_top) <= 1.0,
            "The Blizzard hold cloud must start at the completed formation's height")

    await physics_frame
    await physics_frame
    check(not frost.storms.is_empty(), "Releasing the held skill must create a world storm")
    if not frost.storms.is_empty():
        var cloud: AnimatedSprite2D = frost.storms.back().cloud
        var anchored := cloud.global_position
        var cloud_tops := await sample_loop(cloud, &"blizzard_cloud_loop")
        check(cloud_tops.size() == 9, "The world cloud must reach a full animation loop")
        check(cloud.global_position.is_equal_approx(anchored), "The world cloud must stay anchored through the loop")
        if not cloud_tops.is_empty():
            check(cloud_tops.max() - cloud_tops.min() <= 1.0, "The world cloud has more than one pixel of silhouette movement")
    finish(arena)

func sample_loop(sprite: AnimatedSprite2D, animation: StringName, attachment := Callable()) -> Array[float]:
    var tops: Array[float] = []
    var previous_frame := -1
    var sheet: Image
    for tick in 240:
        await process_frame
        if not is_instance_valid(sprite):
            return tops
        if sprite.animation != animation or sprite.frame == previous_frame:
            continue
        previous_frame = sprite.frame
        var texture: AtlasTexture = sprite.sprite_frames.get_frame_texture(animation, sprite.frame)
        if sheet == null:
            sheet = texture.atlas.get_image()
        var top := first_visible_row(texture, sheet)
        var height := top_above_attachment(sprite, texture, top, attachment) if attachment.is_valid() else float(top) + sprite.offset.y
        tops.append(height)
        if tops.size() == 9:
            return tops
    return tops

func top_above_attachment(sprite: AnimatedSprite2D, texture: AtlasTexture, top: int, attachment: Callable) -> float:
    var local_top := float(top) - texture.region.size.y / 2.0 + sprite.offset.y
    var anchor: Vector2 = attachment.call()
    return sprite.to_global(Vector2(0, local_top)).y - anchor.y

func first_visible_row(texture: AtlasTexture, sheet: Image = null) -> int:
    if sheet == null:
        sheet = texture.atlas.get_image()
    var region := Rect2i(texture.region)
    for y in region.size.y:
        for x in region.size.x:
            if sheet.get_pixel(region.position.x + x, region.position.y + y).a >= MIN_OPAQUE:
                return y
    return -1

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func finish(arena: Node) -> void:
    arena.queue_free()
    await process_frame
    print("FROST_BLIZZARD_LOOP_ALIGNMENT failures: ", failures)
    quit(1 if failures else 0)
