extends RefCounted

static func apply(actor: Node, amount: float, regular_monster: bool) -> void:
    if actor.has_method("receive_stage_damage"):
        actor.receive_stage_damage(amount, regular_monster)
    else:
        actor.take_test_damage(amount)
