extends RefCounted

static func create_selected(classes: Dictionary, character: String) -> AnimatedSprite2D:
    if not classes.has(character) or not classes[character] is Dictionary or not classes[character].has("actions"):
        return null
    var sprite := AnimatedSprite2D.new()
    sprite.name = character
    if not configure(sprite, classes[character].actions):
        sprite.free()
        return null
    return sprite

static func configure(sprite: AnimatedSprite2D, actions: Dictionary, prepared_frames: SpriteFrames = null) -> bool:
    var library := prepared_frames if prepared_frames != null else build_library(actions)
    if library == null:
        return false
    sprite.sprite_frames = library
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    return true

static func build_library(actions: Dictionary) -> SpriteFrames:
    var library := SpriteFrames.new()
    if library.has_animation(&"default"):
        library.remove_animation(&"default")
    for action in actions:
        var spec: Dictionary = actions[action]
        var texture := load(spec.path) as Texture2D
        if texture == null:
            push_error("Missing texture " + str(spec.path))
            return null
        library.add_animation(action)
        library.set_animation_speed(action, float(spec.fps))
        library.set_animation_loop(action, bool(spec.loop))
        for frame_index in spec.frames:
            var frame := AtlasTexture.new()
            frame.atlas = texture
            frame.region = Rect2(int(frame_index) * 64, 0, 64, 64)
            library.add_frame(action, frame)
    return library

static func add_skill_clip(library: SpriteFrames, action: String, spec: Dictionary) -> void:
    var texture := load(spec.path) as Texture2D
    var dimensions = spec.get("cell", 64)
    var cell := Vector2i(int(dimensions[0]), int(dimensions[1])) if dimensions is Array else Vector2i.ONE * int(dimensions)
    var start := int(spec.get("start", 0))
    if library.has_animation(action):
        library.remove_animation(action)
    library.add_animation(action)
    library.set_animation_speed(action, float(spec.fps))
    library.set_animation_loop(action, bool(spec.loop))
    for index in int(spec.frames):
        var frame := AtlasTexture.new()
        frame.atlas = texture
        frame.region = Rect2((start + index) * cell.x, 0, cell.x, cell.y)
        frame.filter_clip = bool(spec.get("filter_clip", false))
        library.add_frame(action, frame)
