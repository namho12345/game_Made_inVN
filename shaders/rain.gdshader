shader_type spatial;
// Hạt mưa: mỗi instance là một vệt mảnh rơi xiên, rơi xong thì sang chỗ khác rơi tiếp. Mọi thứ tính từ TIME.
// INSTANCE_CUSTOM = (pha, nhịp nhanh chậm, dài mấy mét, số ngẫu nhiên).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
const float LIFE = 0.62;
const vec3 FALL = vec3(1.9, -9.5, 0.5);
float hash(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float q = TIME / LIFE * k.y + k.x;
	float ph = fract(q);
	float id = floor(q) + k.w * 91.0;
	vec3 at = MODEL_MATRIX[3].xyz + vec3((hash(id) - 0.5) * 9.0, 0.0, (hash(id + 5.3) - 0.5) * 9.0);
	at += FALL * (ph - 1.0) + vec3(0.0, 0.1, 0.0);
	vec3 way = normalize(FALL);
	vec3 a = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec3 b = (VIEW_MATRIX * vec4(at - way * k.z, 1.0)).xyz;
	vec2 side = normalize(vec2(-(b - a).y, (b - a).x) + vec2(1e-5));
	vec3 v = mix(a, b, VERTEX.y + 0.5);
	v.xy += side * VERTEX.x * 0.026;
	COLOR.a *= smoothstep(0.0, 0.12, ph);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	ALBEDO = COLOR.rgb * COLOR.rgb;
	ALPHA = COLOR.a * UV.y * smoothstep(0.0, 0.35, 1.0 - abs(UV.x * 2.0 - 1.0));
}
