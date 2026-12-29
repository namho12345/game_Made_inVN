shader_type canvas_item;
// Tô màu địa hình: ghép cỏ, ruộng lúa, đường đất, bờ nước. Chạy một lần lúc vào màn.
// Cỏ và đường vẽ riêng ra hai ảnh trước: gộp cả vào một shader thì GPU điện thoại hết thanh ghi, chậm đi mười lần.
render_mode unshaded, blend_disabled;
#include "terrain_common.gdshaderinc"
uniform sampler2D grass_in : filter_nearest;
uniform sampler2D dirt_in : filter_nearest;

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
	vec3 c = texelFetch(grass_in, ivec2(FRAGCOORD.xy), 0).rgb;
	if (theme == 0) {
		float f = l.w * smoothstep(0.55, 0.8, l.w) * step(0.5, l.z) * smoothstep(0.05, 0.10, l.y) * smoothstep(0.79, 0.74, l.y);
		f *= smoothstep(-150.0, -80.0, p.y);
		c = mix(c, field(p, l.z), f);
		// bờ ruộng
		c = mix(c, vec3(0.42, 0.44, 0.24), l.w * step(0.5, l.z) * smoothstep(0.03, 0.0, abs(l.y - 0.765)) * 0.8);
	}
	c = mix(c, c * vec3(1.12, 1.03, 0.78), smoothstep(18.0, 0.0, r) * (theme == 2 ? 0.0 : 0.6));
	vec3 dc = texelFetch(dirt_in, ivec2(FRAGCOORD.xy), 0).rgb;
	dc *= mix(1.0, 0.72, smoothstep(-8.0, 0.0, r));
	c = mix(c, dc, smoothstep(1.2, -1.2, r) * smoothstep(-2.0, 6.0, wd));
	// chỗ lội: bùn ướt sẫm màu để người chơi nhận ra
	c = mix(c, vec3(0.30, 0.27, 0.19) * (0.8 + 0.4 * noise(p * 0.25)), ford_near(p) * 0.62);
	vec3 sand = theme == 5 ? vec3(0.31, 0.32, 0.25) : theme == 4 ? vec3(0.62, 0.22, 0.07) : theme == 3 ? vec3(0.36, 0.33, 0.21) : theme == 2 ? vec3(0.80, 0.87, 0.95) : (theme == 1 ? vec3(0.52, 0.45, 0.32) : vec3(0.85, 0.74, 0.50));
	c = mix(c, sand * (0.84 + 0.3 * noise(p * 0.4)), smoothstep(15.0, 8.0, wd));
	c = mix(c, sand * vec3(0.35, 0.45, 0.45), smoothstep(3.0, -12.0, wd));
	float sd = slot_dist(p);
	c = mix(c, dc * 0.9, smoothstep(47.0, 34.0, sd + edge_noise(p)) * 0.8);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
