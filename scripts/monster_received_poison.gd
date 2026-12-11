extends Node

# x is time remaining, y is time to the next damage tick.
var stacks: Array[Vector2] = []
var remaining: float:
    get:
        var longest := 0.0
        for stack in stacks:
            longest = maxf(longest, stack.x)
        return longest
var emission := 0.0

static func apply_to(actor: Node, duration: float) -> void:
    if duration <= 0.0 or not actor.alive: return
    var status = actor.get_node_or_null("MonsterPoisonStatus")
    if status and status.is_queued_for_deletion():
        actor.remove_child(status)
        status = null
    if not status:
        status = load("res://scripts/monster_received_poison.gd").new()
        status.name = "MonsterPoisonStatus"
        actor.add_child(status)
    status.stacks.append(Vector2(duration, 1.0))

func _physics_process(delta: float) -> void:
    var actor = get_parent()
    if not is_instance_valid(actor) or not actor.alive:
        queue_free()
        return
    for index in range(stacks.size() - 1, -1, -1):
        var stack := stacks[index]
        stack.y -= minf(delta, stack.x)
        stack.x -= delta
        while stack.y <= 0.0001 and actor.alive:
            stack.y += 1.0
            actor.receive_ongoing_test_damage(1.0)
        if not actor.alive:
            queue_free()
            return
        if stack.x <= 0.0001:
            stacks.remove_at(index)
        else:
            stacks[index] = stack
    if stacks.is_empty():
        queue_free()
        return
    emission -= delta
    if emission <= 0.0:
        emission += 0.35
        _emit_skull(actor)

func _emit_skull(actor: Node2D) -> void:
    var texture := load("res://assets/characters/rogue/skills/RENDERED_ROGUE_DUALDAGGERS_COATEDBLADES_POISON_SKULL.png") as Texture2D
    if not texture: return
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
    actor.add_child(fx)
    fx.animation_finished.connect(fx.queue_free)
    fx.play()
