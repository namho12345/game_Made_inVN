shader_type spatial;
render_mode specular_disabled, cull_back;
#include "toon.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : filter_linear_mipmap, repeat_disable;
uniform float px = 0.025;            // 1 đơn vị logic = px mét
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec2 region_pos = vec2(-260.0, -460.0);
uniform int dec_n = 0;
uniform vec4 dec[24];
uniform vec4 dec_col[24];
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
	vec3 em = vec3(0.0);
	vec2 lp = region_pos + UV * region_size;
	for (int i = 0; i < dec_n; i++) {
		vec2 q = lp - dec[i].xy;
		float r = dec[i].z;
		float d = length(q);
		if (d > r * 1.05 + 4.0) continue;
		vec4 k = dec_col[i];
		vec3 kc = k.rgb * k.rgb;
		if (dec[i].w == 1.0) {
			float an = atan(q.y, q.x);
			float rag = d + (sin(an * 5.0 + dec[i].x) + sin(an * 9.0 + dec[i].y)) * r * 0.07;
			c = mix(c, kc, smoothstep(r, r * 0.35, rag) * k.a);
			continue;
		}
		float w = dec[i].w == 3.0 ? 2.4 + 2.0 * k.a : 1.5;
		float line = smoothstep(w, w * 0.45, abs(d - r));
		if (dec[i].w == 2.0) {
			float seg = fract(atan(q.y, q.x) / 6.2832 * 8.0 + TIME * 0.35);
			line = smoothstep(2.6, 1.2, abs(d - r)) * smoothstep(0.02, 0.08, seg) * smoothstep(0.68, 0.62, seg);
		}
		float fill = dec[i].w == 0.0 ? (0.07 + 0.13 * smoothstep(r * 0.72, r, d)) * step(d, r) : 0.0;
		c = mix(c, kc, clamp(line * 0.9 + fill, 0.0, 1.0) * k.a);
		em += kc * line * k.a * 0.55;
	}
	EMISSION = em + c * vec3(0.30, 0.24, 0.16) * smoothstep(0.92, 0.45, n.y) * smoothstep(0.40, 0.12, dot(c, vec3(0.3, 0.6, 0.1))) * shade;   // vách khuất nắng vẫn nhận ánh hắt từ đất, không đen kịt
	ALBEDO = c * vec3(shade, shade, mix(1.0, shade, 0.7));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
