extends RefCounted

static func create(appearance: Array) -> Node2D:
    var visual: Node2D
    if appearance.is_empty():
        visual = Node2D.new()
    elif appearance[0].is_empty():
        visual = Line2D.new()
    else:
        visual = Sprite2D.new()
    visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    return visual

static func apply(visual: Node2D, appearance: Array, caster: Node) -> void:
    if visual is Line2D:
        var line: Line2D = visual
        line.points = appearance[1]
        line.scale = appearance[2]
        line.rotation = appearance[3]
        line.width = appearance[4]
        line.default_color = appearance[5]
        line.modulate = appearance[6]
        line.z_index = appearance[7]
        line.visible = appearance[8]
        var tile: int = appearance[9]
        if tile >= 0 and is_instance_valid(caster) and "beam_tiles" in caster:
            line.texture = caster.beam_tiles[tile]
            line.texture_mode = Line2D.LINE_TEXTURE_TILE
            line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
        return
    var sprite: Sprite2D = visual
    if not sprite.texture or sprite.texture.resource_path != appearance[0]:
        sprite.texture = load(appearance[0]) as Texture2D
    sprite.region_rect = appearance[1]
    sprite.region_enabled = sprite.region_rect.has_area()
    var smooth := appearance.size() > 11 and bool(appearance[11])
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if smooth else CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.region_filter_clip_enabled = smooth
    sprite.scale = appearance[2]
    sprite.rotation = appearance[3]
    sprite.flip_h = appearance[4]
    sprite.flip_v = appearance[5]
    sprite.offset = appearance[6]
    sprite.centered = appearance[7]
    sprite.modulate = appearance[8]
    sprite.z_index = appearance[9]
    sprite.visible = appearance[10]
