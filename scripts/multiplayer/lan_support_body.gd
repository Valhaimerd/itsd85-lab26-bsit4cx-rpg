extends CharacterBody2D

var actor: Node
var oath_left := 0.0
var shield_hp := 0.0
var oath_fx: AnimatedSprite2D
var alive: bool:
    get:
        return is_instance_valid(actor) and actor.mode == "alive" and actor.test_health > 0.0
var health: float:
    get:
        return actor.test_health
    set(value):
        actor.test_health = clampf(value, 0.0, actor.max_health)
var max_health: float:
    get:
        return actor.max_health
