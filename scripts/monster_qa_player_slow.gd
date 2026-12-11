extends Node
var effects: Dictionary = {}
var visual: AnimatedSprite2D
func apply_slow(key: String, amount: float, duration: float) -> void:
    effects[key] = {"amount": amount, "left": duration}
    if key == "spider_web" and not is_instance_valid(visual):
        var texture := load("res://assets/monsters/forest_qa/effects/giant_spider_web_impact.png") as Texture2D
        var frames := SpriteFrames.new()
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = Rect2(5 * 64, 0, 64, 64)
        frames.add_frame("default", atlas)
        visual = AnimatedSprite2D.new()
        visual.sprite_frames = frames
        visual.modulate.a = 0.65
        visual.position.y = -42
        get_parent().body.add_child(visual)
func multiplier() -> float:
    var strongest := 0.0
    for entry in effects.values(): strongest = maxf(strongest, entry.amount)
    return 1.0 - strongest
func _physics_process(delta: float) -> void:
    for key in effects.keys():
        effects[key].left -= delta
        if effects[key].left <= 0: effects.erase(key)
    if not effects.has("spider_web") and is_instance_valid(visual):
        visual.queue_free()
        visual = null
