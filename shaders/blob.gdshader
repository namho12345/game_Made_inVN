shader_type spatial;
// Bóng tròn mềm dưới chân (mức bóng Thấp, xem view/blobs.gd). Đĩa nằm sát đất, nhích về phía máy quay một chút để dốc và ván cầu không cắt mất.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
void vertex() {
	VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * 0.07;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.010, 0.014, 0.028);
	ALPHA = COLOR.a * (1.0 - smoothstep(0.35, 1.0, r));
}
