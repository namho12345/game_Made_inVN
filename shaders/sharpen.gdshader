shader_type canvas_item;
// Làm nét ảnh 3D trước khi vẽ giao diện: nâng tương phản quanh từng điểm ảnh, chỗ đã gắt thì nâng ít để khỏi viền trắng.
render_mode unshaded, blend_disabled;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float power = 0.55;
uniform float grade = 0.0;            // chỉnh màu của mục "Ánh sáng đẹp": tối ngả lam, sáng ngả vàng, bốn góc dịu xuống
void fragment() {
	vec2 p = SCREEN_PIXEL_SIZE;
	vec3 e = texture(screen, SCREEN_UV).rgb;
	vec3 b = texture(screen, SCREEN_UV - vec2(0.0, p.y)).rgb;
	vec3 d = texture(screen, SCREEN_UV - vec2(p.x, 0.0)).rgb;
	vec3 f = texture(screen, SCREEN_UV + vec2(p.x, 0.0)).rgb;
	vec3 h = texture(screen, SCREEN_UV + vec2(0.0, p.y)).rgb;
	vec3 lo = min(e, min(min(b, d), min(f, h)));
	vec3 hi = max(e, max(max(b, d), max(f, h)));
	vec3 room = sqrt(clamp(min(lo, 1.0 - hi) / max(hi, vec3(0.001)), 0.0, 1.0));
	float w = -room.g * mix(0.125, 0.2, power);
	vec3 c = clamp((e + (b + d + f + h) * w) / (1.0 + 4.0 * w), 0.0, 1.0);
	if (grade > 0.0) {
		float y = dot(c, vec3(0.299, 0.587, 0.114));
		vec3 g = mix(c, c * c * (3.0 - 2.0 * c), 0.16);
		g *= mix(vec3(0.93, 0.98, 1.09), vec3(1.02, 1.0, 0.975), smoothstep(0.08, 0.72, y));
		g = mix(vec3(dot(g, vec3(0.299, 0.587, 0.114))), g, 1.07);
		vec2 q = SCREEN_UV - 0.5;
		g *= 1.0 - 0.24 * smoothstep(0.24, 0.62, dot(q, q) * 1.25);
		c = clamp(mix(c, g, grade), 0.0, 1.0);
	}
	COLOR = vec4(c, 1.0);
}
