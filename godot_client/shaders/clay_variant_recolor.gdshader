// Zero-RAM GPU vertex-color recoloring for clay villagers (shares base ArrayMesh across all NPCs!)
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform int role_variant = 0; // 0 = Villager01, 1 = Villager02, 2 = Villager03
uniform vec3 base_skin = vec3(0.69, 0.22, 0.07);
uniform vec3 base_shirt = vec3(0.69, 0.09, 0.04);
uniform vec3 base_pants = vec3(0.04, 0.05, 0.13);
uniform vec3 target_skin = vec3(0.69, 0.22, 0.07);
uniform vec3 target_shirt = vec3(0.69, 0.09, 0.04);
uniform vec3 target_pants = vec3(0.04, 0.05, 0.13);
uniform float taser_flash = 0.0;

varying vec3 v_clay_color;

vec3 remap_zone_color(vec3 orig, vec3 base_ref, vec3 target_col) {
	float orig_lum = max(0.02, orig.r * 0.30 + orig.g * 0.59 + orig.b * 0.11);
	float base_lum = max(0.02, base_ref.r * 0.30 + base_ref.g * 0.59 + base_ref.b * 0.11);
	float shade_ratio = clamp(orig_lum / base_lum, 0.62, 1.25);
	return clamp(target_col * shade_ratio, vec3(0.0), vec3(1.0));
}

void vertex() {
	vec3 c = COLOR.rgb;
	float vy = VERTEX.y;
	vec3 out_col = c;

	// Keep eye sclera (near-white) untouched
	if (!(c.r > 0.85 && c.g > 0.80 && c.b > 0.76)) {
		bool is_shirt = false;
		if (vy >= 0.42 && vy <= 1.08) {
			if (role_variant == 0) {
				is_shirt = (c.r > 0.48 && c.g < 0.14 && c.b < 0.09);
			} else if (role_variant == 1) {
				is_shirt = (c.r > 0.72 && c.g > 0.50 && c.b > 0.30);
			} else {
				is_shirt = (c.r > 0.72 && c.g > 0.28 && c.b < 0.10);
			}
		}

		if (is_shirt) {
			out_col = remap_zone_color(c, base_shirt, target_shirt);
		} else {
			bool is_pants = false;
			if (vy >= 0.10 && vy <= 0.52) {
				if (role_variant == 0) {
					is_pants = (c.b > c.r * 1.8 && c.b > 0.08);
				} else if (role_variant == 1) {
					is_pants = (c.g > c.r * 1.8 && c.g > 0.08);
				} else {
					is_pants = (vy <= 0.46 && c.r >= 0.06 && c.r <= 0.24 && c.g <= 0.10 && c.b <= 0.06);
				}
			}
			if (is_pants) {
				out_col = remap_zone_color(c, base_pants, target_pants);
			} else {
				bool is_skin = (
					c.r >= 0.45 && c.r <= 0.82
					&& c.g >= 0.12 && c.g <= 0.32
					&& c.b >= 0.02 && c.b <= 0.14
					&& (c.g / max(c.r, 0.001)) >= 0.21
				);
				if (is_skin) {
					out_col = remap_zone_color(c, base_skin, target_skin);
				}
			}
		}
	}
	v_clay_color = out_col;
}

void fragment() {
	ALBEDO = v_clay_color;
	ROUGHNESS = 0.78;
	METALLIC = 0.0;
	SPECULAR = 0.28;
	if (taser_flash > 0.01) {
		EMISSION = vec3(0.45, 0.85, 1.0) * (2.4 * taser_flash);
	}
}
