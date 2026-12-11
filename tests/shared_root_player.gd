extends SceneTree
class Actor:
    extends Node2D
    var body: CharacterBody2D
    var mode := "alive"
func _initialize(): run.call_deferred()
func run():
    var actor := Actor.new()
    root.add_child(actor)
    actor.body = CharacterBody2D.new()
    actor.add_child(actor.body)
    var status = load("res://scripts/monster_qa_player_root.gd").new()
    actor.add_child(status)
    status.apply_root(1.0)
    assert(status.remaining == 1.0 and status.root_visual.sprite_frames.get_frame_count("default") == 8)
    status.apply_root(2.0)
    assert(status.remaining == 1.0)
    status._physics_process(1.0)
    assert(status.remaining == 0.0 and status.immunity == 2.5)
    assert(status.root_visual == null)
    print("Player root appearance and immunity passed")
    actor.free()
    quit()
