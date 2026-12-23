shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 col : source_color = vec3(0.8, 0.2, 0.15);
#include "toon.gdshaderinc"
void vertex() {
	float k = UV.x;
	float ph = TIME * 6.0 - k * 5.5 + MODEL_MATRIX[3].x;
	VERTEX.z += sin(ph) * 0.055 * k;
	VERTEX.y += sin(ph * 0.7) * 0.02 * k - k * k * 0.03;
	NORMAL = normalize(vec3(cos(ph) * 0.9 * k, 0.25, 1.0));
}
void fragment() {
	vec2 c = (UV - vec2(0.46, 0.5)) * vec2(1.6, 1.0);
	float r = length(c);
	vec3 a = mix(col, vec3(0.86, 0.55, 0.09), smoothstep(0.02, 0.0, abs(r - 0.24) - 0.05));
	a = mix(a, vec3(0.86, 0.55, 0.09), step(0.90, max(abs(UV.y - 0.5) * 2.0, UV.x)));
	ALBEDO = a;
}
