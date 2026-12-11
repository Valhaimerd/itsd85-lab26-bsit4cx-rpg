extends Node

var sprite: AnimatedSprite2D
var audio: Node
var cue := ""
var observe_attack_animation := true
var idle_timer := 1.0
var post_attack_idle_time := 0.0
var idle_player: AudioStreamPlayer

func _ready() -> void:
    sprite.animation_finished.connect(_on_animation_finished)

func _on_animation_finished() -> void:
    if observe_attack_animation and sprite.animation == &"attack":
        attack_finished()

func attack_finished() -> void:
    post_attack_idle_time = 5.0
    idle_timer = 1.0

func _process(delta: float) -> void:
    if sprite.animation in [&"idle", &"default"]:
        idle_timer -= delta
        if idle_timer <= 0.0:
            var chance := 0.4 if post_attack_idle_time > 0.0 and post_attack_idle_time - delta <= 1.0 else 0.02
            if randf() < chance and (not is_instance_valid(idle_player) or not idle_player.playing):
                idle_player = audio.play_cue(cue, sprite)
            idle_timer += 1.0
    else:
        idle_timer = 1.0
    post_attack_idle_time = maxf(0.0, post_attack_idle_time - delta)
