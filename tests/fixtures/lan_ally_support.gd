extends RefCounted

static func run(test: SceneTree, runtime: Node, priest_case: bool) -> bool:
    var caster: Node
    var recipient: Node
    var observer: Node
    for member in runtime.actors.values():
        if member.selected == (4 if priest_case else 3):
            caster = member
        elif member.selected == 0:
            recipient = member
        elif member.selected == 2:
            observer = member
    if not test.check(caster != null and recipient != null and observer != null, "Support match needs caster, recipient, and bystander"):
        return false
    if runtime.host:
        runtime.encounter.defer_start = true
        caster.body.global_position = Vector2(960, 1280)
        recipient.body.global_position = Vector2(1080, 1280)
        observer.body.global_position = Vector2(1500, 1280)
        await test.physics_frame
        await test.physics_frame
        if not test.check(await test.until(func(): return caster.body.is_on_floor() and recipient.body.is_on_floor(), 3),
            "Support actors did not reach stable ground before testing cast input"): return false
        recipient.test_health = 50.0
        observer.test_health = 50.0
    if not test.check(await test.until(func(): return recipient.test_health == 50.0 and observer.test_health == 50.0),
        "Support recipients did not receive initial HP"): return false

    if priest_case:
        return await _priest(test, runtime, caster, recipient, observer)
    return await _paladin(test, runtime, caster, recipient, observer)

static func _paladin(test: SceneTree, runtime: Node, caster: Node, recipient: Node, observer: Node) -> bool:
    if runtime.player == caster:
        Input.action_press("qa_skill_3")
        await test.create_timer(0.2).timeout
        Input.action_release("qa_skill_3")
    if not test.check(await test.until(func(): return _shows_health(runtime, recipient, 54.0), 5), "Battle Banner did not heal its intended teammate"): return false
    if not test.check(observer.test_health == 50.0 and _has_status(runtime.player, "battle_banner") == (runtime.player != observer),
        "Battle Banner feedback did not match area membership"): return false
    if runtime.host:
        await test.create_timer(0.35).timeout
        caster.banner_remaining = 0.01
    if not test.check(await test.until(func(): return not _has_status(runtime.player, "battle_banner")), "Expired Banner remained visible"): return false

    if not await _cast(test, runtime, caster, "qa_skill_2", "rogue_mace_hold", 2): return false
    if runtime.host:
        if not test.check(await test.until(func(): return recipient.body.oath_left > 0.0, 6),
            "Aimed Divine Oath did not reach the chosen ally"): return false
        # Set the same damage-check checkpoint for all three HUDs.
        recipient.test_health = 54.0
        recipient.receive_stage_damage(10.0)
    if not test.check(await test.until(func(): return _shows_health(runtime, recipient, 48.0), 6), "Divine Oath failed the incoming damage check"): return false
    if not test.check(await test.until(func(): return _has_status(runtime.player, "divine_oath") == (runtime.player == recipient)) and observer.test_health == 50.0,
        "Only the selected ally may show Divine Oath"): return false
    return test.check(await test.until(func(): return _has_oath_glint(runtime, recipient), 4),
        "Divine Oath's glint must attach to the affected teammate")

static func _priest(test: SceneTree, runtime: Node, caster: Node, recipient: Node, observer: Node) -> bool:
    if not await _cast(test, runtime, caster, "qa_skill_weapon", "rogue_priest_hold", 0): return false
    if not test.check(await test.until(func(): return _shows_health(runtime, recipient, 60.5), 7), "Targeted Radiant Burst missed the injured teammate or its first Focus bonus"): return false
    if not test.check(await test.until(func(): return _has_status(runtime.player, "healing_focus") == (runtime.player == caster)),
        "Radiant Burst's Focus icon must appear only on the Priest"): return false
    if not await _cast(test, runtime, caster, "qa_skill_2", "rogue_priest_hold"): return false
    if not test.check(await test.until(func(): return _shows_health(runtime, recipient, 80.3), 7), "Circle failed to account for max HP and Healing Focus"): return false
    if runtime.player == caster and not test.check(await test.until(func():
        return caster.get_node("SkillHUD").active_status_effects.any(func(effect: Dictionary):
            return effect.id == "healing_focus" and effect.stacks == 2 and effect.seconds > 0.0), 4),
        "The Priest did not see both Focus stacks"): return false
    if not await _cast(test, runtime, caster, "qa_skill_3", "rogue_priest_hold"): return false
    if runtime.host:
        if not test.check(await test.until(func(): return caster.barrier_left > 0.0), "Barrier cast failed"): return false
        recipient.receive_stage_damage(10.0)
        if not test.check(is_equal_approx(recipient.test_health, 80.3), "Barrier failed to block the hit"): return false
    if not test.check(await test.until(func(): return _has_status(runtime.player, "barrier") == (runtime.player != observer), 6),
        "Barrier did not reach an ally inside its boundary"): return false
    if runtime.host:
        await test.create_timer(0.5).timeout
        recipient.body.global_position.x = 1430.0
        recipient.receive_stage_damage(10.0)
    if not test.check(await test.until(func(): return (_shows_health(runtime, recipient, 72.3) and
        _has_status(runtime.player, "barrier") == (runtime.player == caster)), 6),
        "Leaving Barrier did not restore damage and remove the ally's icon"): return false
    return test.check(observer.test_health == 50.0, "The outside ally gained healing or protection")

static func _cast(test: SceneTree, runtime: Node, caster: Node, action: String, hold: String, target_slot := -1) -> bool:
    if runtime.player != caster:
        return true
    if not test.check(await test.until(func(): return caster.transition.is_empty(), 5), "Support caster remained in recovery"):
        return false
    Input.action_press(action)
    var held: bool = await test.until(func(): return caster.transition == hold, 6)
    if held and target_slot >= 0:
        caster.set_skill_aim(target_slot, Vector2.RIGHT * 100.0, Vector2(1080, 1240))
        await test.create_timer(0.17).timeout
    var transition: String = caster.transition
    var button_held := Input.is_action_pressed(action)
    Input.action_release(action)
    return test.check(held, "%s never reached %s (transition %s, input held %s)" % [action, hold, transition, button_held])

static func _has_status(actor: Node, id: String) -> bool:
    var hud: Node = actor.get_node("SkillHUD")
    for index in mini(hud.active_status_effects.size(), hud.party_status.status_slots.size()):
        if hud.active_status_effects[index].id != id:
            continue
        var slot: Dictionary = hud.party_status.status_slots[index]
        return slot.frame.visible and slot.icon.texture != null and slot.label.text.ends_with("s")
    return false

static func _has_oath_glint(runtime: Node, recipient: Node) -> bool:
    if runtime.host:
        return is_instance_valid(recipient.body.oath_fx) and recipient.body.is_ancestor_of(recipient.body.oath_fx)
    for effect in runtime.effect_replicas.values():
        var node: Node2D = effect.node
        if (node is Sprite2D and is_instance_valid(node.texture) and effect.attached_body != null
            and effect.attached_body.get_ref() == recipient.body
            and node.texture.resource_path.ends_with("DIVINEOATH_EMPOWERMENT_GLINT_SILVER.png")):
            return node.visibility_layer == recipient.body.visibility_layer
    return false

static func _shows_health(runtime: Node, recipient: Node, expected: float) -> bool:
    if not is_equal_approx(recipient.test_health, expected):
        return false
    var seat: int = runtime.players[runtime._peer(recipient)].seat + 1
    for row in runtime.player.get_node("SkillHUD").party_status.party_rows:
        if row.row.visible and row.seat == seat:
            return row.value.text.begins_with("%d /" % roundi(expected))
    return false
