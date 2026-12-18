extends SceneTree

const QA := preload("res://scenes/qa/characters/ClassSkillQA.tscn")
const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MONSTERS := preload("res://scripts/game_terrain_monsters.gd")
const SCENARIOS := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var arena := QA.instantiate()
    arena.initial_class = 6
    root.add_child(arena)
    current_scene = arena
    var frost: Node2D = arena.active
    var target := frost.get_node("UpperPlatformEnemy") as Node2D
    frost.body.global_position = target.global_position + Vector2(80, -1)
    await create_timer(0.2).timeout
    Input.action_press("qa_skill_1")
    await create_timer(0.9).timeout
    Input.action_release("qa_skill_1")
    await create_timer(0.12).timeout
    await check_transition(frost, target, find_effect(target, &"frozen_appearance"), "Skill QA", true)
    arena.queue_free()
    await process_frame

    var stage := STAGE.instantiate()
    root.add_child(stage)
    current_scene = stage
    stage.activate_character(6)
    var manager := MONSTERS.new()
    manager.stage_world = stage
    stage.add_child(manager)
    manager.spawn(0, stage.player, false, Vector2(1152, 1279), false, SCENARIOS.get_rules(0))
    manager._finish_appearance()
    var enemy: Node2D = manager.monster_owner
    stage.player.set_physics_process(false)
    enemy.set_physics_process(false)
    stage.player._apply_freeze(enemy, 2.0)
    await check_transition(stage.player, enemy, enemy.statuses.visuals.get("freeze"), "Stage 1", false)
    stage.player._apply_freeze(enemy, 2.0)
    enemy.statuses.clear_all()
    await process_frame
    check(find_effect(enemy, &"frozen_appearance") == null and find_effect(stage.player, &"frozen_crumble") == null,
        "Reset should remove the Frozen effect without spawning expiry particles")
    enemy.statuses.immunities["freeze"] = true
    stage.player._apply_freeze(enemy, 2.0)
    check(find_effect(enemy, &"frozen_appearance") == null, "An immune recipient should show no Frozen spikes")
    stage.queue_free()
    await process_frame
    print("FROST_FROZEN_LIFECYCLE failures: ", failures)
    quit(1 if failures else 0)

func check_transition(caster: Node2D, target: Node2D, appearance: AnimatedSprite2D, label: String, capture: bool) -> void:
    check(is_instance_valid(appearance), label + " should show Frozen appearance")
    if not is_instance_valid(appearance):
        return
    var first_bounds := visible_bounds(appearance, 0)
    check(is_equal_approx(first_bounds.end.y, target.global_position.y), label + " appearance base should touch the recipient's feet")
    if capture:
        await capture_frame("frozen-appearance")
    await create_timer(0.83).timeout
    check(is_instance_valid(appearance) and not appearance.is_playing(), label + " should hold the intact final pose")
    var held_bounds := visible_bounds(appearance, appearance.frame)
    check(first_bounds.is_equal_approx(held_bounds), label + " initial and held footprints should match")
    if capture:
        await capture_frame("frozen-hold")

    if target is CharacterBody2D:
        target.statuses._physics_process(2.0)
    else:
        caster._advance_frost_status(2.0)
    var crumble := find_effect(caster, &"frozen_crumble")
    check(is_instance_valid(crumble), label + " should play Frozen crumble on natural expiry")
    if not is_instance_valid(crumble):
        return
    var crumble_bounds := visible_bounds(crumble, 0)
    check(held_bounds.is_equal_approx(crumble_bounds), label + " held and crumble footprints differ: %s → %s" % [held_bounds, crumble_bounds])
    if capture:
        await capture_frame("frozen-crumble")
    await create_timer(0.84).timeout
    check(not is_instance_valid(appearance) and not is_instance_valid(crumble), label + " should clean up both Frozen effects")

func visible_bounds(sprite: AnimatedSprite2D, frame: int) -> Rect2:
    var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, frame) as AtlasTexture
    var image := texture.atlas.get_image().get_region(texture.region)
    var top_left := image.get_size()
    var bottom_right := Vector2i.ZERO
    for y in range(image.get_height()):
        for x in range(image.get_width()):
            if image.get_pixel(x, y).a >= 0.5:
                top_left = top_left.min(Vector2i(x, y))
                bottom_right = bottom_right.max(Vector2i(x + 1, y + 1))
    var frame_origin := Vector2(image.get_size()) * -0.5 + sprite.offset
    var first := sprite.to_global(frame_origin + Vector2(top_left))
    var last := sprite.to_global(frame_origin + Vector2(bottom_right))
    return Rect2(first, last - first)

func find_effect(owner: Node, action: StringName) -> AnimatedSprite2D:
    for child in owner.get_children():
        if child is AnimatedSprite2D and child.animation == action:
            return child
    return null

func capture_frame(label: String) -> void:
    var destination := OS.get_environment("FROZEN_CAPTURE_DIR")
    if destination.is_empty():
        return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(destination.path_join(label + ".png"))

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)
