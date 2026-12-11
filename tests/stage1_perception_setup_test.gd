extends SceneTree

const RULES := preload("res://scripts/terrain_perception.gd")
const RENDER := preload("res://scripts/terrain_runtime.gd")

class LegacyScenarios:
    static func get_rules(tier: int) -> Dictionary:
        var old_rules := preload("res://scripts/stages/ancient_forest/stage1_scenarios.gd").get_rules(tier)
        old_rules.erase("outside_darkening")
        return old_rules

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var tier := 2 if "pitch-black" in args else (1 if "dark" in args else 0)
    var stage = load("res://scenes/stages/ancient_forest/Stage1QA.tscn").instantiate()
    stage.difficulty_tier = tier
    if "legacy-rules" in args:
        stage.scenario_rules = LegacyScenarios
    root.add_child(stage)
    await process_frame
    assert(stage.activate_character(0))
    await physics_frame
    assert(stage.perception_overlay != null)
    assert(stage.has_node("SharedPerceptionLighting"))
    var solid = stage.get_node("Terrain/0_10")
    assert((solid.collision_layer & (1 << 19)) != 0)
    stage.set_physics_process(false)
    stage.player.body.global_position = Vector2(1024, 600)
    var body: CharacterBody2D = stage.player.body
    var viewer := body.global_position + Vector2(0, -40)
    var half_angle: float = [70.0, 67.0, 64.0][tier]
    var delay: float = [0.1, 0.2, 0.3][tier]
    assert(stage.get_node("NightAmbient").color.is_equal_approx(Color(0.38, 0.40, 0.50)), "All tiers must use Dim ambient lighting")
    var darkening := stage.perception_overlay.get_node_or_null("OutsideDarkening") as ColorRect
    if tier == 0:
        assert(darkening == null, "Dim must keep its original overlay alone")
    else:
        assert(darkening != null, "The stage must register outside darkening")
        assert(is_equal_approx(darkening.material.get_shader_parameter("strength"), [0.0, 0.4, 0.9][tier]))
        assert(darkening.z_index > stage.get_node("Terrain").z_index and not darkening.z_as_relative)

    stage.perception_facing = 1
    RULES.update(stage, body, -1, 0.04)
    assert(is_equal_approx(stage.perception_delay, delay - 0.04) and stage.perception_expand == 0.0)
    assert(not RULES.sees(stage, viewer, viewer + Vector2(-250, 0)))
    assert(RULES.sees(stage, viewer, viewer + Vector2(45, 0)))
    RULES.update(stage, body, 1, 0.02)
    assert(is_equal_approx(stage.perception_delay, delay - 0.02))
    RULES.update(stage, body, 1, delay - 0.02)
    assert(is_zero_approx(stage.perception_delay) and is_zero_approx(stage.perception_expand))
    RULES.update(stage, body, 1, 0.15)
    assert(is_equal_approx(stage.perception_expand, 0.5))
    RULES.update(stage, body, 1, 0.15)
    assert(is_equal_approx(stage.perception_expand, 1.0))

    var observer: Node = stage.get_node("ProjectilePerception")
    for side: float in [-1.0, 1.0]:
        var inside := viewer + Vector2.from_angle(deg_to_rad((half_angle - 1.0) * side)) * 350
        var outside := viewer + Vector2.from_angle(deg_to_rad((half_angle + 1.0) * side)) * 350
        assert(RULES.sees(stage, viewer, inside) and observer.sees(inside))
        assert(not RULES.sees(stage, viewer, outside) and not observer.sees(outside))

    stage.player.transition = "skill_whirlwind"
    RULES.update(stage, body, -1, 0.0)
    assert(is_equal_approx(stage.perception_delay, delay))
    RENDER.update_perception_overlay(stage, body)
    var material: ShaderMaterial = stage.perception_overlay.material
    assert(is_equal_approx(material.get_shader_parameter("cone_edge"), cos(deg_to_rad(half_angle))))
    assert(material.get_shader_parameter("both_directions"))
    assert(RULES.sees(stage, viewer, viewer + Vector2(-300, 0)) and RULES.sees(stage, viewer, viewer + Vector2(300, 0)))
    stage.player.transition = ""
    RULES.update(stage, body, -1, 0.0)
    assert(not RULES.sees(stage, viewer, viewer + Vector2(-300, 0)), "Ordinary turn wait must resume after Whirlwind")
    assert(not RULES.sees(stage, Vector2(80, 1250), Vector2(80, 1300)), "Solid terrain must block near sight")
    stage.free()
    print("STAGE1_PERCEPTION_SETUP_OK tier=", tier)
    quit()
