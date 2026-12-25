shader_type canvas_item;
uniform float progress = -1.0;
uniform float intensity = 0.28;
void fragment(){
    float x = UV.x + 0.15 * UV.y - progress;
    float wide = 1.0 - smoothstep(0.02, 0.095, abs(x));
    float thin = 1.0 - smoothstep(0.005, 0.016, abs(x - 0.105));
    COLOR = vec4(1.0, 1.0, 0.93, (wide + thin) * intensity);
}
