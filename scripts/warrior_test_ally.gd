extends Node2D

const DOWN_PATH := "res://assets/characters/rogue/RENDERED_ROGUE_DUALDAGGERS_DOWNED_LOOP_V2.png"
const REVIVE_PATH := "res://assets/characters/rogue/RENDERED_ROGUE_DUALDAGGERS_REVIVED_V2.png"
const IDLE_PATH := "res://assets/characters/rogue/RENDERED_ROGUE_DUALDAGGERS_IDLE.png"
var downed := true
var sprite: AnimatedSprite2D

func _ready() -> void:
    sprite = AnimatedSprite2D.new()
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    for entry in [["downed", DOWN_PATH, true], ["revived", REVIVE_PATH, false], ["idle", IDLE_PATH, true]]:
        var animation_name: String = entry[0]
        var texture := load(entry[1]) as Texture2D
        frames.add_animation(animation_name)
        frames.set_animation_speed(animation_name, 10.0 if animation_name == "revived" else 6.0)
        frames.set_animation_loop(animation_name, entry[2])
        for index in range(8):
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(index * 64, 0, 64, 64)
            frames.add_frame(animation_name, atlas)
    sprite.sprite_frames = frames
    sprite.position = Vector2(0, -52)
    sprite.scale = Vector2(2, 2)
    sprite.offset.y = -2
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.animation_finished.connect(_animation_finished)
    add_child(sprite)
    sprite.play("downed")

func revive_fixture() -> void:
    if not downed:
        return
    downed = false
    sprite.offset.y = 0
    sprite.play("revived")
    queue_redraw()

func reset_fixture() -> void:
    downed = true
    sprite.offset.y = -2
    sprite.play("downed")
    queue_redraw()

func _animation_finished() -> void:
    if sprite.animation == &"revived":
        sprite.play("idle")

func _draw() -> void:
    draw_string(ThemeDB.fallback_font, Vector2(-65, -120), "DOWNED TEST ALLY" if downed else "REVIVED TEST ALLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
