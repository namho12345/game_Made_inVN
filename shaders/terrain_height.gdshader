shader_type canvas_item;
// Ghi độ cao địa hình ra ảnh (16 bit chia vào hai kênh R, G). B = độ là đường, A không dùng.
render_mode unshaded, blend_disabled;
#include "terrain_common.gdshaderinc"
void fragment() {
	vec2 p = region_pos + UV * region_size;
	float v = clamp((land(p).x + 64.0) / 1024.0, 0.0, 0.99999) * 65535.0;
	float hi = floor(v / 256.0);
	COLOR = vec4(hi / 255.0, floor(v - hi * 256.0) / 255.0, 0.0, 1.0);
}
