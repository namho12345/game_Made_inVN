shader_type spatial;
// Vật liệu chung cho mô hình dựng bằng code: màu theo đỉnh, vân nhẹ, gió, chớp trắng khi trúng đòn.
render_mode specular_disabled, cull_disabled;
#include "toon.gdshaderinc"
uniform float wind = 0.0;
uniform float glow = 0.0;
instance uniform float flash = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
varying vec3 opos;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	opos = VERTEX;
	if (wind > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = max(0.0, VERTEX.y);
		float s = sin(TIME * 1.5 + w.x * 0.6 + w.z * 0.4) + 0.45 * sin(TIME * 3.7 + w.x * 1.7 + VERTEX.y * 2.0);
		VERTEX.x += s * k * k * wind; VERTEX.z += s * 0.4 * k * k * wind;
	}
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * tint.rgb;   // màu đỉnh lưu dạng sRGB
	c *= 0.93 + 0.14 * noise(opos * 9.0);
	ALBEDO = mix(c, vec3(1.0), flash);
	// COLOR.a < 1 đánh dấu phần tự phát sáng (đèn, cửa sổ, chữ khắc)
	EMISSION = c * (1.0 - COLOR.a) * 2.6 + c * glow + vec3(flash * 0.5);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += c * rim * 0.22;
}
