extends SceneTree

const STAGE := preload("res://scenes/stages/ancient_forest/Stage1QA.tscn")
const MATCH := preload("res://scripts/multiplayer/lan_match.gd")
const CINEMATIC := preload("res://scripts/stages/ancient_forest/stage1_cinematic.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for during_entrance in [true, false]:
        var stage := STAGE.instantiate()
        stage.difficulty_tier = 1
        root.add_child(stage)
        assert(stage.activate_character(0))
        var game := MATCH.new()
        game.name = "LanMatch"
        game.stage = stage
        game.attempt = 4
        game.host = false
        game.active = true
        stage.add_child(game)
        game.set_physics_process(false)
        var camera := CINEMATIC.new()
        camera.stage = stage
        camera.player = stage.player
        camera.lan_match = game
        camera.defer_ambience = true
        stage.add_child(camera)
        game.cinematic = camera
        game._spawn_replica(1, 10, Vector2(5400, 1024))
        var boss: Node = game.mobs[1]
        var encounter_hud = stage.player.get_node("EncounterQA")
        encounter_hud.set_hud_opacity(0.53)
        encounter_hud.prepare_presentation()
        game._panel_state(4, [false, "WAVE 14", "1 enemy remaining", 5, 1, 12, false, 120], game.State.ACTIVE)
        assert(encounter_hud.visible and encounter_hud.title.text == "WAVE 14 • 02:00" and encounter_hud.pursuit_label.text == "Pursuit in 12s")
        game._remote_cinematic(4, "entrance")
        assert(camera.active and not encounter_hud.visible)
        if during_entrance:
            game._panel_state(4, [true, 3, 30, false], game.State.ACTIVE)
            assert(not encounter_hud.visible)
        await return_from_shot(game, "end_entrance")
        if not during_entrance:
            game._panel_state(4, [true, 3, 30, false], game.State.ACTIVE)
        assert(encounter_hud.visible and is_equal_approx(encounter_hud.panel.modulate.a, 1.0),
            "The guest boss panel must be drawable on cinematic return or the first boss update.")
        assert(is_equal_approx(encounter_hud.hud_tint.modulate.a, 0.53))
        assert(encounter_hud.stage_boss and encounter_hud.portrait.visible and encounter_hud.title.text == "LESHEN")
        assert(encounter_hud.hp.max_value == boss.max_health and encounter_hud.hp.value == boss.health)
        boss.health -= 25.0
        game._panel_state(4, [true, 2, 0, true, 719], game.State.ACTIVE)
        assert(encounter_hud.hp_text.text == "%d / %d" % [int(boss.health), int(boss.max_health)])
        assert(encounter_hud.detail.text == "2 enemies remaining • 11:59")
        assert(encounter_hud.pursuit_label.text == "Pursuit active" and encounter_hud.hp.get_theme_stylebox("fill") == encounter_hud.pursuit_fill)
        game._remote_cinematic(4, "death")
        boss.health = 0.0
        game._panel_state(4, [true, 1, 0, true, 718], game.State.ACTIVE)
        assert(not encounter_hud.visible)
        await return_from_shot(game, "end_death")
        assert(encounter_hud.visible and encounter_hud.hp.value == 0 and encounter_hud.detail.text == "1 enemy remaining • 11:58")
        assert(encounter_hud.pursuit_label.text == "Pursuit active", "The red state must restore after the death shot")
        game._remote_end(4)
        game._panel_state(4, [true, 9, 0, true], game.State.ACTIVE)
        assert(not encounter_hud.visible)
        stage.queue_free()
        await process_frame
    print("LAN_BOSS_PANEL_OK")
    quit()

func return_from_shot(game: Node, event: String) -> void:
    game._remote_cinematic(4, event)
    while game.cinematic.active:
        await process_frame
