// Thân của water3d.gdshader và water_rich.gdshader. RICH: mục "Ánh sáng đẹp", chỉ máy bàn mới bật.
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float level = -7.0;
uniform vec3 deep : source_color = vec3(0.17, 0.37, 0.40);
uniform vec3 shallow : source_color = vec3(0.52, 0.65, 0.56);
uniform vec2 flow = vec2(0.0, 0.0);
uniform float ice = 0.0;
#ifdef RICH
uniform vec3 sky : source_color = vec3(0.75, 0.88, 0.93);
uniform vec3 sun : source_color = vec3(1.0, 0.93, 0.77);
#include "lamp.gdshaderinc"
#endif
uniform float lava = 0.0;
varying vec3 wpos;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float depth = level - texture(height_map, UV).r;
	if (depth < -1.5) discard;
	vec2 p = wpos.xz - flow * TIME;
	float tm = TIME * (1.0 - ice);
	float a = noise(p * vec2(2.0, 3.4) + tm * vec2(0.25, 0.15));
	float b = noise(p * vec2(2.6, 4.2) - tm * vec2(0.3, 0.1) + a * 1.4);
	vec3 c = mix(shallow, deep, smoothstep(0.0, 11.0, depth));
	c += pow(max(1.0 - abs(a - b), 0.0), 10.0) * 0.12 * (1.0 - ice);
	c = mix(c, c + vec3(0.20, 0.24, 0.24), smoothstep(0.58, 0.85, b) * 0.55);
	float foam = smoothstep(2.6, 0.6, depth + sin(tm * 1.6 + a * 7.0) * 0.8);
	c = mix(c, vec3(0.93, 0.98, 0.97), foam * 0.75);
	c += step(0.86, noise(p * vec2(4.0, 13.0) + tm * vec2(0.9, 0.3))) * 0.28 * (1.0 - ice);
#ifdef RICH
	if (lava < 0.5) {
		// gợn sóng: độ dốc của hai lớp nhiễu trôi ngược nhau
		vec2 q1 = p * vec2(3.1, 4.6) + tm * vec2(0.45, 0.22);
		vec2 q2 = p * vec2(6.7, 9.1) - tm * vec2(0.5, 0.35);
		float h0 = noise(q1) + 0.5 * noise(q2);
		vec2 g = vec2(noise(q1 + vec2(0.25, 0.0)) + 0.5 * noise(q2 + vec2(0.4, 0.0)), noise(q1 + vec2(0.0, 0.25)) + 0.5 * noise(q2 + vec2(0.0, 0.4))) - h0;
		vec3 wn = normalize(vec3(-g.x, 1.0 + ice * 2.0, -g.y));
		vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float wet = smoothstep(0.3, 5.0, depth);
		// trời phản chiếu: sóng nghiêng ra xa thì thấy trời nhiều hơn
		float fres = pow(1.0 - clamp(dot(wn, eye), 0.0, 1.0), 2.2);
		c = mix(c * 0.86, sky, clamp(fres * 0.7, 0.0, 0.32) * wet);
		// vân nắng dưới đáy chỗ nông
		float ca = 1.0 - abs(noise(p * 3.4 + g * 2.0 + tm * 0.35) - noise(p * 3.4 - tm * 0.3 + 5.0));
		c += vec3(0.95, 1.0, 0.80) * pow(ca, 14.0) * 0.12 * smoothstep(7.0, 1.0, depth) * (1.0 - ice);
		// nắng lấp lánh trên ngọn sóng
		float gl = max(dot(wn, normalize(vec3(-0.20, 0.93, 0.13))), 0.0);
		c += sun * (pow(gl, 900.0) * 1.1 + pow(gl, 60.0) * 0.03) * wet;
		// đèn trên bờ soi xuống nước: vệt sáng rung theo sóng
		if (lamps > 0.0) c = c * mix(vec3(0.34, 0.40, 0.56), vec3(0.62, 0.68, 0.82), ice) + texture(lamp_map, lamp_uv(wpos) + wn.xz * 0.02 - vec2(0.0, 0.015)).rgb * lamps * (c * 1.6 + 0.45 * smoothstep(0.35, 1.1, h0));
	}
#endif
	if (ice > 0.5) c = mix(c, vec3(0.93, 0.97, 1.0), smoothstep(0.06, 0.0, abs(a - 0.5)) * 0.8);
	if (lava > 0.5) {
		// dung nham: vảy nguội sẫm màu trôi trên nền rực sáng
		vec2 q = wpos.xz - flow * TIME;
		float n1 = noise(q * 1.7 + vec2(0.0, TIME * 0.05));
		float n2 = noise(q * 3.9 + n1 * 2.0 - TIME * 0.06);
		float hot = smoothstep(0.34, 0.92, n1 * 0.55 + n2 * 0.5 + 0.06 * sin(TIME * 1.3 + n1 * 9.0));
		c = mix(vec3(0.22, 0.02, 0.004), vec3(1.05, 0.17, 0.012), smoothstep(0.05, 0.55, hot));
		c = mix(c, vec3(1.5, 0.52, 0.07), smoothstep(0.55, 1.0, hot));
		c = mix(c, vec3(1.3, 0.34, 0.04), smoothstep(5.0, 0.5, depth) * 0.6);
	}
	ALBEDO = c;
	ALPHA = clamp(smoothstep(-1.2, 1.2, depth) * (0.80 + 0.2 * smoothstep(0.0, 9.0, depth)), 0.0, 1.0);
	ALPHA = max(ALPHA, lava * smoothstep(-1.2, 0.4, depth));
}
