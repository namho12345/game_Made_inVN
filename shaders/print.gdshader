shader_type canvas_item;
// In mộc bản: ảnh chụp mô hình 3D thành mảng màu phẳng có viền mực, màu lệch khỏi nét, chỗ mực ăn không đều.
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform float px = 2.0;            // một điểm ảnh giao diện bằng mấy điểm ảnh của tấm hình
uniform float edge = 2.2;          // viền ngoài, tính theo điểm ảnh giao diện
uniform float line = 0.75;         // nét bên trong, 0 là không có
uniform float steps = 5.0;         // số bậc sáng tối
uniform float vivid = 0.94;
uniform float bite = 0.20;         // sáng tối chênh nhau từng này thì có nét
uniform vec3 ink : source_color = vec3(0.165, 0.106, 0.078);
uniform vec4 ghost : source_color = vec4(0.0);   // a > 0: chỉ in bóng một màu (thứ chưa mở khóa)
varying vec4 tone;
void vertex() { tone = COLOR; }
float lum(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
void fragment() {
	vec2 t = TEXTURE_PIXEL_SIZE * px;
	vec2 wob = (texture(paper, UV * 2.3).rg - 0.93) * 5.0;
	float worn = texture(paper, UV * 5.1 + 0.37).g;
	// viền ngoài: nở vùng có hình ra, chỗ dày chỗ mỏng
	float r = edge * (1.0 + clamp(wob.x, -0.35, 0.45));
	float body = texture(TEXTURE, UV).a;
	float fat = body;
	bool rim = edge > 0.0 && body < 0.97;   // giữa mảng màu thì khỏi dò viền
	if (rim) {   // dò thưa trước: chỗ trống không, chiếm phần lớn màn hình, thì thôi luôn
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854;
			fat = max(fat, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * t * r).a);
		}
		rim = fat > 0.004;
	}
	if (rim) {
		for (int i = 0; i < 16; i++) {
			float a = float(i) * 0.3927;
			vec2 d = vec2(cos(a), sin(a)) * t;
			fat = max(fat, max(texture(TEXTURE, UV + d * r).a, texture(TEXTURE, UV + d * r * 0.5).a));
		}
	}
	if (fat <= 0.004) {
		COLOR = vec4(0.0);
	} else {
		// màu lấy lệch đi một chút so với nét
		vec4 s = texture(TEXTURE, UV - t * vec2(0.9, 0.7));
		s = s.a > 0.35 ? s : texture(TEXTURE, UV);
		vec3 c = s.rgb / max(s.a, 0.001);
		float l = lum(c);
		c = max(mix(vec3(l), c, vivid), vec3(0.0));
		float v = l * steps + (worn - 0.93) * 0.9;
		float q = (floor(v) - 0.40 + smoothstep(0.0, clamp(fwidth(v) * 1.2, 0.02, 0.6), fract(v))) / steps;   // bậc phẳng, mép bậc mịn
		q = max(q, 0.0);
		c = clamp(c * mix(1.0, q / max(l, 0.02), 0.72), 0.0, 1.0);
		c = c * vec3(0.97, 0.90, 0.74) + vec3(0.045, 0.030, 0.012);  // ám màu giấy
		c *= 0.90 + 0.12 * smoothstep(0.86, 0.97, worn);             // chỗ mực ăn không đều
		// nét trong: chỗ sáng tối đổi gắt
		float g = 0.0;
		if (line > 0.0) {
			vec2 e = t * line;
			float x = lum(texture(TEXTURE, UV + vec2(e.x, 0.0)).rgb) - lum(texture(TEXTURE, UV - vec2(e.x, 0.0)).rgb);
			float y = lum(texture(TEXTURE, UV + vec2(0.0, e.y)).rgb) - lum(texture(TEXTURE, UV - vec2(0.0, e.y)).rgb);
			g = smoothstep(bite, bite * 1.8, length(vec2(x, y))) * 0.85;
		}
		float outer = smoothstep(0.92, 0.25, body);
		vec3 o = mix(c, ink, max(g, outer));
		if (ghost.a > 0.0) o = mix(ghost.rgb, ghost.rgb * 0.8, smoothstep(0.93, 0.87, worn));
		COLOR = vec4(o, smoothstep(0.12, 0.88, ghost.a > 0.0 ? body : fat)) * tone;
	}
}
