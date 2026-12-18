extends RefCounted

const MANIFEST = preload("res://scripts/content_manifest.gd")
const LINEUP_PATH := "res://assets/monsters/forest_qa/lineup.json"
const LESHEN_INDEX := 10
const KNOCKBACK_IMMUNE_IDS := ["golem", "troll", "moss_monster"]
# Positions are used in existing waves and in LAN snapshots. JSON row order is free.
const IDS := ["wolf", "boar", "treant", "giant_spider", "wisp", "mushroom_folk", "golem", "troll", "moss_monster", "goblin"]
const VITALS := {
    "wolf": Vector2i(35, 120), "boar": Vector2i(60, 90), "treant": Vector2i(50, 110),
    "giant_spider": Vector2i(30, 80), "wisp": Vector2i(25, 95), "mushroom_folk": Vector2i(25, 150),
    "golem": Vector2i(180, 80), "troll": Vector2i(140, 85), "moss_monster": Vector2i(160, 85),
    "goblin": Vector2i(25, 160),
}

static func registry_errors(rows: Variant) -> PackedStringArray:
    if not rows is Array:
        return ["Forest lineup must contain an array of monsters."]
    var errors := PackedStringArray()
    var reserved := {}
    for id in IDS:
        if reserved.has(id):
            errors.append("Duplicate forest monster index registration for '%s'." % id)
        reserved[id] = true
    var seen := {}
    for row in rows:
        if not row is Dictionary:
            errors.append("Forest lineup contains a non-object entry.")
            continue
        var id: String = row.get("id", "")
        if not reserved.has(id):
            errors.append("Unknown forest monster ID '%s'." % id)
        elif seen.has(id):
            errors.append("Duplicate forest monster ID '%s'." % id)
        seen[id] = true
    for id in IDS:
        if not seen.has(id):
            errors.append("Missing forest monster ID '%s'." % id)
    return errors

static func ordered_entries(rows: Array) -> Array:
    var entries: Array = []
    entries.resize(IDS.size())
    for row: Dictionary in rows:
        entries[IDS.find(row.id)] = row
    return entries

static func lineup() -> Array:
    var rows = MANIFEST.read(LINEUP_PATH)
    var errors := registry_errors(rows)
    if not errors.is_empty():
        push_error("%s: %s" % [LINEUP_PATH, " ".join(errors)])
        return []
    return ordered_entries(rows)

static func regular_slot(index: int) -> int:
    # The boss keeps wire index 10 when new regular entries are appended.
    if index < 0 or index == LESHEN_INDEX:
        return -1
    return index - int(index > LESHEN_INDEX)

static func required_clips(entry: Dictionary) -> Array:
    var clips := ["idle", "move", "attack", "death"]
    if entry.get("airborne_art", false):
        clips.append("jump")
    return clips

static func create_actor(entry: Dictionary, target: Node, routes, at: Vector2) -> Node2D:
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    for action: String in required_clips(entry):
        var clip: Dictionary = entry.clips[action]
        var texture := load(clip.path) as Texture2D
        frames.add_animation(action)
        frames.set_animation_speed(action, 1000.0 / float(clip.ms))
        frames.set_animation_loop(action, action in ["idle", "move"])
        for index in int(clip.count):
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(index * 128, 0, 128, 128)
            frames.add_frame(action, atlas)

    var sprite := AnimatedSprite2D.new()
    sprite.name = "Sprite"
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.sprite_frames = frames
    var actor = load(entry.controller).new()
    actor.target = target
    actor.knockback_immune = entry.id in KNOCKBACK_IMMUNE_IDS
    actor.routes = routes
    actor.position = at
    actor.allow_arena_detour = false
    actor.add_child(sprite)
    return actor
