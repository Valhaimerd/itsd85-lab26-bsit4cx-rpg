extends Node
var driver: Node
func _ready() -> void:
    process_physics_priority = 100
func _physics_process(delta: float) -> void:
    if is_instance_valid(driver): driver.finish(delta)
