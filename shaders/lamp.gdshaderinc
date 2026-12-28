// Ánh đèn trong màn đêm: lamps.gd vẽ quầng sáng của mọi ngọn đèn ra một tấm ảnh nhìn từ trên xuống, ở đây chỉ việc tra.
// Bao nhiêu đèn cũng tốn như nhau, và mặt đất, cây, người, nhà cùng nhận một thứ ánh sáng.
uniform sampler2D lamp_map : filter_linear, repeat_disable, hint_default_black;
uniform float lamps = 0.0;            // 0: ban ngày hoặc không bật Ánh sáng đẹp
// 1 m = 40 đơn vị logic; khung (-260, -460) rộng 1480x1360, gốc thế giới ở (480, 326), như trong view3d.gd
vec2 lamp_uv(vec3 w) { return (w.xz * 40.0 + vec2(740.0, 786.0)) / vec2(1480.0, 1360.0); }
// n: pháp tuyến thế giới. Phía quầng sáng đậm dần là phía có đèn, nên chính tấm ảnh cho biết đèn ở hướng nào.
vec3 lamp_light(vec3 w, vec3 n) {
	const vec3 Y = vec3(0.4, 0.4, 0.2);
	const float FAR = 0.012;
	vec2 uv = lamp_uv(w);
	vec3 l = texture(lamp_map, uv).rgb;
	float a = dot(l, Y);
	vec2 g = vec2(dot(texture(lamp_map, uv + vec2(FAR, 0.0)).rgb, Y), dot(texture(lamp_map, uv + vec2(0.0, FAR)).rgb, Y)) - a;
	vec3 to = normalize(vec3(g.x, 0.05 + a * 0.06, g.y));
	float wrap = 0.30 + 0.70 * clamp(dot(n, to) * 0.6 + 0.4, 0.0, 1.0);
	return l * 3.9 * wrap * exp(-max(w.y - 1.5, 0.0) * 0.8) * lamps;
}
