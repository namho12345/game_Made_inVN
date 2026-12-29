// Dùng chung cho bước tính độ cao và bước tô màu địa hình. Toạ độ p theo mặt phẳng logic (960×640).
uniform vec2 region_pos = vec2(-260.0, -460.0);
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec4 seg[40];            // đoạn đường: a.xy, b.xy
uniform int seg_n = 0;
uniform vec4 water[8];           // đoạn sông hồ: a.xy, b.xy
uniform float water_r[8];
uniform int water_n = 0;
uniform vec2 slots[20];
uniform int slot_n = 0;
uniform float road_extra = 0.0;  // đường rộng thêm mỗi bên (so với nửa bề ngang gốc 25)
uniform int theme = 0;           // 0 ruộng bậc thang, 1 rừng tre, 2 núi tuyết, 3 đầm lầy, 4 núi lửa, 5 rừng già
uniform vec4 ford = vec4(-9e3);  // đoạn đường thấp bị ngập khi nước dâng: a.xy, b.xy

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 71.7)); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { s += a * noise(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= 0.5; }
	return s;
}
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a; float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
	return length(p - a - ab * t);
}
// tim đường, góc cua bo tròn
float road_center(vec2 p) {
	float d = 1e5;
	for (int i = 0; i < seg_n; i++) d = smin(d, seg_dist(p, seg[i].xy, seg[i].zw), 16.0);
	return max(d - road_extra, 0.0);
}
float edge_noise(vec2 p) { return (fbm(p * 0.05) - 0.5) * 12.0 + (noise(p * 0.3) - 0.5) * 3.0; }
float water_dist(vec2 p) {
	float d = 1e5;
	for (int i = 0; i < water_n; i++) d = smin(d, seg_dist(p, water[i].xy, water[i].zw) - water_r[i], 20.0);
	return d + (fbm(p * 0.045 + 4.0) - 0.5) * 16.0;
}
float slot_dist(vec2 p) {
	float d = 1e5;
	for (int i = 0; i < slot_n; i++) d = min(d, length(p - slots[i]));
	return d;
}
float ford_near(vec2 p) { return smoothstep(52.0, 30.0, seg_dist(p, ford.xy, ford.zw) + (noise(p * 0.08) - 0.5) * 12.0); }
// bậc thềm: trả về (độ cao, vị trí trong bậc 0..1, số bậc)
vec3 terrace(float h, float step_h, float sharp) {
	float t = h / step_h; float f = fract(t);
	return vec3(step_h * (floor(t) + smoothstep(sharp, 0.995, f)), f, floor(t));
}
// x = độ cao, y = vị trí trong bậc, z = số bậc, w = mức "là ruộng/thềm"
vec4 land(vec2 p) {
	float d = road_center(p);
	float wd = water_dist(p);
	float sd = slot_dist(p);
	float n = fbm(p * 0.0085 + float(theme) * 17.0);
	float open = smoothstep(46.0, 130.0, d) * smoothstep(50.0, 105.0, sd) * smoothstep(12.0, 95.0, wd);
	float raw = open * (10.0 + n * (theme == 2 ? 105.0 : (theme == 3 ? 34.0 : (theme == 4 ? 96.0 : 80.0))));
	// núi phía bắc và hai bên
	float north = smoothstep(70.0, -330.0, p.y);
	raw += pow(north, 1.25) * (theme == 2 ? 460.0 : (theme == 3 ? 150.0 : (theme == 4 ? 420.0 : 300.0))) * (0.45 + fbm(p * 0.006 + 30.0)) * smoothstep(20.0, 120.0, d) * smoothstep(8.0, 120.0, wd);
	float side = max(smoothstep(-20.0, -240.0, p.x), smoothstep(985.0, 1200.0, p.x));
	raw += side * 130.0 * (0.4 + n) * smoothstep(60.0, 300.0, d);   // thoai xa đường, kẻo đồi che mất khúc đường ra vào trên màn hình dài
	float south = smoothstep(650.0, 800.0, p.y);
	raw = mix(raw, raw * 0.35, south);
	float sh = theme == 2 || theme == 4 ? 30.0 : (theme == 1 ? 21.0 : (theme == 5 ? 18.0 : 15.0));
	vec3 t = terrace(raw + (noise(p * 0.03) - 0.5) * 5.0 * open, sh, theme == 0 ? 0.80 : 0.70);
	float rough = theme == 2 ? 0.45 : (theme == 3 ? 0.65 : (theme == 4 ? 0.35 : (theme == 5 ? 0.55 : 0.12)));
	float h = mix(t.x, raw, rough * open + north * 0.25);
	// lề đường cao hơn lòng đường
	h = max(h, 0.0) + 6.5 * smoothstep(20.0, 33.0, d + edge_noise(p) * 0.5);
	// nền phẳng dưới tháp
	h = mix(h, 8.0, smoothstep(66.0, 38.0, sd) * smoothstep(26.0, 34.0, d));
	// chỗ lội: thấp hơn đường thường một chút
	h = mix(h, -7.5, ford_near(p));
	// lòng sông
	h = mix(h, -20.0, smoothstep(9.0, -11.0, wd));
	h += (noise(p * 0.11) - 0.5) * 2.2 * smoothstep(24.0, 50.0, d) * smoothstep(30.0, 60.0, sd);
	return vec4(h, t.y, t.z, open);
}
