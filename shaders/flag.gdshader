shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 col : source_color = vec3(0.8, 0.2, 0.15);
#include "toon.gdshaderinc"
#include "lamp.gdshaderinc"
void vertex() {
	float k = UV.x;
	float ph = TIME * 6.0 - k * 5.5 + MODEL_MATRIX[3].x;
	VERTEX.z += sin(ph) * 0.055 * k;
	VERTEX.y += sin(ph * 0.7) * 0.02 * k - k * k * 0.03;
	NORMAL = normalize(vec3(cos(ph) * 0.9 * k, 0.25, 1.0));
}
// Cờ hội ngũ sắc: năm ô vuông lồng nhau, ba mép có tua răng cưa. col = màu riêng của trụ, viền ngoài và ô giữa.
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float m = max(p.x, p.y);
	float along = p.x > p.y ? UV.y : UV.x;
	bool mast = UV.x < 0.5 && p.x > p.y;
	if (!mast && m > 0.84 + 0.16 * (1.0 - abs(fract(along * 7.0) - 0.5) * 2.0)) discard;
	vec3 a = col;
	a = mix(a, vec3(0.78, 0.50, 0.08), step(m, 0.68));
	a = mix(a, vec3(0.07, 0.24, 0.11), step(m, 0.53));
	a = mix(a, vec3(0.84, 0.76, 0.58), step(m, 0.38));
	a = mix(a, col, step(m, 0.22));
	ALBEDO = a;
	EMISSION = a * 0.08;
	if (lamps > 0.0) EMISSION += a * (0.12 + lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 1.0, 0.0)) * 0.8);   // màn đêm vẫn nhận ra màu cờ
}
