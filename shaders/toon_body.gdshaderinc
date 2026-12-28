// Thân của toon.gdshader, toon_lite.gdshader, toon_rich.gdshader. LITE: vân bề mặt tính theo đỉnh thay vì theo điểm ảnh.
// RICH (mục "Ánh sáng đẹp", chỉ máy bàn): trời hắt xanh từ trên, đất hắt vàng từ dưới.
#include "toon.gdshaderinc"
#include "sway.gdshaderinc"
#include "wind.gdshaderinc"
#ifdef RICH
#include "lamp.gdshaderinc"
#endif
uniform float wind = 0.0;
uniform float glow = 0.0;
uniform float pop = 0.0;               // nhân vật: sáng mép và tươi hơn cảnh vật để không chìm vào nền
instance uniform float flash : instance_index(0) = 0.0;
instance uniform vec4 tint : source_color, instance_index(1) = vec4(1.0);
// Vải, tóc của nhân vật (actor.gd đặt): x = góc văng khi quay, y = dạt trước/sau, z = biên độ phất phơ, w = pha
instance uniform vec4 sway : instance_index(2) = vec4(0.0);
varying vec3 opos;
#ifdef LITE
varying float grain;
#endif
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	opos = VERTEX;
#ifdef LITE
	grain = noise(opos * 9.0);
#endif
	if (wind > 0.0) VERTEX = windy(VERTEX, MODEL_MATRIX, wind, TIME);
	if (UV.y > 0.0) VERTEX += sway_off(opos, UV.y, sway, TIME);
}
void fragment() {
	// cull_disabled khiến Godot tự lật pháp tuyến ở mặt sau; mô hình ở đây đã ghi sẵn pháp tuyến đúng
	// nhưng thứ tự đỉnh thì tuỳ chỗ, nên lật trả lại, nếu không nhiều mặt hướng lên trời lại bị tối.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * tint.rgb;   // màu đỉnh lưu dạng sRGB
#ifndef LITE
	float grain = noise(opos * 9.0);
#endif
	c *= 0.93 + 0.14 * grain;
	c = max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.06), vec3(0.0));   // màu tươi hơn một chút
	ALBEDO = mix(c, vec3(1.0), flash);
	// COLOR.a < 1 đánh dấu phần tự phát sáng (đèn, cửa sổ, chữ khắc)
	EMISSION = c * (1.0 - COLOR.a) * 2.6 + c * glow + vec3(flash * 0.5);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += c * rim * (0.22 + 0.5 * pop) + c * pop * 0.10;
#ifdef RICH
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	EMISSION += c * mix(vec3(0.15, 0.085, 0.03), vec3(0.0, 0.035, 0.085), up);
	if (lamps > 0.0) EMISSION += c * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#endif
	// Ánh kim (UV.x do mesh_kit.gd đánh dấu): phản chiếu bầu trời giả thành một dải sáng và một đốm chói
	if (UV.x > 0.01) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.15, 0.55, r.y);
		float glint = smoothstep(0.86, 0.97, dot(r, normalize(vec3(-0.45, 0.78, 0.43))));
		float sat = 1.0 - min(c.r, min(c.g, c.b)) / max(max(c.r, max(c.g, c.b)), 0.001);
		vec3 warm = c * mix(vec3(1.0), vec3(1.04, 0.84, 0.80), sat);   // vàng ngả đồng, thép giữ nguyên
		ALBEDO = mix(ALBEDO, warm * (0.68 + 0.27 * sky), UV.x * (1.0 - flash));
		EMISSION += (warm * 0.22 * sky + mix(warm, vec3(1.0, 0.95, 0.85), 0.5) * glint * 0.55) * UV.x;
	}
}
