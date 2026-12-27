shader_type canvas_item;

uniform float sweep = -1.0;
uniform float strength = 0.6;

void fragment() {
    vec4 art = texture(TEXTURE, UV);
    float distance_to_band = abs(UV.x + 0.32 * UV.y - sweep);
    float band = 1.0 - smoothstep(0.0, 0.045, distance_to_band);
    float bright = smoothstep(0.28, 0.85, art.r);
    art.rgb = mix(art.rgb, vec3(1.0, 0.99, 0.8), band * bright * strength);
    COLOR = art;
}
