extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
func delay(seconds: float) -> void:
    await create_timer(seconds).timeout
func run() -> void:
    var scene = load("res://tests/fixtures/class_qa/PaladinSkillQA.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await delay(0.4)
    var enemy = scene.get_node("TestEnemy")
    enemy.global_position = scene.body.global_position + Vector2(80, 0)
    scene.guard_facing = 1
    scene.facing = 1
    enemy.alive = false
    scene._release_daggers(Vector2.RIGHT)
    check(scene.vanguard_cooldown == 0.0, "A failed hit must not spend the Vanguard cooldown")
    enemy.alive = true
    scene._release_daggers(Vector2.RIGHT)
    check(enemy.stun_left > 0.0 and scene.vanguard_cooldown > 5.9, "First eligible hit must always stun and start a six-second cooldown")
    enemy.stun_left = 0.0
    scene._release_daggers(Vector2.RIGHT)
    check(enemy.stun_left == 0.0, "Hits during Vanguard cooldown must not stun")
    await delay(6.1)
    check(scene.vanguard_cooldown == 0.0, "Vanguard cooldown must expire after six seconds")
    enemy.stun_left = 0.0
    scene._release_daggers(Vector2.RIGHT)
    check(enemy.stun_left > 0.0, "Vanguard must stun again after cooldown")
    var original := CanvasItemMaterial.new()
    enemy.material = original
    scene._update_target_highlight(enemy)
    check(enemy.material == scene.highlight_material and not scene.has_node("SelectedTargetRing"), "Highlight must tint the target silver without a target circle")
    scene._update_target_highlight(null)
    check(enemy.material == original, "Clearing highlight must restore original target material")
    Input.action_press("qa_dash")
    await delay(0.07)
    Input.action_release("qa_dash")
    await delay(0.4)
    check(scene.dash_cooldown_remaining() > 1.3, "A completed dash must start a two-second cooldown")
    var hud = scene.get_node("SkillHUD")
    check(not hud.buttons.dash.timer.text.is_empty(), "Dash button must show remaining cooldown")
    Input.action_press("qa_skill_weapon")
    await delay(0.5)
    check(scene.guard_active, "Guard can start while dash recharges")
    var before: float = scene.dash_cooldown_remaining()
    Input.action_press("qa_dash")
    await delay(0.1)
    Input.action_release("qa_dash")
    check(scene.guard_active, "Unavailable dash must not cancel an active skill")
    await delay(0.4)
    check(scene.dash_cooldown_remaining() < before - 0.4, "Dash must recharge while guarding")
    Input.action_release("qa_skill_weapon")
    await delay(0.1)
    Input.action_press("qa_skill_weapon")
    await delay(0.1)
    Input.action_release("qa_skill_weapon")
    await delay(0.5)
    await delay(1.0)
    check(scene.dash_cooldown_remaining() == 0.0, "Dash must be ready after two seconds")
    var x: float = scene.body.global_position.x
    Input.action_press("qa_dash")
    await delay(0.3)
    Input.action_release("qa_dash")
    check(absf(scene.body.global_position.x - x) > 80.0, "Dash must work again after cooldown")
    await delay(0.3)
    scene._start_banner()
    await delay(1.3)
    var count := 0
    var found_vertical := false
    for child in scene.get_children():
        if child is AnimatedSprite2D and String(child.animation).begins_with("banner_particle_"):
            count += 1
            var relative: Vector2 = child.global_position - scene.body.global_position
            check(scene._banner_area().has_point(child.global_position), "Banner particle origin must be in the rectangular support area")
            check(child.z_index < 1, "Terrain must hide particles behind solid ground")
            if absf(relative.y) > 20.0:
                found_vertical = true
    check(count >= 3 and found_vertical, "Banner particles must fill the support area vertically and horizontally")
    print("PALADIN_VANGUARD_DASH_BANNER_HIGHLIGHT failures: ", failures)
    quit(1 if failures else 0)
