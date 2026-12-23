shader_type canvas_item;
// Bước hoàn thiện khi lưu ảnh nhân vật: viền ngoài, ánh sáng viền, tối cạnh, vân cọ.
render_mode unshaded, blend_disabled;

uniform float px = 3.0;          // số điểm ảnh cho 1 đơn vị trong game
uniform float outline = 0.9;
uniform vec3 outline_col : source_color = vec3(0.10, 0.06, 0.05);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 ts = TEXTURE_PIXEL_SIZE * px;
	vec4 c = texture(TEXTURE, UV);
	vec3 rgb = c.a > 0.002 ? c.rgb / c.a : vec3(0.0);
	float ring = 0.0;
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 0.392699;
		ring = max(ring, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * ts * outline).a);
	}
	vec2 l = normalize(vec2(-0.55, -0.835));
	float up = 0.0; float dn = 0.0;
	for (int i = 1; i <= 4; i++) {
		up += texture(TEXTURE, UV + l * ts * float(i) * 0.6).a;
		dn += texture(TEXTURE, UV - l * ts * float(i) * 0.9).a;
	}
	float rim = clamp(1.0 - up * 0.25, 0.0, 1.0);
	float core = clamp(1.0 - dn * 0.25, 0.0, 1.0);
	rgb += vec3(1.0, 0.9, 0.62) * rim * 0.34;
	rgb *= mix(vec3(1.0), vec3(0.58, 0.54, 0.74), core);
	vec2 q = UV / TEXTURE_PIXEL_SIZE / px;
	float g = noise(q * 0.9) * 0.55 + noise(q * 2.6) * 0.45;
	rgb *= 0.92 + g * 0.16;
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(vec3(lum), rgb, 1.1);
	float body = smoothstep(0.02, 0.9, c.a);
	COLOR = vec4(mix(outline_col, clamp(rgb, 0.0, 1.0), body), max(c.a, smoothstep(0.25, 0.85, ring) * 0.92));
}
