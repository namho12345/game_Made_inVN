shader_type canvas_item;
// Tính sẵn một lần lúc vào màn: mode 0 = màu đất có vách đá, mode 1 = pháp tuyến.
// Nhờ vậy lúc chơi mỗi điểm ảnh mặt đất chỉ còn đọc hai ảnh.
render_mode unshaded, blend_disabled;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D color_in : filter_linear, repeat_disable;
uniform vec2 texel = vec2(0.001);
uniform vec2 region_size = vec2(1480.0, 1360.0);
uniform int theme = 0;
uniform int mode = 0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 slope(vec2 uv) {
	float l = texture(height_map, uv - vec2(texel.x, 0.0)).r; float r = texture(height_map, uv + vec2(texel.x, 0.0)).r;
	float u = texture(height_map, uv - vec2(0.0, texel.y)).r; float d = texture(height_map, uv + vec2(0.0, texel.y)).r;
	vec2 st = texel * region_size * 2.0;
	return normalize(vec3((l - r) / st.x, 1.0, (u - d) / st.y));
}
void fragment() {
	vec3 n = slope(UV);
	if (mode == 1) {
		COLOR = vec4(n * 0.5 + 0.5, 1.0);
	} else {
		vec3 c = texture(color_in, UV).rgb;
		vec2 w = UV * region_size * 0.025;
		float h = texture(height_map, UV).r * 0.025;
		float steep = smoothstep(0.80, 0.58, n.y);
		float side = dot(w, vec2(0.8, 0.6));
		float lay = noise(vec2(side * 0.7, h * 7.0));
		float crack = noise(vec2(side * 5.0, h * 1.3 + 9.0));
		vec3 ra = theme == 0 ? vec3(0.45, 0.35, 0.24) : (theme == 4 ? vec3(0.15, 0.135, 0.145) : theme == 1 || theme == 3 || theme == 5 ? vec3(0.33, 0.36, 0.33) : vec3(0.42, 0.46, 0.55));
		vec3 rb = theme == 0 ? vec3(0.74, 0.62, 0.46) : (theme == 4 ? vec3(0.37, 0.32, 0.315) : theme == 1 || theme == 3 || theme == 5 ? vec3(0.60, 0.62, 0.55) : vec3(0.68, 0.73, 0.83));
		vec3 rock = mix(ra, rb, clamp(lay * 0.75 + crack * 0.4 - 0.08, 0.0, 1.0));
		rock *= 1.0 - 0.2 * smoothstep(0.30, 0.18, crack);
		c = mix(c, rock, steep);
		c *= 1.0 + 0.07 * smoothstep(0.97, 0.88, n.y) * (1.0 - steep);
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
