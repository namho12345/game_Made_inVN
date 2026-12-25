// Vòng tầm bắn, vết cháy, chỗ sắp trúng đòn... vẽ thẳng lên mặt đất. stage.gd gửi danh sách qua view3d.gd set_decals().
uniform int dec_n = 0;
uniform vec4 dec[24];
uniform vec4 dec_col[24];
// lp: toạ độ logic trên mặt đất. c: màu đất, em: phần tự sáng.
void decals(vec2 lp, float now, inout vec3 c, inout vec3 em, float dim) {
	for (int i = 0; i < dec_n; i++) {
		vec2 q = lp - dec[i].xy;
		float r = dec[i].z;
		float d = length(q);
		if (d > r * 1.05 + 4.0) continue;
		vec4 k = dec_col[i];
		vec3 kc = k.rgb * k.rgb * dim;
		if (dec[i].w == 1.0) {
			float an = atan(q.y, q.x);
			float rag = d + (sin(an * 5.0 + dec[i].x) + sin(an * 9.0 + dec[i].y)) * r * 0.07;
			c = mix(c, kc, smoothstep(r, r * 0.35, rag) * k.a);
			continue;
		}
		float w = dec[i].w == 3.0 ? 2.4 + 2.0 * k.a : 1.5;
		float line = smoothstep(w, w * 0.45, abs(d - r));
		if (dec[i].w == 2.0) {
			float seg = fract(atan(q.y, q.x) / 6.2832 * 8.0 + now * 0.35);
			line = smoothstep(2.6, 1.2, abs(d - r)) * smoothstep(0.02, 0.08, seg) * smoothstep(0.68, 0.62, seg);
		}
		float fill = dec[i].w == 0.0 ? (0.07 + 0.13 * smoothstep(r * 0.72, r, d)) * step(d, r) : 0.0;
		c = mix(c, kc, clamp(line * 0.9 + fill, 0.0, 1.0) * k.a);
		em += kc / dim * line * k.a * 0.55;
	}
}
