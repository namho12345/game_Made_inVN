shader_type spatial;
// Giọt mưa vỡ trên mặt đất: một vòng nhỏ loe ra rồi mất. INSTANCE_CUSTOM như rain.gdshader, z là bán kính.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying float ph;
float hash(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	ph = fract(TIME / 0.75 * k.y + k.x);
	VERTEX *= k.z * mix(0.25, 1.0, ph);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ring = smoothstep(0.62, 0.80, r) * smoothstep(1.0, 0.86, r);
	float dot_ = smoothstep(0.35, 0.0, r) * smoothstep(0.35, 0.0, ph);
	ALBEDO = COLOR.rgb * COLOR.rgb;
	ALPHA = COLOR.a * max(ring * (1.0 - ph), dot_);
}
