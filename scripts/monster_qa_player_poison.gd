extends Node

# x is time remaining, y is time to the next damage tick.
var stacks: Array[Vector2] = []
var emission := 0.0

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        stacks.clear()

func apply_poison() -> void:
    if stacks.is_empty():
        emission = 0.0
    stacks.append(Vector2(3.0, 1.0))

func _physics_process(delta: float) -> void:
    var actor = get_parent()
    if actor.mode != "alive":
        stacks.clear()
        return
    for index in range(stacks.size() - 1, -1, -1):
        var stack := stacks[index]
        stack.y -= minf(delta, stack.x)
        stack.x -= delta
        while stack.y <= 0.0001 and actor.mode == "alive":
            stack.y += 1.0
            actor.take_poison_damage(1.0)
        if actor.mode != "alive":
            stacks.clear()
            return
        if stack.x <= 0.0001:
            stacks.remove_at(index)
        else:
            stacks[index] = stack
    if stacks.is_empty():
        return
    emission -= delta
    if emission <= 0.0:
        emission += 0.35
        _emit_skull(actor)

func _emit_skull(actor: Node) -> void:
    var texture := load("res://assets/characters/rogue/skills/RENDERED_ROGUE_DUALDAGGERS_COATEDBLADES_POISON_SKULL.png") as Texture2D
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", 10.0)
    frames.set_animation_loop("default", false)
    for i in range(8):
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(i * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
    var fx := AnimatedSprite2D.new()
    fx.sprite_frames = frames
    fx.scale *= 1.3
    fx.position = Vector2(randf_range(-20, 20), randf_range(-70, -35))
    fx.z_index = 5
    actor.body.add_child(fx)
    fx.animation_finished.connect(fx.queue_free)
    fx.play()
