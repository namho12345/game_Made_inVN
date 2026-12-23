shader_type spatial;
// Cụm khói / bụi kiểu hoạt hình: viền gọn, mặt trên sáng, đáy tối.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void vertex() {
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xy += VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * c;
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
