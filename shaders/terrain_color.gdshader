shader_type canvas_item;
// Tô màu địa hình: cỏ, ruộng lúa, đường đất, bờ nước, tuyết. Chạy một lần lúc vào màn.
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
vec3 dirt(vec2 p, float d) {
	float n = fbm(p * 0.035 + 20.0);
	vec3 a; vec3 b;
	if (theme == 0) { a = vec3(0.56, 0.40, 0.25); b = vec3(0.79, 0.62, 0.42); }
	else if (theme == 1) { a = vec3(0.44, 0.32, 0.21); b = vec3(0.70, 0.54, 0.36); }
	else if (theme == 3) { a = vec3(0.36, 0.29, 0.20); b = vec3(0.60, 0.49, 0.33); }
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
vec3 field(vec2 p, float idx) {
	// ruộng lúa: mỗi bậc một màu, có hàng lúa chạy dọc
	float k = hash(vec2(idx, 4.0) + floor(p / 260.0));
	float rows = 0.5 + 0.5 * sin((p.y + sin(p.x * 0.02) * 9.0) * 0.75 + noise(p * 0.05) * 3.0);
	vec3 c = k < 0.35 ? vec3(0.72, 0.61, 0.34) : (k < 0.75 ? vec3(0.48, 0.52, 0.29) : vec3(0.61, 0.57, 0.32));
	c *= 0.90 + 0.11 * rows + 0.09 * noise(p * 0.7);
	return c;
}
void fragment() {
	vec2 p = region_pos + UV * region_size;
	vec4 l = land(p);
	float d = road_center(p);
	float r = d + edge_noise(p) - 25.0;
	float wd = water_dist(p);
	vec3 c = grass(p);
	if (theme == 0) {
		float f = l.w * smoothstep(0.55, 0.8, l.w) * step(0.5, l.z) * smoothstep(0.05, 0.10, l.y) * smoothstep(0.79, 0.74, l.y);
		f *= smoothstep(-150.0, -80.0, p.y);
		c = mix(c, field(p, l.z), f);
		// bờ ruộng
		c = mix(c, vec3(0.42, 0.44, 0.24), l.w * step(0.5, l.z) * smoothstep(0.03, 0.0, abs(l.y - 0.765)) * 0.8);
	}
	c = mix(c, c * vec3(1.12, 1.03, 0.78), smoothstep(18.0, 0.0, r) * (theme == 2 ? 0.0 : 0.6));
	vec3 dc = dirt(p, d);
	dc *= mix(1.0, 0.72, smoothstep(-8.0, 0.0, r));
	c = mix(c, dc, smoothstep(1.2, -1.2, r) * smoothstep(-2.0, 6.0, wd));
	// chỗ lội: bùn ướt sẫm màu để người chơi nhận ra
	c = mix(c, vec3(0.30, 0.27, 0.19) * (0.8 + 0.4 * noise(p * 0.25)), ford_near(p) * 0.62);
	vec3 sand = theme == 4 ? vec3(0.62, 0.22, 0.07) : theme == 3 ? vec3(0.36, 0.33, 0.21) : theme == 2 ? vec3(0.80, 0.87, 0.95) : (theme == 1 ? vec3(0.52, 0.45, 0.32) : vec3(0.85, 0.74, 0.50));
	c = mix(c, sand * (0.84 + 0.3 * noise(p * 0.4)), smoothstep(15.0, 8.0, wd));
	c = mix(c, sand * vec3(0.35, 0.45, 0.45), smoothstep(3.0, -12.0, wd));
	float sd = slot_dist(p);
	c = mix(c, dc * 0.9, smoothstep(47.0, 34.0, sd + edge_noise(p)) * 0.8);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
