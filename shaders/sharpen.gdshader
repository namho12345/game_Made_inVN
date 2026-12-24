shader_type canvas_item;
// Làm nét ảnh 3D trước khi vẽ giao diện: nâng tương phản quanh từng điểm ảnh, chỗ đã gắt thì nâng ít để khỏi viền trắng.
render_mode unshaded, blend_disabled;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float power = 0.55;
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
	COLOR = vec4(clamp((e + (b + d + f + h) * w) / (1.0 + 4.0 * w), 0.0, 1.0), 1.0);
}
