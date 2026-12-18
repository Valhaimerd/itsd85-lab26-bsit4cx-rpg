extends TextureRect

# The 220 × 85 party panel has a fixed bronze rim around this opening.
const PARTY_OPENING := Rect2(12, 12, 64, 61)
const PARTY_STEPS := Vector2(3, 5)

static var mask_shader: Shader

static func create_mask() -> ShaderMaterial:
    if mask_shader == null:
        mask_shader = Shader.new()
        mask_shader.code = """shader_type canvas_item;
uniform vec2 card_size;
uniform vec2 corner_steps;
varying vec2 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
    vec2 edge = min(local_pos, card_size - local_pos);
    if ((edge.x < corner_steps.x && edge.y < corner_steps.y) ||
        (edge.y < corner_steps.x && edge.x < corner_steps.y)) {
        discard;
    }
}"""
    var mask := ShaderMaterial.new()
    mask.shader = mask_shader
    return mask

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    material = create_mask()
    resized.connect(_fit_mask)

func _fit_mask() -> void:
    material.set_shader_parameter("card_size", size)
    material.set_shader_parameter("corner_steps", Vector2(0.10, 0.16) * size.x)

func fit_party_panel(origin := Vector2.ZERO) -> void:
    position = origin + PARTY_OPENING.position
    size = PARTY_OPENING.size
    material.set_shader_parameter("corner_steps", PARTY_STEPS)
