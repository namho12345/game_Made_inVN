shader_type spatial;
render_mode specular_disabled, cull_back, skip_vertex_transform;
#include "toon.gdshaderinc"
#include "particle.gdshaderinc"
// COLOR.a chọn dáng mảnh: 1 khối vuông · 0.75 dăm gỗ dài · 0.5 mảnh băng nhọn, trong và sáng.
varying flat float ice;
void vertex() {
	ice = COLOR.a < 0.6 ? 1.0 : 0.0;
	if (gone(MODEL_MATRIX)) {
		POSITION = HIDDEN;
	} else {
		float t = age_of(MODEL_MATRIX);
		float k = left_of(MODEL_MATRIX);
		float grow = MODEL_MATRIX[2].x;
		float g = MODEL_MATRIX[2].y;
		float a = MODEL_MATRIX[2].z;
		vec3 v = MODEL_MATRIX[0].xyz;
		vec3 at = MODEL_MATRIX[3].xyz;
		float spin = MODEL_MATRIX[1].y * k;
		float r = MODEL_MATRIX[1].x;
		if (grow < 0.0) {
			// độ nở âm: mặt đất nằm dưới chỗ sinh -grow mét. Rơi, nảy hai lần, rồi nằm yên
			float slide = t;
			float y = v.y * t - 0.5 * g * t * t;
			float t1 = (v.y + sqrt(max(0.0, v.y * v.y - 2.0 * g * grow))) / g;
			if (t > t1) {
				float up = (g * t1 - v.y) * 0.42;
				float s = t - t1;
				float t2 = 2.0 * up / g;
				float t3 = t2 * 0.35;
				float hop = s < t2 ? up * s - 0.5 * g * s * s : max(0.0, up * 0.35 * (s - t2) - 0.5 * g * (s - t2) * (s - t2));
				y = grow + hop;
				slide = t1 + min(s, t2) * 0.5 + clamp(s - t2, 0.0, t3) * 0.2;
				spin = MODEL_MATRIX[1].y - t1 - min(s, t2 + t3) * 0.6;
			}
			at += vec3(v.x * slide, y, v.z * slide);
		} else {
			r *= 1.0 + (1.0 - k) * grow;
			at += v * t - vec3(0.0, 0.5 * g * t * t, 0.0);
		}
		r *= min(1.0, k * 2.5);
		vec3 p = VERTEX;
		if (ice > 0.5) p *= vec3(0.55, 2.0, 0.55) * vec3(p.y > 0.0 ? 0.25 : 1.0, 1.0, p.y > 0.0 ? 0.25 : 1.0);
		else if (COLOR.a < 0.9) p *= vec3(0.45, 2.6, 0.55);
		vec3 s = sin(vec3(a + spin * 9.0, a * 2.0, spin * 7.0));
		vec3 c = cos(vec3(a + spin * 9.0, a * 2.0, spin * 7.0));
		mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
		mat3 ry = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y));
		mat3 rz = mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
		mat3 rot = ry * rx * rz;
		VERTEX = (VIEW_MATRIX * vec4(at + rot * p * r, 1.0)).xyz;
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
		NORMAL = normalize(mat3(VIEW_MATRIX) * rot * NORMAL);
	}
}
void fragment() {
	ALBEDO = COLOR.rgb * COLOR.rgb;
	EMISSION = ALBEDO * ice * 0.45;
}
