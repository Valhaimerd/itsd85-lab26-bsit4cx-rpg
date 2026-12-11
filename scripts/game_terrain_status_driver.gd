extends Node
var player: Node
var before := Vector2.ZERO
var vertical_before := 0.0
var suspended := false
func _ready() -> void:
    process_physics_priority = -100
    var post := Node.new()
    post.set_script(load("res://scripts/game_terrain_status_post.gd"))
    post.driver = self
    add_child(post)
func _physics_process(delta: float) -> void:
    if not is_instance_valid(player) or not is_instance_valid(player.body): return
    before = player.body.global_position
    vertical_before = player.body.velocity.y
    var stun = player.get_node_or_null("MonsterQAStun")
    if stun and stun.advance(delta):
        suspended = player.is_physics_processing()
        if suspended: player.set_physics_process(false)
func finish(delta: float) -> void:
    if not is_instance_valid(player): return
    if suspended:
        player.set_physics_process(true)
        suspended = false
        if player.has_method("_update_camera"):
            player._update_camera()
        return
    var root_status = player.get_node_or_null("MossRoot")
    if root_status and root_status.remaining > 0 and player.mode == "alive":
        player.body.global_position.x = before.x
        player.body.velocity.x = 0
        if vertical_before >= 0 and player.body.velocity.y < 0: player.body.velocity.y = 0
        player.dash_left = 0
    var knockback = player.get_node_or_null("TrollKnockback")
    if knockback: knockback.advance(delta)
