shader_type canvas_item;
render_mode unshaded;

void fragment() {
    float luminance = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 silver = vec3(0.78, 0.83, 0.90) * (0.55 + 0.45 * luminance);
    COLOR.rgb = mix(COLOR.rgb, silver, 0.3);
}
