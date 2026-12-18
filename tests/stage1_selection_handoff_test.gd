extends SceneTree

const ENTRY = preload("res://scenes/stages/Stage1/Stage1Entry.tscn")
const LOAD = preload("res://tests/fixtures/stage1_loading.gd")

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, reason: String) -> bool:
    if not ok:
        push_error(reason)
        quit(1)
    return ok

func run() -> void:
    var transition = root.get_node("HUDTransition")
    var invalid_entry := ENTRY.instantiate()
    root.add_child(invalid_entry)
    invalid_entry._on_loading_requested({1: 42})
    if not check(invalid_entry.stage == null and invalid_entry.loading_view == null, "Invalid class started loading"): return
    invalid_entry.free()

    var failing := ENTRY.instantiate()
    failing.stage_path = "res://scenes/missing_stage_for_test.tscn"
    root.add_child(failing)
    if not check(not await LOAD.prepare(failing, 5), "Missing stage entered gameplay"): return
    if not check(failing.stage == null and failing.encounter == null and failing.loading_view == null and failing.selection.visible and failing.selection.selected == 5 and failing.selection.selection_state.players[1].locked == -1, "Load failure did not restore the player choice"): return
    failing.free()

    var last_background := -1
    for index in range(8):
        var entry := ENTRY.instantiate()
        root.add_child(entry)
        var selection = entry.selection
        if not check(selection.selection_state.choose(1, index), "Class choice failed"): return
        var selected_face: AtlasTexture = selection.portraits[index].get_node("Portrait").texture
        selection.selection_state.advance(45.0)
        if not check(selection.ready_button.text == "Start" and not selection.timer_plate.visible and entry.loading_view == null, "Solo selection is still timed"): return
        selection.ready_button.pressed.emit()
        if not check(transition.active and selection.visible and entry.loading_view == null, "Starting solo must begin the shared fade before replacing Character Selection"): return
        entry._on_loading_requested({1: (index + 1) % 8})
        if not check(await LOAD.wait_for_loading_view(entry), "Loading did not open during the fade"): return
        var loading = entry.loading_view
        if not check(is_instance_valid(loading) and not selection.visible and entry.stage == null and entry.encounter == null, "Loading screen must precede Stage1 setup"): return
        if not check(loading.find_child("CancelLoad", true, false) == null, "Solo Loading still offers Cancel"): return
        if not check(transition.active and transition.blackout.color.a > 0.9, "Loading must replace Character Selection under the shared blackout"): return
        entry._on_loading_requested({1: (index + 1) % 8})
        if not check(loading == entry.loading_view and entry.stage == null, "Duplicate request replaced the loading screen"): return
        if not check(loading.character_name == selection.NAMES[index] and loading.status.text == "Loading map assets…", "Loading screen did not show the real selection and task"): return
        if not check(Rect2(Vector2.ZERO, loading.size).encloses(loading.panel.get_rect()), "Loading panel extends outside the viewport"): return
        if last_background >= 0 and not check(loading.background_index == (last_background + 1) % 3, "Loading artwork did not rotate"): return
        last_background = loading.background_index
        var reveal := [false]
        entry.stage_entered.connect(func():
            reveal[0] = transition.active and transition.blackout.color.a > 0.9 and first_frame_ready(entry.stage))
        if not check(await LOAD.wait_for_entry(entry), "Stage did not take over after readiness"): return
        if not check(reveal[0], "Stage should reveal the initialized character HUD and forest before gameplay processes"): return
        var face := entry.stage.player.get_node("SkillHUD").party_status.party_rows[0].portrait.texture as AtlasTexture
        if not check(face != null and face.atlas == selected_face.atlas and face.region == selected_face.region,
                "Stage HUD must keep the selected portrait for class %d" % index): return
        if not check(entry.selection == null and entry.loading_view == null and entry.stage.visible and entry.encounter.boss_navigation_ready, "Stage entered without completing its navigation checks"): return
        if not check(entry.stage.player.current.name == entry.stage.player.NAMES[index] and entry.encounter.wave == 0 and entry.encounter.time_left > 9.8, "Wrong actor or premature wave countdown"): return
        entry.free()
    print("STAGE1_SELECTION_LOADING_HANDOFF_OK")
    quit()

func first_frame_ready(stage: Node2D) -> bool:
    var actor: Node = stage.player
    var hud: Node = actor.get_node("SkillHUD")
    var row: Dictionary = hud.party_status.party_rows[0]
    var camera: Camera2D = actor.get_node("Camera2D")
    var lighting := stage.get_node("SharedPerceptionLighting")
    var encounter_hud := actor.get_node("EncounterQA")
    var viewer: Vector2 = actor.body.global_position + Vector2(0, -40)
    var map_camera: Camera2D = stage.get_node("Camera2D")
    var half_width := minf(stage.get_viewport_rect().size.x / (2.0 * map_camera.zoom.x), 2304.0)
    var far_x := -640.0 + (camera.position.x - (-384.0 + half_width)) * 0.8
    for slot in hud.party_status.status_slots:
        if slot.frame.visible: return false
    if actor.selected == 2 and hud.ammo_label.text != str(actor.arrows): return false
    if actor.selected == 5 and hud.window_track.visible: return false
    return stage.visible and not stage.can_process() \
        and actor.get_node("InGameOverlay").visible and row.row.visible and row.portrait.texture != null \
        and encounter_hud.visible and is_equal_approx(encounter_hud.panel.modulate.a, 1.0) \
        and encounter_hud.title.text == "WAVE 1 STARTS IN" and encounter_hud.hp_text.text == "10s" \
        and not hud.revive_group.visible and not hud.cancel_control.visible \
        and stage.has_meta("_perception_ray_origin") and is_equal_approx(stage.far_forest.position.x, far_x) \
        and lighting.mask_material.get_shader_parameter("viewer") == viewer
