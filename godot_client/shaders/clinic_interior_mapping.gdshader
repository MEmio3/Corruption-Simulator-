// File: godot_client/shaders/clinic_interior_mapping.gdshader
// Purpose: True Spider-Man style 3D Interior Mapping (Per-Pixel Ray-Box Pinhole Projection)
//          for inaccessible clinic rooms, the veranda pharmacy counter, and the B19 cold-store!
//
// How it works (easy to explain in CSE370 viva!):
//   1. Each window is a single 2-triangle quad — zero hidden 3D bottles, shelves, or beds.
//   2. For every pixel, we cast the exact 3D camera view ray into a virtual 3D room box
//      behind the glass (left wall X=0, right wall X=1, ceiling Y=0, floor Y=1, back wall Z=-depth).
//   3. We intersect the ray with the nearest of the 5 virtual walls to find the exact 3D hit point.
//   4. We reproject that 3D hit point using exact pinhole-camera perspective onto the calibrated
//      1-point perspective room photograph (using `back_wall_rect` matching the photo's 4 back
//      corners), so shelves, ceiling lights, and floors stay 100% rigid in 3D as you walk around!

shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// 1-point perspective interior room image (calibrated so front border=[0..1], back wall=back_wall_rect)
uniform sampler2D interior_room_texture : source_color, filter_linear_mipmap, repeat_disable;

// Exact [left, top, right, bottom] UV coordinates of the back wall inside the room photo
uniform vec4 back_wall_rect = vec4(0.28, 0.28, 0.72, 0.72);

// Virtual room depth in normalized window-height units (1.5..2.2 gives strong, true 3D parallax!)
uniform float room_depth : hint_range(0.5, 3.5) = 1.85;

// Aspect ratio of the window opening (width / height), keeps virtual room cube undistorted
uniform float window_aspect : hint_range(0.4, 3.0) = 1.0;

// Indoor room lighting & self-illumination (fluorescent tubes inside unlit/shaded rooms)
uniform float interior_brightness : hint_range(0.2, 2.5) = 1.05;
uniform float interior_emission : hint_range(0.0, 1.5) = 0.42;

// Outer glass Fresnel sky glint (low for open-grille dispensary, higher for glazed ward windows)
uniform float glass_reflection_strength : hint_range(0.0, 0.7) = 0.22;
uniform vec3 glass_sky_tint : source_color = vec3(0.84, 0.90, 0.93);

varying vec3 v_world_pos;
varying vec3 v_world_n;
varying vec3 v_world_right;
varying vec3 v_world_down;

void vertex() {
	// Pass world position & window orthonormal axes so fragment() computes exact per-pixel rays
	// (no quad-interpolation warping even when standing right up against the glass!).
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_right = normalize(cross(vec3(0.0, 1.0, 0.0), v_world_n));
	v_world_down = normalize(cross(v_world_right, v_world_n));
}

void fragment() {
	// Step 1: Exact per-pixel view ray entering the window in local [0..1] x [0..1] room space
	vec3 world_ray = normalize(v_world_pos - CAMERA_POSITION_WORLD);
	vec3 ray_origin = vec3(UV.x, UV.y, 0.0);

	// Convert world ray into virtual room space (adjust X by window_aspect so wide windows stay 3D-true)
	vec3 ray_dir = vec3(
		dot(world_ray, v_world_right) / max(window_aspect, 0.25),
		dot(world_ray, v_world_down),
		dot(world_ray, v_world_n)
	);
	ray_dir = normalize(ray_dir);

	// Step 2: Intersect ray against all 5 virtual walls of the interior 3D room box
	//   Left wall X=0, Right wall X=1, Ceiling Y=0, Floor Y=1, Back wall Z=-room_depth
	float tx = (ray_dir.x > 0.0001)  ? ((1.0 - ray_origin.x) / ray_dir.x)
	         : ((ray_dir.x < -0.0001) ? (-ray_origin.x / ray_dir.x) : 999.0);
	float ty = (ray_dir.y > 0.0001)  ? ((1.0 - ray_origin.y) / ray_dir.y)
	         : ((ray_dir.y < -0.0001) ? (-ray_origin.y / ray_dir.y) : 999.0);
	float tz = (ray_dir.z < -0.0001) ? (-room_depth / ray_dir.z) : 999.0;

	// Step 3: Nearest intersection gives exact 3D point inside the virtual room!
	float hit_dist = min(tz, min(tx, ty));
	vec3 hit_pos = ray_origin + ray_dir * hit_dist;
	float u_depth = clamp(-hit_pos.z / max(room_depth, 0.01), 0.0, 1.0);

	// Step 4: Exact hyperbolic pinhole-camera reprojection onto the 1-point room photograph!
	//   At u_depth = 0 (window glass): frame spans full [0..1] x [0..1]
	//   At u_depth = 1 (back wall):    frame shrinks strictly to back_wall_rect (bx0..bx1, by0..by1)
	//   In between: true 1/(f + z) perspective foreshortening locks every shelf & tile rigidly in 3D!
	float bx0 = back_wall_rect.x;
	float by0 = back_wall_rect.y;
	float bx1 = back_wall_rect.z;
	float by1 = back_wall_rect.w;
	float w_back = max(bx1 - bx0, 0.05);
	float h_back = max(by1 - by0, 0.05);

	float scale_x = w_back / mix(w_back, 1.0, u_depth);
	float scale_y = h_back / mix(h_back, 1.0, u_depth);
	float kx = (1.0 - scale_x) / max(1.0 - w_back, 0.001);
	float ky = (1.0 - scale_y) / max(1.0 - h_back, 0.001);

	float u_min = bx0 * kx;
	float u_max = 1.0 - (1.0 - bx1) * kx;
	float v_min = by0 * ky;
	float v_max = 1.0 - (1.0 - by1) * ky;

	vec2 sample_uv = vec2(
		mix(u_min, u_max, clamp(hit_pos.x, 0.0, 1.0)),
		mix(v_min, v_max, clamp(hit_pos.y, 0.0, 1.0))
	);
	sample_uv = clamp(sample_uv, vec2(0.005), vec2(0.995));

	vec3 room_color = texture(interior_room_texture, sample_uv).rgb * interior_brightness;

	// Subtle 3D depth shading + soft inner room-corner ambient occlusion
	float edge_x = abs(hit_pos.x - 0.5) * 2.0;
	float edge_y = abs(hit_pos.y - 0.5) * 2.0;
	float corner_ao = 1.0 - 0.16 * pow(max(edge_x, edge_y), 4.0) * u_depth;
	float depth_shade = mix(1.0, 0.84, u_depth);
	room_color *= corner_ao * depth_shade;

	// Step 5: Outer glass Fresnel sky reflection sitting strictly on the Z=0 window plane
	//   (Separating glass glint at Z=0 from room depth at Z=-room_depth doubles the 3D glass feel!)
	float fresnel = pow(1.0 - clamp(abs(dot(v_world_n, -world_ray)), 0.0, 1.0), 3.2);
	float reflect_mix = clamp(fresnel * glass_reflection_strength, 0.0, 0.62);

	ALBEDO = mix(room_color, glass_sky_tint, reflect_mix);
	EMISSION = room_color * interior_emission;
	ROUGHNESS = mix(0.30, 0.05, glass_reflection_strength);
	METALLIC = 0.0;
}
