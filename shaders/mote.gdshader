shader_type spatial;
// Vật trôi trong gió (khói bếp, lá rụng, tuyết, tro, tàn lửa, đom đóm, sương): mọi chuyển động tính từ TIME, CPU không phải làm gì.
// Gốc của instance là chỗ sinh ra. INSTANCE_CUSTOM = (pha, nhịp nhanh chậm, cỡ mét, hạt ngẫu nhiên).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float life = 6.0;            // giây cho một đời
uniform vec3 travel = vec3(0.0);     // quãng trôi trong một đời (mét)
uniform float roam = 0.0;            // mỗi đời sinh lệch đi chừng này mét, để không lặp lại
uniform float sway = 0.0;
uniform float sway_w = 1.0;
uniform float grow = 0.0;
uniform float blink = 0.0;
uniform float soft = 0.0;            // 0: hạt gọn, 1: nhoè hết cỡ
uniform int pose = 0;                // 0 quay mặt về máy quay, 1 lá lật xoay, 2 nằm ngang
float hash(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float q = TIME / life * k.y + k.x;
	float ph = fract(q);
	float id = floor(q) + k.w * 91.0;
	vec3 at = MODEL_MATRIX[3].xyz + travel * ph;
	at.xz += (vec2(hash(id), hash(id + 5.3)) - 0.5) * roam;
	float s = TIME * sway_w + k.w * 40.0;
	at += sway * vec3(sin(s), 0.45 * sin(s * 1.7 + 1.0), cos(s * 0.8 + 2.0));
	float a = smoothstep(0.0, 0.16, ph) * smoothstep(1.0, 0.66, ph);
	a *= mix(1.0, smoothstep(0.1, 0.9, sin(TIME * (1.1 + k.w) + k.w * 60.0)), blink);
	float r = a < 0.01 ? 0.0 : k.z * (1.0 + grow * ph);
	COLOR.a *= a;
	vec4 c;
	if (pose == 1) {
		float u = s * 1.9; float w = s * 1.3 + k.w * 20.0;
		vec3 ax = vec3(cos(u), 0.35 * sin(w), sin(u));
		vec3 ay = normalize(cross(ax, vec3(0.45 * sin(w * 1.4), 1.0, 0.45 * cos(w))));
		c = VIEW_MATRIX * vec4(at + (normalize(ax) * VERTEX.x + ay * VERTEX.y) * r, 1.0);
	} else if (pose == 2) {
		c = VIEW_MATRIX * vec4(at + vec3(VERTEX.x * 1.7, 0.0, VERTEX.y) * r, 1.0);
	} else {
		c = VIEW_MATRIX * vec4(at, 1.0);
		c.xy += VERTEX.xy * r;
	}
	POSITION = PROJECTION_MATRIX * c;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a;
	if (pose == 1) {
		a = smoothstep(0.0, 0.14, (1.0 - p.x * p.x) * 0.42 - abs(p.y));
	} else {
		float r = length(p);
		a = smoothstep(1.0, 0.75 - 0.75 * soft, r);
	}
	ALBEDO = COLOR.rgb * COLOR.rgb;
	ALPHA = a * COLOR.a;
}
