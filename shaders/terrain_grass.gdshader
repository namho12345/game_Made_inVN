shader_type canvas_item;
// Nền cỏ, tuyết, đất núi lửa: ảnh trung gian cho terrain_color.gdshader.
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
vec3 grass(vec2 p) {
	float big = fbm(p * 0.006 + 3.0);
	float mid = fbm(p * 0.022 + 9.0);
	vec3 a; vec3 b; vec3 hi; vec3 lo;
	if (theme == 0) { a = vec3(0.37, 0.42, 0.23); b = vec3(0.50, 0.52, 0.30); hi = vec3(0.64, 0.59, 0.37); lo = vec3(0.28, 0.35, 0.21); }
	else if (theme == 1) { a = vec3(0.25, 0.33, 0.20); b = vec3(0.38, 0.43, 0.26); hi = vec3(0.50, 0.48, 0.31); lo = vec3(0.17, 0.25, 0.17); }
	else if (theme == 3) { a = vec3(0.24, 0.29, 0.18); b = vec3(0.35, 0.38, 0.22); hi = vec3(0.46, 0.43, 0.26); lo = vec3(0.15, 0.20, 0.15); }
	else if (theme == 5) { a = vec3(0.165, 0.245, 0.205); b = vec3(0.265, 0.345, 0.245); hi = vec3(0.40, 0.43, 0.31); lo = vec3(0.115, 0.175, 0.175); }
	else if (theme == 4) { a = vec3(0.235, 0.215, 0.215); b = vec3(0.34, 0.30, 0.285); hi = vec3(0.45, 0.375, 0.325); lo = vec3(0.155, 0.145, 0.155); }
	else { a = vec3(0.74, 0.82, 0.92); b = vec3(0.93, 0.96, 1.0); hi = vec3(1.0, 1.0, 1.0); lo = vec3(0.58, 0.69, 0.84); }
	vec3 c = mix(a, b, smoothstep(0.28, 0.68, big));
	c = mix(c, hi, smoothstep(0.52, 0.75, mid) * 0.55);
	c = mix(c, lo, smoothstep(0.46, 0.24, mid) * 0.6);
	if (theme != 2) {
		// mảng cỏ úa và đất trống để nền không xanh đều một màu
		float dry = smoothstep(0.54, 0.70, fbm(p * 0.016 + 40.0));
		c = mix(c, theme == 0 ? vec3(0.62, 0.53, 0.33) : (theme == 4 ? vec3(0.47, 0.36, 0.30) : vec3(0.44, 0.38, 0.25)), dry * 0.55);
	}
	if (theme == 2) {
		float patchy = smoothstep(0.60, 0.70, fbm(p * 0.03 + 60.0));
		c = mix(c, mix(vec3(0.38, 0.42, 0.28), vec3(0.52, 0.50, 0.36), noise(p * 0.3)), patchy * 0.75);
	}
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float ang = 0.5 * (noise(p * 0.015 + fi * 5.0) - 0.5) + (fi - 1.0) * 0.3;
		vec2 q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * p + fi * 13.7;
		vec2 g = vec2(q.x * 0.34, q.y * 0.11 + hash(vec2(floor(q.x * 0.34), fi)) * 7.0);
		vec2 f = fract(g); float r = hash(floor(g) + fi * 31.0);
		float blade = smoothstep(0.5, 0.12, abs(f.x - 0.5) / max(0.12, f.y)) * smoothstep(1.0, 0.8, f.y);
		c = mix(c, mix(c * 0.76, c * 1.2, r), blade * (theme == 2 || theme == 4 ? 0.12 : 0.36) * step(0.35, r));
	}
	if (theme == 4) {
		// khe nứt còn đỏ lửa
		vec3 v = cells(p * 0.021 + (noise(p * 0.05) - 0.5) * 0.5);
		float hot = smoothstep(0.52, 0.66, fbm(p * 0.011 + 80.0));
		float e = v.y - v.x;
		c = mix(c, vec3(0.10, 0.07, 0.07), smoothstep(0.10, 0.03, e) * 0.8);
		c = mix(c, vec3(1.0, 0.42, 0.08), smoothstep(0.045, 0.012, e) * hot);
	}
	return c;
}
void fragment() { COLOR = vec4(clamp(grass(region_pos + UV * region_size), 0.0, 1.0), 1.0); }
