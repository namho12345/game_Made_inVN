shader_type spatial;
// Mặt nước: màu theo độ sâu, bọt sát bờ, lấp lánh. Bản đồ tuyết thì là băng.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float level = -7.0;
uniform vec3 deep : source_color = vec3(0.17, 0.37, 0.40);
uniform vec3 shallow : source_color = vec3(0.52, 0.65, 0.56);
uniform vec2 flow = vec2(0.0, 0.0);
uniform float ice = 0.0;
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
	c += pow(1.0 - abs(a - b), 10.0) * 0.12 * (1.0 - ice);
	c = mix(c, c + vec3(0.20, 0.24, 0.24), smoothstep(0.58, 0.85, b) * 0.55);
	float foam = smoothstep(2.6, 0.6, depth + sin(tm * 1.6 + a * 7.0) * 0.8);
	c = mix(c, vec3(0.93, 0.98, 0.97), foam * 0.75);
	c += step(0.86, noise(p * vec2(4.0, 13.0) + tm * vec2(0.9, 0.3))) * 0.28 * (1.0 - ice);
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
