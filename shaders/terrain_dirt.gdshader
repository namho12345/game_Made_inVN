shader_type canvas_item;
// Đường đất lát đá: ảnh trung gian cho terrain_color.gdshader.
render_mode unshaded, blend_disabled;
#include "terrain_common.gdshaderinc"

vec3 cells(vec2 p) {
	vec2 g = floor(p); float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = g + vec2(float(x), float(y));
		float d = length(p - c - hash2(c) * 0.8 - 0.1);
		if (d < d1) { d2 = d1; d1 = d; id = hash(c + 3.1); } else if (d < d2) { d2 = d; }
	}
	return vec3(d1, d2, id);
}
vec3 dirt(vec2 p, float d) {
	float n = fbm(p * 0.035 + 20.0);
	vec3 a; vec3 b;
	if (theme == 0) { a = vec3(0.56, 0.40, 0.25); b = vec3(0.79, 0.62, 0.42); }
	else if (theme == 1) { a = vec3(0.44, 0.32, 0.21); b = vec3(0.70, 0.54, 0.36); }
	else if (theme == 3) { a = vec3(0.36, 0.29, 0.20); b = vec3(0.60, 0.49, 0.33); }
	else if (theme == 5) { a = vec3(0.33, 0.265, 0.225); b = vec3(0.565, 0.475, 0.385); }
	else if (theme == 4) { a = vec3(0.47, 0.35, 0.29); b = vec3(0.70, 0.55, 0.44); }
	else { a = vec3(0.50, 0.48, 0.50); b = vec3(0.74, 0.72, 0.74); }
	vec3 c = mix(a, b, smoothstep(0.2, 0.75, n * 0.75 + 0.32 * smoothstep(24.0, 2.0, d)));
	float wob = (noise(p * 0.03) - 0.5) * 5.0;
	c *= 1.0 - 0.16 * smoothstep(3.0, 0.0, abs(d - 10.0 + wob) - 1.6) * (0.5 + noise(p * 0.1));
	// đá lát lác đác thành mảng
	vec3 v = cells(p * 0.085);
	float pave = smoothstep(0.5, 0.62, fbm(p * 0.018 + 50.0) + (theme == 2 ? 0.14 : 0.0));
	float slab = smoothstep(0.05, 0.13, v.y - v.x);
	vec3 sc = mix(vec3(0.54, 0.49, 0.42), vec3(0.74, 0.68, 0.58), v.z) * (0.92 + 0.16 * noise(p * 0.5));
	if (theme == 2) sc = mix(vec3(0.56, 0.59, 0.66), vec3(0.78, 0.81, 0.88), v.z);
	c = mix(c, mix(c * 0.6, sc, slab), pave * 0.85);
	vec3 s = cells(p * 0.13 + 9.0);
	c = mix(c, vec3(0.66, 0.60, 0.51) * (0.75 + 0.5 * s.z), smoothstep(0.24, 0.18, s.x) * step(0.93, s.z) * 0.7 * (1.0 - pave));
	return c * (0.92 + 0.16 * noise(p * 0.5));
}
void fragment() {
	vec2 p = region_pos + UV * region_size;
	COLOR = vec4(clamp(dirt(p, road_center(p)), 0.0, 1.0), 1.0);
}
