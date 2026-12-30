shader_type spatial;
// Miệng hố thiên thạch (view/scars.gd): một tấm trải sát đất, lòng hố và vành đất đều do tính ra (nhìn lệch theo độ sâu, tự lấy sáng).
// INSTANCE_CUSTOM: x số ngẫu nhiên, y còn nóng bao nhiêu, z rõ bao nhiêu, w sâu bao nhiêu (0: chỉ cháy đen, không lõm).
render_mode specular_disabled, cull_disabled, depth_draw_never, world_vertex_coords;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float px = 0.025;
uniform vec2 center = vec2(480.0, 326.0);
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec2 region_pos = vec2(-260.0, -460.0);
varying vec4 k;
float hash(vec2 p) { p = fract(p * vec2(0.3183, 0.3679) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// cách tâm bao xa, méo đi cho khỏi tròn xoe; miệng hố nằm ở 0,46
float away(vec2 p, float seed) {
	float a = atan(p.y, p.x);
	return length(p) * (1.0 + 0.07 * sin(a * 3.0 + seed * 40.0) + 0.05 * sin(a * 7.0 + seed * 91.0));
}
float high(vec2 p, float seed, float deep) {
	float r = away(p, seed);
	float b = min(r / 0.46, 1.0);
	float off = (r - 0.50) / 0.075;   // tự nhân, đừng dùng pow(): số âm mà đưa vào pow() thì chip điện thoại trả về rác, hiện thành ô đen
	float rim = exp(-off * off) * (0.06 + 0.05 * noise(p * 9.0 + seed * 50.0));
	return deep * (-0.26 * (1.0 - b * b) + rim);
}
void vertex() {
	k = INSTANCE_CUSTOM;
	if (k.w > 0.0) VERTEX.y = textureLod(height_map, (VERTEX.xz / px + center - region_pos) / region_size, 0.0).r * px + 0.02;   // uốn theo dốc
	VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * 0.05;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 slip = v.xz / max(v.y, 0.3);
	vec2 p = q;
	for (int i = 0; i < 3; i++) p = q + slip * high(p, k.x, k.w);
	float h = high(p, k.x, k.w);
	const float STEP = 0.03;
	vec3 n = normalize(vec3(h - high(p + vec2(STEP, 0.0), k.x, k.w), STEP, h - high(p + vec2(0.0, STEP), k.x, k.w)));
	float r = away(p, k.x);
	float g = noise(p * 7.0 + k.x * 30.0) * 0.6 + noise(p * 17.0 + k.x * 70.0) * 0.4;
	float an = atan(p.y, p.x);
	// đất cháy: đen ở lòng hố, vành là đất nâu bị hất lên, ngoài nữa là tia muội toả ra
	vec3 c = mix(vec3(0.020, 0.013, 0.010), vec3(0.055, 0.034, 0.022), g);
	c = mix(c, mix(vec3(0.10, 0.058, 0.032), vec3(0.24, 0.145, 0.080), g), k.w * smoothstep(0.36, 0.48, r) * smoothstep(0.66, 0.54, r));
	float ray = noise(vec2(an * 5.0 + k.x * 60.0, 2.0)) * 0.30 + noise(vec2(an * 13.0, k.x * 20.0)) * 0.16;
	float soot = smoothstep(1.0, 0.42, r + ray + (g - 0.5) * 0.2) * 0.85;
	ALPHA = max(smoothstep(0.60, 0.50, r) * mix(0.8, 1.0, k.w), soot) * k.z;
	// than hồng trong kẽ nứt, nguội từ ngoài vào
	float vein = smoothstep(0.20, 0.02, abs(noise(p * 8.0 + k.x * 11.0) - 0.5) * 2.0);
	float hot = k.y * smoothstep(0.55 * k.y + 0.08, 0.0, r);
	EMISSION = (vec3(1.6, 0.34, 0.04) * vein + vec3(0.7, 0.10, 0.01) * k.y) * hot * 1.6;
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
