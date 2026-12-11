extends "res://scripts/warrior_test_enemy.gd"

const ROOT_EFFECT_OFFSET := Vector2(0, -50)

var qa: Node
var root_left := 0.0
var stun_left := 0.0
var poison_left: float:
    get:
        var status = get_node_or_null("MonsterPoisonStatus")
        return status.remaining if status else 0.0
    set(value):
        var status = get_node_or_null("MonsterPoisonStatus")
        if status and value <= 0.0:
            status.stacks.clear()
var regen_per_second := 0.0
var facing_direction := -1
var root_fx: AnimatedSprite2D
var stun_fx: AnimatedSprite2D
var patrol := false
var patrol_origin := 0.0
var patrol_direction := 1.0

func _ready() -> void:
    super._ready()
    patrol_origin = global_position.x

func attach_qa(owner_qa: Node) -> void:
    qa = owner_qa
    add_to_group("rogue_test_enemies")

func apply_root(duration: float) -> void:
    var first := root_left <= 0.0
    root_left = duration
    if first:
        root_fx = preload("res://scripts/shared_root_visual.gd").attach(self)

func apply_stun(duration: float) -> void:
    stun_left = duration
    if not is_instance_valid(stun_fx):
        stun_fx = qa._make_effect("stun")
        stun_fx.scale *= 1.4
        add_child(stun_fx)
        stun_fx.position = Vector2(0, -95)
        stun_fx.play("stun")

func apply_poison(duration: float) -> void:
    preload("res://scripts/monster_received_poison.gd").apply_to(self, duration)

func receive_ongoing_test_damage(amount: float) -> void:
    if not alive:
        return
    health = maxf(0.0, health - amount)
    if health <= 0.0:
        alive = false
        defeated.emit()

func reset_fixture() -> void:
    super.reset_fixture()
    root_left = 0.0
    stun_left = 0.0
    poison_left = 0.0
    if is_instance_valid(root_fx):
        root_fx.queue_free()
    if is_instance_valid(stun_fx):
        stun_fx.queue_free()

func _process(delta: float) -> void:
    super._process(delta)
    if not alive:
        if is_instance_valid(root_fx): root_fx.queue_free()
        root_fx = null
        root_left = 0.0
        stun_left = 0.0
        poison_left = 0.0
    if patrol and alive and root_left <= 0.0 and stun_left <= 0.0:
        position.x += patrol_direction * 45.0 * (0.5 if slow_left > 0.0 else 1.0) * delta
        if absf(global_position.x - patrol_origin) >= 80.0:
            patrol_direction *= -1.0
    if root_left > 0.0:
        root_left = maxf(0.0, root_left - delta)
        if root_left == 0.0 and is_instance_valid(root_fx):
            root_fx.queue_free()
            root_fx = null
    if stun_left > 0.0:
        stun_left = maxf(0.0, stun_left - delta)
        if stun_left == 0.0 and is_instance_valid(stun_fx):
            stun_fx.queue_free()
    if alive and poison_left <= 0.0:
        health = minf(MAX_HEALTH, health + regen_per_second * delta)
    queue_redraw()
