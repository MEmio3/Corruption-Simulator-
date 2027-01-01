// File: godot_client/shaders/distant_countryside_vista.gdshader
// The outer meadow gives way to paddies, raised earthen dividers and
// alluvial banks. Reuse the village textures at the first row of fields.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D meadow_field : filter_linear, repeat_disable;
uniform sampler2D grass_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D meadow_detail_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D earth_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 ground;
varying float eye_distance;

// Project textures from world space so adjacent pieces share their grain.
void vertex()
{
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye_distance = distance(CAMERA_POSITION_WORLD, ground);
}

// Small offsets in the field dividers follow the slope of the land.
void fragment()
{
	vec2 point = ground.xz;
	vec2 outside = abs(point) - vec2(190.0, 115.0);
	float distance_out = max(outside.x, outside.y);
	vec2 size = vec2(textureSize(meadow_field, 0));
	vec2 field_uv = ((point / vec2(380.0, 230.0) + 0.5) * (size - 1.0) + 0.5) / size;
	vec4 field = texture(meadow_field, field_uv);
	float warmth = smoothstep(0.04, 0.94, field.b);
	vec3 leaf = texture(grass_albedo_texture, point * 0.40).rgb;
	vec2 diagonal = mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * point;
	vec3 thatch = texture(meadow_detail_albedo_texture, diagonal * 0.28).rgb;
	vec3 meadow = mix(leaf, thatch, 0.12 + warmth * 0.56);
	meadow *= mix(vec3(0.47, 0.88, 1.09), vec3(1.27, 1.01, 0.82), warmth);
	meadow *= mix(0.81, 1.03, field.a) * mix(0.80, 1.06, smoothstep(12.0, 34.0, eye_distance));
	vec3 earth = texture(earth_albedo_texture, point / 3.55).rgb * vec3(0.62, 0.70, 0.79);
	meadow = mix(earth, meadow, smoothstep(0.06, 0.94, field.g));

	vec2 across = mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * point;
	vec2 plots = (across + 1.14 * sin(across.yx * 0.052)) / vec2(19.0, 9.0);
	float seed = fract(dot(floor(plots), vec2(0.417, 0.673)));
	vec2 edges = abs(fract(plots + 0.50) - 0.50) * vec2(19.0, 9.0);
	float ridge = min(edges.x, edges.y);
	float bund = 1.0 - smoothstep(0.06, 0.34 + min(fwidth(ridge), 0.75), ridge);
	vec3 crop = mix(vec3(0.058, 0.112, 0.026), vec3(0.175, 0.196, 0.050), seed);
	crop += vec3(0.092, 0.012, 0.01) * smoothstep(0.80, 1.0, seed);
	crop *= clamp(0.70 + thatch.g * 2.1, 0.72, 1.34);
	crop = mix(crop, earth * 0.77, 0.85 * bund);
	vec3 surface = mix(meadow, crop, smoothstep(12.0, 23.0, distance_out));
	float bank = 1.0 - smoothstep(-0.46, -0.08, ground.y);
	vec3 pebbles = texture(sand_albedo_texture, point * 0.24).rgb;
	ALBEDO = mix(surface, mix(earth, pebbles, 0.68) * 0.74, bank);
	ROUGHNESS = 0.92;
}
