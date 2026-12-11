extends SceneTree
func _initialize() -> void: run.call_deferred()
func count_death_sound(boss: Node) -> int:
    var count := 0
    for child in boss.get_children():
        if child is AudioStreamPlayer2D and child.stream != null and child.stream.resource_path.ends_with("/Death.wav"):
            count += 1
    return count
func run() -> void:
    var arena = load("res://scenes/qa/monsters/LeshenControlArena.tscn").instantiate()
    root.add_child(arena)
    var boss = arena.leshen
    boss._defeat()
    if boss.action != "death_scream" or count_death_sound(boss) != 0:
        push_error("Death sound started before collapse"); quit(1); return
    boss._on_finished()
    if boss.action != "death" or boss.sprite.animation != "death" or count_death_sound(boss) != 1:
        push_error("Death animation did not start exactly one Death.wav player"); quit(1); return
    print("Death sound starts once with the death animation")
    arena.free()
    quit(0)
