extends SceneTree

const STAGE := preload("res://scenes/stages/Stage1/Stage1QA.tscn")
const MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const BADGES := preload("res://scripts/ui/player_badge_style.gd")
const CATALOG := preload("res://scripts/character_catalog.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var stage := STAGE.instantiate()
    stage.lan_managed = true
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(stage)
    var game := MATCH.new()
    game.name = "LanMatch"
    game.stage = stage
    game.session = root.get_node("LanSession")
    game.config = {"attempt_id": 1, "players": [
        {"peer_id": 1, "seat": 0, "locked": 0, "name": "Host"},
        {"peer_id": 8, "seat": 2, "locked": 2, "name": "WWWWWWWWWWWW"},
        {"peer_id": 14, "seat": 3, "locked": 5, "name": "Fourth"},
    ]}
    stage.add_child(game)
    assert(await game.prepare())
    var local: Node = game.player
    var teammate: Node = game.actors[8]
    var fourth: Node = game.actors[14]
    var frost_mage: Node = stage.create_party_actor(6, false, game, 2, true)
    await physics_frame
    check_landing_previews(game, teammate, fourth, frost_mage)
    frost_mage.queue_free()
    var origin := Vector2(1000, 800)
    local.body.global_position = origin
    teammate.body.global_position = origin
    fourth.body.global_position = origin
    await physics_frame
    game.update_party_presentation()
    var local_tag: Label = local.body.get_node("LanPlayerName")
    var tag: Label = teammate.body.get_node("LanPlayerName")
    assert(is_equal_approx(local_tag.position.y, tag.position.y), "Overlapping tags must stay anchored.")
    var badge := tag.get_node_or_null("Badge3") as Panel
    assert(badge != null and badge.get_node("Text").text == "P3")
    var expected := BADGES.create(3, "P3")
    assert(badge.get_theme_stylebox("panel") == expected.get_theme_stylebox("panel"))
    expected.free()
    var badge_left := badge.position.x + tag.position.x
    var name_right := tag.position.x + tag.size.x
    assert(is_zero_approx((badge_left + name_right) * 0.5 - teammate.current.position.x))

    var hud = local.get_node("SkillHUD")
    root.size = Vector2i(854, 480)
    await process_frame
    hud._process(0.0)
    var rows: Array = hud.party_status.party_rows
    var manifest: Dictionary = CATALOG.MANIFEST.read(CATALOG.BODY_MANIFEST)
    for i in game.config.players.size():
        var expected_face := CATALOG.default_portrait(game.config.players[i].locked, manifest) as AtlasTexture
        var shown := rows[i].portrait.texture as AtlasTexture
        assert(shown != null and shown.atlas == expected_face.atlas and shown.region == expected_face.region,
            "LAN portrait should match the selected class for row %d" % i)
    var fourth_face: Texture2D = rows[2].portrait.texture
    var long_name: Label = hud.party_status.party_rows[1].name
    var font_size := long_name.get_theme_font_size("font_size")
    var text_width := long_name.get_theme_font("font").get_string_size(long_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    assert(long_name.text == "WWWWWWWWWWWW" and text_width <= long_name.size.x,
        "The widest 12-character name must fit beside the badge, got %.1f px for %.1f px." % [text_width, long_name.size.x])
    game._peer_left(8)
    game.update_party_presentation()
    tag = fourth.body.get_node("LanPlayerName")
    assert(tag.get_node("Badge4/Text").text == "P4" and game.party_rows()[0].seat == 4)
    hud._process(0.0)
    assert(hud.party_status.party_rows[0].name.text == "Host")
    assert(hud.party_status.party_rows[0].row.get_node("Badge1/Text").text == "P1")
    assert(hud.party_status.party_rows[1].name.text == "Fourth")
    assert(rows[1].portrait.texture == fourth_face and not rows[2].row.visible and rows[2].portrait.texture == null)
    assert(hud.party_status.party_rows[1].row.get_node("Badge4/Text").text == "P4")

    game.downed[14] = 20.0
    game._refresh_revive_indicator(14, 0.0)
    var marker: Label = fourth.body.get_node("LanReviveIndicator")
    var light: PointLight2D = fourth.body.get_node("CharacterLight")
    stage.perception_facing = 1
    stage.perception_expand = 1.0
    fourth.body.global_position = origin + Vector2(-260, 0)
    game.update_party_presentation()
    assert(fourth.body.visibility_layer == 0 and not tag.visible and marker.visibility_layer == 0 and not light.enabled,
        "Body-attached visuals must share the remote avatar's culling.")
    assert(local.body.visibility_layer != 0 and local_tag.visible and hud.party_status.party_rows[1].row.visible)
    game.host = false
    game.effects = Node2D.new()
    game.add_child(game.effects)
    game._effect_added(game.attempt, 101, 1, origin, [], 16, ["", ""], Vector2.ZERO)
    var replica: Node2D = game.effect_replicas[101].node
    assert(replica.visibility_layer == 0, "An effect attached to P4 follows P4's visibility even when P1 owns it.")
    fourth.body.global_position = origin + Vector2(-48, 0)
    game.update_party_presentation()
    assert(fourth.body.visibility_layer != 0 and tag.visible and marker.visibility_layer != 0 and light.enabled)
    game._process(0.0)
    assert(replica.visibility_layer != 0)
    fourth.body.global_position = origin + Vector2(-260, 0)
    stage.perception_facing = -1
    game.update_party_presentation()
    assert(fourth.body.visibility_layer != 0 and tag.visible)

    var wall := StaticBody2D.new()
    wall.process_mode = Node.PROCESS_MODE_ALWAYS
    wall.collision_layer = 1 << 19
    wall.position = origin + Vector2(-120, -40)
    var wall_shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(12, 180)
    wall_shape.shape = rect
    wall.add_child(wall_shape)
    stage.add_child(wall)
    await physics_frame
    await physics_frame
    game.update_party_presentation()
    assert(fourth.body.visibility_layer == 0 and not tag.visible and marker.visibility_layer == 0 and not light.enabled)
    game._process(0.0)
    assert(replica.visibility_layer == 0)

    check_projectile_replica(game, stage, local)
    stage.queue_free()
    await process_frame
    print("LAN_MATCH_PRESENTATION_OK")
    quit()

func check_projectile_replica(game: Node, stage: Node, local: Node) -> void:
    var observer := stage.get_node("ProjectilePerception")
    stage.set_meta("projectile_perception_body", weakref(local.body))
    var source := Sprite2D.new()
    source.texture = preload("res://assets/characters/warrior/skills/RENDERED_WARRIOR_DOUBLEAXE_THROWWEAPON_FLIGHT.png")
    source.modulate = Color(0.9, 0.8, 0.7, 0.6)
    source.self_modulate.a = 0.8
    stage.add_child(source)
    var point: Vector2 = local.body.global_position + Vector2(245, -40)
    source.global_position = point
    observer._register(source, false)
    observer._physics_process(0.1)
    assert(source.visibility_layer == 0 and is_zero_approx(source.self_modulate.a),
        "The host projectile should be hidden while facing away.")
    var appearance: Array = game._visual_appearance(source)
    assert(is_equal_approx(appearance[8].a, 0.48),
        "LAN projectile appearance must preserve authored alpha independently of the host's perception.")
    game._effect_added(game.attempt, 102, 1, point, appearance, 0, ["", ""], Vector2.ZERO)
    var replica: Sprite2D = game.effect_replicas[102].node
    stage.perception_facing = 1
    observer._physics_process(0.1)
    assert(replica.visibility_layer != 0 and is_equal_approx(replica.modulate.a, 0.48),
        "The guest must see a projectile even when it is hidden on the host.")
    stage.perception_facing = -1
    observer._physics_process(0.1)
    var fading_alpha := replica.self_modulate.a
    game._effect_state(game.attempt, 102, point, appearance, Vector2.ZERO)
    assert(fading_alpha > 0.0 and fading_alpha < 1.0 and is_equal_approx(replica.self_modulate.a, fading_alpha),
        "A new LAN appearance snapshot must preserve the guest fade in progress.")
    assert(replica.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Ordinary effects remain pixel-sharp.")
    source.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    source.region_enabled = true
    source.region_rect = Rect2(0, 0, 64, 64)
    game._effect_state(game.attempt, 102, point, game._visual_appearance(source), Vector2.ZERO)
    assert(replica.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR and replica.region_filter_clip_enabled,
        "Filter and atlas clipping follow a smoothed host effect such as Barrier.")

func check_landing_previews(game: Node, archer: Node, fire_mage: Node, frost_mage: Node) -> void:
    var original_player: Node = game.player
    var original_role: bool = game.host
    game.active = true
    archer.transition = "rogue_archer_rain_aim"
    archer.active_slot = 3
    archer.rain_valid = true
    archer.rain_target = archer.body.global_position
    fire_mage.transition = "rogue_fire_aim"
    fire_mage.active_slot = 2
    fire_mage.fire_target_valid = true
    fire_mage.fire_target = fire_mage.body.global_position
    frost_mage.transition = "rogue_frost_aim"
    frost_mage.active_slot = 3
    frost_mage.frost_target_valid = true
    frost_mage.frost_target = frost_mage.body.global_position

    for caster in [archer, fire_mage, frost_mage]:
        caster._update_camera_and_pointer(0.0)
        assert(not caster.area_preview.visible and not caster.target_cursor.visible,
            "Remote casts must not show their landing guides")

    game.host = false
    for caster in [archer, fire_mage, frost_mage]:
        game.stage.player = caster
        caster._update_camera_and_pointer(0.0)
        assert(caster.area_preview.visible and caster.area_preview.radius == 0.0 and not caster.area_preview.landing_segments.is_empty(),
            "The LAN caster must see the projected landing line")
        assert(caster.target_cursor.visible and not caster.range_preview.visible,
            "The LAN caster must see the center cross and no radius rings")
        assert(game._visual_appearance(caster.area_preview).is_empty() and game._visual_appearance(caster.target_cursor).is_empty(),
            "Landing guides must never serialize as LAN world effects")
        game.menu_open = true
        caster._clear_local_aim()
        caster._update_camera_and_pointer(0.0)
        assert(not caster.area_preview.visible and not caster.target_cursor.visible,
            "A blocked LAN caster must not regain a cleared targeting guide")
        game.menu_open = false
        caster.transition = ""
        caster.active_slot = -1

    game.stage.player = original_player
    game.host = original_role
    game.active = false
