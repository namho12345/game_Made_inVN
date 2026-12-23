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
void vertex() {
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
	EMISSION = em;
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
