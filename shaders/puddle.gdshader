shader_type spatial;
// Vũng nước mưa: mép loang tự nhiên, soi trời đêm, gợn vòng khi mưa rơi vào. Trải theo mặt đất như crater.gdshader.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float px = 0.025;
uniform vec2 center = vec2(480.0, 326.0);
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform vec2 region_pos = vec2(-260.0, -460.0);
varying vec4 k;
float hash(vec2 p) { p = fract(p * vec2(0.3183, 0.3679) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	k = INSTANCE_CUSTOM;
	VERTEX.xz = MODEL_MATRIX[3].xz + (VERTEX.xz - MODEL_MATRIX[3].xz) * k.z * vec2(1.35, 0.85);
	VERTEX.y = textureLod(height_map, (VERTEX.xz / px + center - region_pos) / region_size, 0.0).r * px + 0.02;
	VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * 0.05;
}
// gợn của một giọt rơi vào vũng: chỗ rơi đổi sau mỗi nhịp
float drop(vec2 p, float n) {
	float t = TIME * 1.1 + n * 0.37 + k.w * 9.0;
	float i = floor(t);
	vec2 c = (vec2(hash(vec2(i, n + k.w * 31.0)), hash(vec2(n + 7.0, i + k.w * 17.0))) - 0.5) * 1.1;
	float ph = fract(t);
	float d = length(p - c) - ph * 0.5;
	return smoothstep(0.07, 0.0, abs(d)) * (1.0 - ph);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) + (noise(p * 2.3 + k.w * 50.0) - 0.5) * 0.45 + (noise(p * 6.0 + k.w * 90.0) - 0.5) * 0.14;
	float in_ = smoothstep(0.80, 0.62, r);
	float wet = smoothstep(1.0, 0.68, r);   // đất ướt quanh mép
	float wave = drop(p, 1.0) + drop(p, 2.0) + drop(p, 3.0);
	float sky = 0.5 + 0.5 * noise(p * 1.6 + vec2(TIME * 0.05, k.w * 20.0));
	vec3 water = mix(vec3(0.020, 0.030, 0.055), vec3(0.085, 0.125, 0.215), sky) + vec3(0.20, 0.25, 0.36) * wave;
	water += vec3(0.035, 0.045, 0.07) * smoothstep(0.45, 0.72, r);   // mép nông nên sáng hơn một chút
	ALBEDO = mix(vec3(0.012, 0.012, 0.018), water, in_);
	ALPHA = max(in_ * 0.72, wet * 0.42);
}
