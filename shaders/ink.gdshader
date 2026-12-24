shader_type spatial;
// Viền mực quanh nhân vật: vẽ lại lưới nở ra một chút, chỉ lấy mặt sau, màu tối của chính mảng đó.
// TANGENT chứa pháp tuyến đã làm mượt (mesh_kit.gd ink), nhờ vậy viền không đứt ở cạnh gãy.
render_mode unshaded, cull_front, shadows_disabled;
#include "sway.gdshaderinc"
uniform float width = 0.022;   // mét, nên phóng to thì viền dày theo
instance uniform vec4 tint : source_color, instance_index(1) = vec4(1.0);
instance uniform vec4 sway : instance_index(2) = vec4(0.0);
void vertex() {
	vec3 p = VERTEX;
	if (UV.y > 0.0) p += sway_off(p, UV.y, sway, TIME);
	vec4 e = MODELVIEW_MATRIX * vec4(p, 1.0);
	vec3 d = mat3(MODELVIEW_MATRIX) * TANGENT;
	e.xyz += d / max(length(d), 0.0001) * width;
	e.z -= 0.03;   // lùi vào trong, chỉ để lộ ở mép ngoài và chỗ tay chân che nhau
	POSITION = IN_SHADOW_PASS ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * e;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = mix(c * 1.6, c * 0.10 * tint.rgb + vec3(0.010, 0.006, 0.008), step(0.8, COLOR.a));
}
