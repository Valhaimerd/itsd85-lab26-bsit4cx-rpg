extends RefCounted

## Call once per valid attack contact. A landed hit can deal zero HP damage.
## Only a true result permits on-hit effects or stopping a projectile.
static func try_hit(actor: Node, amount: float, regular_monster: bool) -> bool:
    if not is_instance_valid(actor):
        return false
    if actor.has_method("receive_stage_damage"):
        return actor.receive_stage_damage(amount, regular_monster)
    if actor.has_method("take_test_damage"):
        actor.take_test_damage(amount)
        return true
    return false
