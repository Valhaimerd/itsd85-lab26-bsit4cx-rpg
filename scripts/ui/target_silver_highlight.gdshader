shader_type canvas_item;
render_mode unshaded;

uniform bool cancel_hovered = false;

void fragment() {
    float luminance = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 tint = cancel_hovered ? vec3(1.0, 0.18, 0.20) : vec3(0.78, 0.83, 0.90);
    COLOR.rgb = mix(COLOR.rgb, tint * (0.55 + 0.45 * luminance), 0.3);
}
