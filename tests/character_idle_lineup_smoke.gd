extends SceneTree

const SCENE_PATH := "res://assets/characters/CharacterIdleLineup.tscn"
const CHARACTERS := ["Warrior", "Rogue", "Archer", "Paladin", "Priest", "FireMage", "FrostMage", "ArcaneMage"]
const SHEETS := [
    "res://assets/characters/warrior/RENDERED_WARRIOR_DOUBLEAXE_IDLE.png",
    "res://assets/characters/rogue/RENDERED_ROGUE_DUALDAGGERS_IDLE.png",
    "res://assets/characters/archer/RENDERED_ARCHER_BOW_IDLE_V10.png",
    "res://assets/characters/paladin/RENDERED_PALADIN_MACESHIELD_IDLE.png",
    "res://assets/characters/priest/RENDERED_PRIEST_STAFF_IDLE_V3.png",
    "res://assets/characters/fire_mage/RENDERED_FIREMAGE_STAFF_IDLE_COLOR_V2.png",
    "res://assets/characters/frost_mage/RENDERED_FROSTMAGE_STAFF_IDLE.png",
    "res://assets/characters/arcane_mage/RENDERED_ARCANEMAGE_STAFF_IDLE_V18.png",
]

func _initialize() -> void:
    _run.call_deferred()

func fail(message: String) -> void:
    push_error(message)
    quit(1)

func _run() -> void:
    var packed := load(SCENE_PATH) as PackedScene
    if packed == null:
        fail("Lineup scene failed to load")
        return
    var lineup := packed.instantiate()
    root.add_child(lineup)
    current_scene = lineup
    await process_frame
    if lineup.has_node("Leshen") or not lineup.has_node("Floor/Surface"):
        fail("Expected the flat floor and no Leshen")
        return
    var seen: Dictionary = {}
    for i in range(CHARACTERS.size()):
        var character := lineup.get_node_or_null(CHARACTERS[i]) as AnimatedSprite2D
        if character == null or not character.is_playing() or character.animation != &"idle":
            fail("Idle is missing or not playing: " + CHARACTERS[i])
            return
        var frames := character.sprite_frames
        if frames.get_frame_count(&"idle") != 8 or not frames.get_animation_loop(&"idle") or frames.get_animation_speed(&"idle") != 6.0:
            fail("Incorrect idle playback: " + CHARACTERS[i])
            return
        if character.scale != Vector2(2, 2) or character.position != Vector2(150 + 140 * i, 508):
            fail("Unexpected lineup registration: " + CHARACTERS[i])
            return
        for frame in range(8):
            var texture := frames.get_frame_texture(&"idle", frame) as AtlasTexture
            if texture == null or texture.atlas.resource_path != SHEETS[i] or texture.region != Rect2(frame * 64, 0, 64, 64):
                fail("Incorrect sheet or frame: " + CHARACTERS[i] + " frame " + str(frame))
                return
        seen[CHARACTERS[i]] = {}
    var finish_at := Time.get_ticks_msec() + 1800
    while Time.get_ticks_msec() < finish_at:
        for name in CHARACTERS:
            var character := lineup.get_node(name) as AnimatedSprite2D
            seen[name][character.frame] = true
        await process_frame
    for name in CHARACTERS:
        if seen[name].size() != 8:
            fail("Did not observe all idle frames for " + name + ": " + str(seen[name].keys()))
            return
    await RenderingServer.frame_post_draw
    var screenshot := root.get_texture().get_image()
    var result := screenshot.save_png("res://tests/character_idle_lineup.png")
    if result != OK:
        fail("Could not save lineup screenshot: " + str(result))
        return
    print("IDLE_LINEUP_CHECK 8 classes; 8 frames each observed; 6 FPS loops; selected textures and common registration verified")
    quit()
