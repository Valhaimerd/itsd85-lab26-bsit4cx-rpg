extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
func center_top(image: Image, frame: int) -> float:
    var weighted := 0.0
    var total := 0.0
    for y in range(8, 19):
        for x in range(64):
            var a := image.get_pixel(frame * 64 + x, y).a
            weighted += x * a
            total += a
    return weighted / total
func bottom(image: Image, frame: int) -> int:
    var result := -1
    for y in range(64):
        for x in range(64):
            if image.get_pixel(frame * 64 + x, y).a >= 0.5:
                result = maxi(result, y)
    return result
func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await create_timer(0.3).timeout
    var paths := ["RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_APPEARANCE.png", "RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_WAVING.png", "RENDERED_PALADIN_MACESHIELD_BATTLEBANNER_DISAPPEARANCE.png"]
    var images: Array[Image] = []
    for path in paths:
        images.append((load("res://assets/characters/paladin/skills/" + path) as Texture2D).get_image())
    var centers := [center_top(images[0], 7), center_top(images[1], 0), center_top(images[2], 0)]
    var bottoms := [bottom(images[0], 7), bottom(images[1], 0), bottom(images[2], 0)]
    for direction in [-1, 1]:
        scene.facing = direction
        scene._start_banner()
        scene.banner_fx.play("banner_appear")
        scene.banner_fx.pause()
        scene.banner_fx.frame = 7
        scene._update_banner_placement()
        var appearance_position: Vector2 = scene.banner_fx.position
        scene.banner_fx.play("banner_loop")
        scene.banner_fx.pause()
        scene.banner_fx.frame = 0
        scene._update_banner_placement()
        var loop_position: Vector2 = scene.banner_fx.position
        scene.banner_remaining = 0.0
        scene._end_banner()
        var fade: AnimatedSprite2D = scene.body.get_child(scene.body.get_child_count() - 1)
        var x0: float = appearance_position.x + direction * (centers[0] - 32.0) * 2.0
        var x1: float = loop_position.x + direction * (centers[1] - 32.0) * 2.0
        var x2: float = fade.position.x + direction * (centers[2] - 32.0) * 2.0
        var y0: float = appearance_position.y + (bottoms[0] - 32.0) * 2.0
        var y1: float = loop_position.y + (bottoms[1] - 32.0) * 2.0
        var y2: float = fade.position.y + (bottoms[2] - 32.0) * 2.0
        check(absf(x0 - x1) < 1.0 and absf(x2 - x1) < 1.0, "Banner crossbar must align across appearance, loop and fade for both facings")
        check(y0 == y1 and y1 == y2, "Banner pole bases must align vertically at transition endpoints")
        await process_frame
    print("PALADIN_BANNER_REGISTRATION failures: ", failures)
    quit(1 if failures else 0)
