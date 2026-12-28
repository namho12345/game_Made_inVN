shader_type canvas_item;
// Chia các bậc thềm của vùng ruộng bậc thang thành từng thửa có bờ đất: đỏ = thửa ngập nước, lục = lúa non, lam = lúa chín.
// Chỉ máy bàn vẽ, xem view3d.gd _bake.
render_mode unshaded, blend_disabled;
#include "terrain_common.gdshaderinc"
void fragment() {
	vec2 p = region_pos + UV * region_size;
	vec4 l = land(p);
	float f = smoothstep(0.50, 0.70, l.w) * step(0.5, l.z) * smoothstep(0.07, 0.15, l.y) * smoothstep(0.75, 0.67, l.y);
	f *= smoothstep(-260.0, -200.0, p.y) * smoothstep(34.0, 46.0, road_center(p)) * smoothstep(20.0, 34.0, water_dist(p));
	// bờ ngăn chạy ngang bậc, mỗi bậc chia một kiểu
	float wide = 95.0 + 80.0 * hash(vec2(l.z, 3.0));
	float u = (p.x + (p.y + sin(p.y * 0.05) * 9.0) * 0.45) / wide + hash(vec2(l.z, 8.0)) * 7.0;
	f *= smoothstep(2.0, 5.5, min(fract(u), 1.0 - fract(u)) * wide);
	float k = hash(vec2(l.z * 3.1, floor(u) + 0.7));
	COLOR = vec4(f * step(k, 0.50), f * step(0.50, k) * step(k, 0.80), f * step(0.80, k) * step(k, 0.95), 1.0);
}
