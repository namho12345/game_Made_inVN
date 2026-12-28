// Thân của terrain.gdshader và terrain_rich.gdshader. RICH: mục "Ánh sáng đẹp", chỉ máy bàn mới bật.
#include "toon.gdshaderinc"
#include "decals.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : filter_linear_mipmap, repeat_disable;
uniform float px = 0.025;            // 1 đơn vị logic = px mét
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec2 region_pos = vec2(-260.0, -460.0);
uniform float cloud = 0.0;           // bóng mây đậm cỡ nào, 0 là không có
varying float shade;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	// mây to và mờ nên tính theo đỉnh lưới là đủ mịn, rẻ hơn nhiều so với từng điểm ảnh
	shade = 1.0;
	if (cloud > 0.0) {
		vec2 q = (UV * region_size * px + TIME * vec2(0.55, 0.16)) * 0.13;
		shade = 1.0 - cloud * smoothstep(0.50, 0.74, noise(q) * 0.72 + noise(q * 2.7 + 7.0) * 0.28);
	}
	VERTEX.y = texture(height_map, UV).r * px;
	NORMAL = textureLod(normal_map, UV, 0.0).rgb * 2.0 - 1.0;
}
void fragment() {
	vec3 n = texture(normal_map, UV).rgb * 2.0 - 1.0;
	vec3 c = texture(color_map, UV).rgb;
#ifdef RICH
	// vân đất, cỏ, đá nổi khối: lấy chỗ sáng tối của chính ảnh màu làm độ gồ ghề
	const vec3 LUM = vec3(0.35, 0.55, 0.10);
	vec2 e = 1.8 / vec2(textureSize(color_map, 0));
	float dx = dot(texture(color_map, UV + vec2(e.x, 0.0)).rgb - c, LUM);
	float dy = dot(texture(color_map, UV + vec2(0.0, e.y)).rgb - c, LUM);
	n = normalize(n - vec3(dx, 0.0, dy) * 4.6);
#endif
	vec3 em = vec3(0.0);
	vec2 lp = region_pos + UV * region_size;
	decals(lp, TIME, c, em, 1.0);
	EMISSION = em + c * vec3(0.30, 0.24, 0.16) * smoothstep(0.92, 0.45, n.y) * smoothstep(0.40, 0.12, dot(c, vec3(0.3, 0.6, 0.1))) * shade;   // vách khuất nắng vẫn nhận ánh hắt từ đất, không đen kịt
	ALBEDO = c * vec3(shade, shade, mix(1.0, shade, 0.7));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
