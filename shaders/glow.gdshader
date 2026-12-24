shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "particle.gdshaderinc"
void vertex() {
	if (gone(MODEL_MATRIX)) {
		POSITION = HIDDEN;
	} else {
		float t = age_of(MODEL_MATRIX);
		vec3 v = MODEL_MATRIX[0].xyz;
		vec3 g = vec3(0.0, -MODEL_MATRIX[2].y, 0.0);
		vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + v * t + g * t * t * 0.5, 1.0);
		vec2 q = VERTEX.xy * radius_of(MODEL_MATRIX);
		// số phụ > 0: tia lửa, kéo dài theo hướng đang bay
		float pull = MODEL_MATRIX[2].z;
		if (pull > 0.0) {
			vec2 d = (VIEW_MATRIX * vec4(v + g * t, 0.0)).xy;
			float s = length(d);
			d = s > 0.001 ? d / s : vec2(0.0, 1.0);
			q = d * q.y * (1.0 + pull * s) + vec2(-d.y, d.x) * q.x;
		}
		c.xy += q;
		POSITION = PROJECTION_MATRIX * c;
		COLOR.a *= left_of(MODEL_MATRIX);
	}
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 1.6);
	ALBEDO = COLOR.rgb * COLOR.rgb * (1.0 + a);
	ALPHA = a * COLOR.a;
}
