shader_type spatial;
// Chép độ sâu của cảnh tĩnh ra màu (24 bit chia ba kênh) để still.gdshader dựng lại.
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, cull_disabled, shadows_disabled;
uniform sampler2D deep : hint_depth_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = clamp(texelFetch(deep, ivec2(FRAGCOORD.xy), 0).r, 0.0, 0.9999999) * 255.0;
	float r = floor(d);
	d = (d - r) * 255.0;
	float g = floor(d);
	ALBEDO = vec3(r, g, floor((d - g) * 255.0)) / 255.0;
	ALPHA = 1.0;
}
