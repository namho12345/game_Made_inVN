shader_type spatial;
// Cỏ từng lá cho mục "Ánh sáng đẹp" (máy bàn). Mỗi bụi lấy màu của chính mảnh đất dưới gốc nên hoà vào nền, ngọn sáng hơn gốc.
// UV.x = độ cao trên lá (0 gốc, 1 ngọn), UV.y = số ngẫu nhiên của lá.
render_mode cull_disabled, specular_disabled;
#include "toon.gdshaderinc"
#include "wind.gdshaderinc"
#include "lamp.gdshaderinc"
uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 center = vec2(480.0, 326.0);
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec2 region_pos = vec2(-260.0, -460.0);
uniform float px = 0.025;
uniform vec3 tip : source_color = vec3(0.7, 0.75, 0.35);
uniform float tip_mix = 0.3;
uniform vec3 foot : source_color = vec3(0.3, 0.4, 0.1);   // lúa: gốc cũng có màu riêng, không lấy màu đất
uniform float foot_mix = 0.0;
varying vec3 hue;
varying float high;
varying vec3 lit;
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(VERTEX.x * (1.0 - UV.x), 0.0, VERTEX.z * (1.0 - UV.x), 1.0)).xyz;
	vec3 g = textureLod(color_map, (root.xz / px + center - region_pos) / region_size, 2.5).rgb;
	// gió lùa: từng đợt sóng chạy ngang đồng, chỗ sóng qua ngọn cỏ rạp xuống và loé sáng
	float gust = sin(dot(root.xz, vec2(0.52, 0.30)) - TIME * 1.25) * 0.5 + 0.5;
	gust *= 0.55 + 0.45 * sin(dot(root.xz, vec2(-0.21, 0.63)) + TIME * 0.35);
	gust = smoothstep(0.35, 0.95, gust);
	VERTEX = windy(VERTEX, MODEL_MATRIX, 0.9, TIME);
	VERTEX.xz += (inverse(mat3(MODEL_MATRIX)) * vec3(0.9, 0.0, 0.5)).xz * gust * UV.x * UV.x * 0.055;
	NORMAL = normalize(vec3(0.0, 1.0, 0.0) + NORMAL * 0.35);
	vec3 top = mix(g * vec3(1.42, 1.46, 1.16), tip, tip_mix) * (0.86 + 0.32 * UV.y);
	hue = mix(mix(g * 0.80, foot, foot_mix), top, smoothstep(0.0, 0.9, UV.x)) * (1.0 + 0.30 * gust * UV.x);
	high = UV.x;
	lit = lamps > 0.0 ? textureLod(lamp_map, lamp_uv(root), 0.0).rgb * 3.0 * lamps : vec3(0.0);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = hue;
	EMISSION = hue * (high * 0.10 + lit);
}
