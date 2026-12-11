extends SceneTree

const State = preload("res://scripts/ui/character_selection_state.gd")

func _initialize() -> void:
    var state = State.new()
    state.setup([1], [2, 5])
    assert(not state.choose(1, 0))
    assert(state.choose(1, 5))
    assert(state.set_ready(1, true))
    assert(state.players[1].locked == 5)
    var automatic = State.new()
    automatic.setup([1], [2, 5], true)
    automatic.advance(30.0)
    assert(automatic.phase == "loading")
    assert(automatic.players[1].locked == 2)
    var empty = State.new()
    empty.setup([1], [], true)
    empty.advance(30.0)
    assert(empty.phase == "selection")
    assert(empty.players[1].locked == -1)
    print("CHARACTER_SELECTION_AVAILABILITY_OK")
    quit(0)
