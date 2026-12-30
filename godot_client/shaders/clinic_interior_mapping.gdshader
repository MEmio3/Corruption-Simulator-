// File: godot_client/shaders/clinic_interior_mapping.gdshader
// Purpose: Spider-Man style 3D Interior Mapping (Parallax Room Projection) shader for inaccessible
//          clinic rooms and the veranda pharmacy dispensary counter!
//          Instead of modeling thousands of hidden 3D bottles, shelves, and hospital beds behind
//          closed glass/grilles, every window is a single 2-triangle quad. The fragment shader
//          traces a view ray into a virtual 3D room box so the room shifts with realistic 3D
//          perspective depth as the player walks past — super fast on low-end GPUs and easy to
//          explain in the CSE370 viva!

shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// One-point perspective interior room image (pharmacy backroom or hospital ward)
uniform sampler2D interior_room_texture : source_color, filter_linear_mipmap, repeat_disable;

// Virtual depth of the room behind the window (0.85 = dispensary backroom, 1.25 = hospital ward)
uniform float room_depth : hint_range(0.25, 2.5) = 0.95;

// Soft indoor brightness & warm hospital fluorescent tube glow
uniform float interior_brightness : hint_range(0.2, 2.5) = 0.95;
uniform float interior_emission : hint_range(0.0, 1.5) = 0.30;

// Subtle glass Fresnel reflection on top (0.04 for open-grille dispensary, ~0.26 for glazed ward windows)
uniform float glass_reflection_strength : hint_range(0.0, 0.7) = 0.22;
uniform vec3 glass_sky_tint : source_color = vec3(0.84, 0.88, 0.90);

varying vec3 local_view_dir;

void vertex() {
	// Build a clean orthonormal right/down/outward basis directly from the vertical window normal
	// (works reliably even when GLB meshes omit tangent arrays!).
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 world_ray = normalize(world_pos - CAMERA_POSITION_WORLD);

	vec3 world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 world_right = normalize(cross(vec3(0.0, 1.0, 0.0), world_n));
	vec3 world_down = normalize(cross(world_right, world_n));

	// In UV space: +X = right (+U), +Y = down (+V), +Z = outward normal toward player
	local_view_dir = vec3(
		dot(world_ray, world_right),
		dot(world_ray, world_down),
		dot(world_ray, world_n)
	);
}

void fragment() {
	// Step 1: Ray enters the window plane inside normalized [0..1] x [0..1] room frame (Z = 0)
	vec3 ray_origin = vec3(UV.x, UV.y, 0.0);
	vec3 ray_dir = normalize(local_view_dir);

	// Step 2: Intersect the view ray against the 5 virtual walls of the interior room box:
	//   Left/Right walls at X = 0 and X = 1
	//   Ceiling/Floor at Y = 0 and Y = 1
	//   Back wall at Z = -room_depth
	float tx = (ray_dir.x > 0.0001) ? ((1.0 - ray_origin.x) / ray_dir.x)
	         : ((ray_dir.x < -0.0001) ? (-ray_origin.x / ray_dir.x) : 999.0);
	float ty = (ray_dir.y > 0.0001) ? ((1.0 - ray_origin.y) / ray_dir.y)
	         : ((ray_dir.y < -0.0001) ? (-ray_origin.y / ray_dir.y) : 999.0);
	float tz = (ray_dir.z < -0.0001) ? (-room_depth / ray_dir.z) : 999.0;

	// Step 3: Nearest wall hit gives exact 3D point inside the virtual room!
	float hit_dist = min(tz, min(tx, ty));
	vec3 hit_pos = ray_origin + ray_dir * hit_dist;

	// Step 4: Project the 3D virtual room hit cleanly onto our one-point perspective interior image!
	// Deeper points pull smoothly toward image center (0.5, 0.5) matching true perspective foreshortening.
	float depth_fraction = clamp(-hit_pos.z / max(room_depth, 0.01), 0.0, 1.0);
	vec2 centered = hit_pos.xy - vec2(0.5);
	vec2 sample_uv = vec2(0.5) + centered * mix(1.0, 0.68, depth_fraction * 0.70);
	sample_uv = clamp(sample_uv, vec2(0.01), vec2(0.99));

	vec3 room_color = texture(interior_room_texture, sample_uv).rgb * interior_brightness;

	// Subtle corner depth falloff so virtual side walls & ceiling feel genuinely three-dimensional
	float depth_shade = mix(1.0, 0.78, depth_fraction);
	float side_shade = (hit_dist < tz - 0.001) ? 0.88 : 1.0;
	room_color *= depth_shade * side_shade;

	// Step 5: Subtle Schlick Fresnel sky glint on outer glass at grazing angles
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float reflect_mix = clamp(fresnel * glass_reflection_strength, 0.0, 0.60);

	ALBEDO = mix(room_color, glass_sky_tint, reflect_mix);
	EMISSION = room_color * interior_emission;
	ROUGHNESS = mix(0.35, 0.08, glass_reflection_strength);
	METALLIC = 0.0;
}
