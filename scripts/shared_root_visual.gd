extends RefCounted

static func attach(parent: Node2D) -> AnimatedSprite2D:
    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", 10.0)
    frames.set_animation_loop("default", false)
    var texture := load("res://assets/effects/shared/RENDERED_ARCHER_SHARED_ROOT_APPEARANCE.png") as Texture2D
    for index in range(8):
        var region := AtlasTexture.new()
        region.atlas = texture
        region.region = Rect2(index * 64, 0, 64, 64)
        frames.add_frame("default", region)
    var visual := AnimatedSprite2D.new()
    visual.name = "SharedRootAppearance"
    visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    visual.sprite_frames = frames
    visual.scale = Vector2.ONE * 3.0
    # Frame 8's opaque roots reach native y=56, giving a 25-pixel
    # bottom offset from the cell center. Place that edge at the feet.
    visual.position = Vector2(0, -75)
    parent.add_child(visual)
    visual.animation_finished.connect(func():
        if is_instance_valid(visual):
            visual.frame = 7
            visual.pause())
    visual.play()
    return visual
