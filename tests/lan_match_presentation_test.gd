extends SceneTree

const STAGE := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn")
const MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const BADGES := preload("res://scripts/ui/player_badge_style.gd")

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
        {"peer_id": 14, "seat": 3, "locked": 3, "name": "Fourth"},
    ]}
    stage.add_child(game)
    assert(await game.prepare())
    var local: Node = game.player
    var teammate: Node = game.actors[8]
    var fourth: Node = game.actors[14]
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

    stage.queue_free()
    await process_frame
    print("LAN_MATCH_PRESENTATION_OK")
    quit()
