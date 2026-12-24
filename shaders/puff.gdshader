shader_type spatial;
// Cụm khói / bụi kiểu hoạt hình: viền gọn, mặt trên sáng, đáy tối.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "particle.gdshaderinc"
const float DRAG = 2.2;   // không khí cản, khói phụt ra rồi khựng lại
void vertex() {
	if (gone(MODEL_MATRIX)) {
		POSITION = HIDDEN;
	} else {
		float t = age_of(MODEL_MATRIX);
		vec3 fall = vec3(0.0, MODEL_MATRIX[2].y / DRAG, 0.0);
		vec3 at = MODEL_MATRIX[3].xyz + (MODEL_MATRIX[0].xyz + fall) * (1.0 - exp(-DRAG * t)) / DRAG - fall * t;
		vec4 c = VIEW_MATRIX * vec4(at, 1.0);
		c.xy += VERTEX.xy * radius_of(MODEL_MATRIX);
		POSITION = PROJECTION_MATRIX * c;
		COLOR.a *= min(1.0, left_of(MODEL_MATRIX) * 1.8);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float lump = 0.06 * sin(atan(p.y, p.x) * 5.0);
	float a = smoothstep(0.92 + lump, 0.66 + lump, r);
	float lit = smoothstep(0.9, -0.9, p.y + p.x * 0.4);
	ALBEDO = COLOR.rgb * COLOR.rgb * mix(0.62, 1.12, lit);
	ALPHA = a * COLOR.a;
}
