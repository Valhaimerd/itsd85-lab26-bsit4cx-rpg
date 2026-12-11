extends SceneTree
func _initialize(): run.call_deferred()
func run():
    var frost = load("res://scripts/characters/frost_mage/frost_mage_skill_qa.gd").new()
    var leshen = load("res://scripts/monsters/bosses/leshen/leshen_controlled.gd").new()
    frost._apply_freeze(leshen, 2.0)
    assert(frost.frost_states.is_empty())
    print("Leshen freeze immunity passed")
    frost.free()
    leshen.free()
    quit()
