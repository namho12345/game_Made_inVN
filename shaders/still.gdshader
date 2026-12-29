shader_type spatial;
// Tấm nền: cảnh tĩnh đã vẽ sẵn (still.gd), kèm độ sâu để quái đi sau cây, sau nhà vẫn bị che đúng.
render_mode specular_disabled, ambient_light_disabled, fog_disabled, cull_disabled;
#include "decals.gdshaderinc"
uniform sampler2D shot : filter_nearest, repeat_disable;
uniform sampler2D shot_old : filter_nearest, repeat_disable;
uniform float fade = 1.0;   // đang hoà từ ảnh cũ sang ảnh mới
uniform sampler2D shot_depth : filter_nearest, repeat_disable;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float px = 0.025;
uniform vec2 center = vec2(480.0, 326.0);
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec2 region_pos = vec2(-260.0, -460.0);
uniform float shade = 0.45;   // bóng của quái, trụ, tướng làm nền tối đi bấy nhiêu
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec3 c = texture(shot, SCREEN_UV).rgb;
	if (fade < 1.0) c = mix(texture(shot_old, SCREEN_UV).rgb, c, fade);
	vec3 k = floor(texture(shot_depth, SCREEN_UV).rgb * 255.0 + 0.5);
	float d = (k.r + (k.g + k.b / 255.0) / 255.0) / 255.0;
	DEPTH = d;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	LIGHT_VERTEX = v.xyz;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 em = vec3(0.0);
	if (dec_n > 0) {
		vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
		vec2 lp = w.xz / px + center;
		float h = texture(height_map, (lp - region_pos) / region_size).r;
		if (abs(w.y / px - h) < 3.0) decals(lp, TIME, c, em, 0.6);   // chỉ mặt đất, không vẽ lên mái nhà, ngọn cây; nền đã tính sáng tối rồi nên màu vẽ thêm phải dịu bớt
	}
	ALBEDO = c;
	EMISSION = em + c * (1.0 - shade);
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += vec3(ATTENUATION * shade); }
