shader_type spatial;
// Vòng gợn nằm ngang trên mặt nước, loang ra rồi tan.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "particle.gdshaderinc"
void vertex() {
	if (gone(MODEL_MATRIX)) {
		POSITION = HIDDEN;
	} else {
		vec3 at = MODEL_MATRIX[3].xyz + vec3(VERTEX.x, 0.0, VERTEX.y) * radius_of(MODEL_MATRIX);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
		COLOR.a *= left_of(MODEL_MATRIX);
	}
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = smoothstep(0.62, 0.80, r) * smoothstep(1.0, 0.86, r);
	ALBEDO = COLOR.rgb * COLOR.rgb;
	ALPHA = a * COLOR.a;
}
